# 題 3：依賴與資料流（總覽）

範圍：`src/**/*.gd` 47 檔（Classic 1、Core 12、Godot 34）、`scenes/main.tscn`、`project.godot`。事實蒐集，無建議。
拆檔：[圓場呼叫鏈](deps-dataflow-arena.md)｜[經典呼叫鏈與每幀驅動](deps-dataflow-classic.md)｜[邊界與雙套重複](deps-dataflow-boundary.md)｜[場景／設定／uid](deps-dataflow-scene.md)。
資料檔：[deps-edges.json](deps-edges.json)、[state-shape.json](state-shape.json)、[signals.json](signals.json)。

## 1. 依賴邊

- 引用方式只有 `preload("...")` 與 `extends "res://..."` 兩種：全 `src` grep `class_name` 為 0、`load(` 為 0（`git grep` 等價指令：`grep -nE '^\s*class_name|[^_a-z]load\(' src`）。
- 靜態邊 81 條（preload＋extends），動態（untyped 欄位、字串連線、duck-call、資料檔、scene、設定）28 條，皆在 `deps-edges.json`，`group` 欄區分。
- Core 繼承鏈（每層 `extends "res://src/Core/…"`，行 1）：`arena_engine.gd` → `arena_opponents.gd` → `arena_throws.gd` → `arena_items.gd` → `arena_combat.gd` → `arena_damage.gd` → `arena_shared.gd` → `RefCounted`。`arena_shared.gd:3` preload `arena_catalog.gd`；`arena_opponents.gd:3` preload `arena_opponent_policy.gd`；policy `:3-5` preload resources／geometry／tactics。
- Classic 核心 `battle_engine.gd` 無任何 preload。Core 與 Classic 之間無互相引用。
- 被引用最多（靜態 in-degree）：`widgets.gd` 11、`arena_text.gd` 7、`field_paint.gd` 5、`battle_engine.gd` 3（classic_board:5、classic_display:3、classic_view:5）、`classic_display.gd` 3、`input_config.gd` 3。
- 無外向靜態邊的葉檔 13 個：battle_engine、arena_catalog、opponent_geometry／resources／tactics、field_labels、field_paint、field_pointer、input_config、layout_store、arena_text、card_art、card_button。

## 循環與雙向

- 靜態圖（preload＋extends）：**未發現循環**。查法：以腳本解析全部 preload／extends 行建圖，DFS 偵測回邊；另檢查任一對 A→B 與 B→A 是否同時存在，結果 0 對。
- 執行期（不在靜態圖內）的雙向：
  - `arena_view.gd` ↔ `arena_controls.gd`（view preload controls：`arena_view.gd:74,111`；controls 以 untyped `view` 讀寫 view 成員：`arena_controls.gd:14-121`）。
  - `arena_view.gd` ↔ `arena_match_setup.gd`（preload：`arena_view.gd:8`；match_setup 以 `_view` 取 `state`／`engine`、寫 `round_number`、呼叫 `install_round`／`begin_round`：`arena_match_setup.gd:29-99`）。
  - `arena_view.gd` ↔ `arena_layout.gd`（layout 以 `view.get("field"…)` 反射取子控制項：`arena_layout.gd:48-107`；`:272` `_view.call("pregame_open")`）。
  - `arena_layout.gd` ↔ `layout_gesture.gd`（gesture 呼叫 `_layout._reveal_in_dock`：`layout_gesture.gd:113`；`:70` 讀 `_layout.input_config.values`）。
  - Core：`arena_opponents.gd:70,86` 把 `self` 傳給 `Policy.plan/choose_offer(engine,…)`；policy／tactics／geometry／resources 以參數 `engine` 反呼 Core 方法，含底線函式 `engine._card_fighter`（`arena_opponent_geometry.gd:12`）、`engine._position_at`（`:72,73`）。
  - 訊號型：`input_config.gd` ↔ `arena_hand.gd`（字串連線 `arena_hand.gd:27,30`）。

## 狀態與訊號

- 圓場 state 頂層 28 鍵（create_arena 建 21 鍵；7 個後續才出現：pendingDeliberation、opponents、difficulty、opponentOpeningId、latestThrow、winnerId、resultReason）、經典 state 16 鍵，及每鍵誰寫誰讀：見 `state-shape.json`。
- signal：宣告 21 筆自訂、自訂 emit 32 筆、自訂 connect 21 筆、內建 signal connect 37 筆；全表 全表見 `signals.json`（`emit_signal` 為 0）。兩個無接收者的自訂 signal：`arena_field.gd:6 card_dropped`（只有 `arena_view.gd:73` 連線、全 src 無 emit，接收函式 `drop_card` 為 `pass`，`arena_view.gd:245`）與 `card_button.gd:3-5 drag_started/cancelled/finished`（有 emit `:22,32,33`，src 內無 connect）。
