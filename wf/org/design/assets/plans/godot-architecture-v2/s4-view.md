# S4：拆 arena_view 與去反射

[入口](README.md)｜[S4 其餘結論](s4-notes.md)｜成員對策 [s4-view-members.json](s4-view-members.json)

**依 2026-12-08 定案撰寫。** 本輪不改 view、hand、field、layout 的任何成員名，也不重寫 UI 測試。行號以 HEAD 的 `src/Godot` 為準；S4a 只改路徑行，不會移動行號。

## 結論

外部存取的 view 成員共 34 個：24 個欄位、10 個方法，其中沒有私有成員。每一個都有對策，沒有做不到的。做法分三種：

- **留在 view。** 節點欄位 20 個都留在 view，包括被 layout reparent 的 8 個、被 controls 賦值的 `result_*` 3 個。view 是組裝者，本來就該持有它建立的節點。
- **屬性轉發。** `state`、`engine`、`selected_id`、`round_number` 移到 session，view 用 getter／setter 轉發。
- **方法轉發。** 有 8 個方法移到 session，view 各留一行同名轉發。`main.gd:63` 的 `has_method` 與 `arena_controls.gd:130` 的 `reset_round.bind(true)` 都需要 view 上的真方法，所以不能用其他機制代替。

`refresh` 留一行轉發到 hud；`pregame_open` 只讀 pregame 節點，留在 view 原樣。

## 三檔分工

| 檔 | 型態 | 內容 | 估計行數 |
|---|---|---|---|
| `arena_view` | `extends Control` | 常數、節點欄位、四個轉發屬性、`_ready` 組裝、`layout_parts`、`pregame_open`、`_edit_seed`、引擎回呼、一行轉發 | 約 190 |
| `arena_session` | `extends RefCounted` | engine 的建立與持有、state、回合流程、所有對核心的指令、`tick(delta)`、`field_card()` | 約 120 |
| `arena_hud` | `extends RefCounted`，只有 static | `refresh(view)` 全量渲染、`rebuild_roster(view)` | 約 60 |

session 與 hud 都不 preload view，經未標型別的 `_view` 回頭取節點，與現在的 controls、match_setup 做法相同，因此 preload 依賴沒有環。view 的 `_process` 只呼叫 `session.tick(delta)`；`set_process` 仍由 hud 對 view 呼叫。

## 屬性轉發的寫法

```gdscript
var session = Session.new()
var engine:
	get: return session.engine
	set(value): session.engine = value
var state: Dictionary:
	get: return session.state
	set(value): session.state = value
```

`selected_id: String` 與未標型別的 `round_number` 寫法相同。`session` 用欄位初始化，並宣告在這四個屬性之前，`Arena.new()` 一建立就可讀。

## 轉發對現有用法都成立（GDScript 4.x 的語意）

- **`obj.get("name")` 反射。** 對有 getter 的腳本屬性，`get()` 會走 getter。不過 S4b 之後已經沒有對 view 的 `get`；這裡會被反射取用的都是留在 view 的節點欄位，不受轉發影響。
- **被當作節點 reparent 的成員。** 這些都留在 view 當普通欄位，不轉發。
- **測試直接賦值。** 測試沒有直接賦值任何 view 成員，只有對 `state` 內容的巢狀寫入，例如 `arena.state.hand = …`。getter 回傳的是同一個 Dictionary 參考，所以寫入會生效，`is_same(arena.state, live)` 也照樣成立。
- **`_view.round_number += 1`。** 會先走 get 再走 set，結果落在 session。
- **型別標註。** 轉發屬性保留原本的型別（`Dictionary`、`String`，或不標型別），setter 收到的值與現在的直接賦值相同。
- **類別內部的存取。** view 內部讀 `state` 也會走 getter，結果相同。

只有一種情況會不成立：某個成員被當成節點傳出去，同時又被移走。本設計刻意不移任何節點欄位，所以不會發生。萬一 codex 遇到解析或執行問題，最小的解法是把該成員留在 view，再讓 session 經 `_view` 讀它。

## 去反射

`arena_hand` 新增一個函式，名稱在 hand 自己的作用域內解析，所以打錯會在解析期報錯：

```gdscript
func layout_parts() -> Dictionary:
	# Arena layout mounts these nodes into its panels in this order.
	return {"cards": [cards_row, pager, offers, upcoming], "payment": [stone_summary, payment, stones_row],
		"effect": [effect, actions], "exchange": [exchange_actions]}
```

view 也新增 `layout_parts()`：

- 取 hand 的表。
- 在 `cards` 尾端接上 `feedback`、`recent`。
- 再併入下列各鍵：`field`、`hand`、`page`、`commands`（即 `toggle.get_parent()`）、`speed_box`、`clock`（即 `clock_label`）、`roster`、`inspector`（即 `[detail.get_parent()]`）、`support`（即 `[support_name.get_parent(), support_hp]`）、`log`、`opponents`。

`page` 改成成員，在 `_ready` 建立 `"Page"` 時存下，取代原本 `:84` 用節點名去取。

`arena_layout.install` 的 `:48-87` 改成兩步：

1. 一次取 `var parts: Dictionary = view.layout_parts()`。
2. 依 `cards, payment, effect, exchange, roster, inspector, support, log, opponents` 的次序呼叫 `_fill(id, parts[id])`。

`_make_commands` 改收 `parts`。`_fill` 原本就會略過 `null`，所以拿掉 `"pager" in hand` 的檢查，行為不變。這幾處 `get_parent()` 提前取值也沒有差別，因為先前的搬移只搬子節點，不會改變它們的 parent。

其他三處：

- **`:272` 的 `_view.call("pregame_open")`。** 改成 `_view.pregame_open()`，同樣是執行期的動態呼叫。
- **`layout_geometry.gd:30`。** 這裡是 layout 對自己面板的 reparent，不是反射，不改。
- **`layout_cases.gd` 的 26 處私有存取。** 存取的是 `_panels`、`_items`、`_surface`、`_choose_option`、`_toggle_collapsed`，這些名字與行為都不變，所以不受影響。測試也沒有用替身 view 呼叫 `install`。
