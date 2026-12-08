# Godot 架構 v2（規格）

[資產庫](../README.md)｜目錄與分期見 [佈局與分期](godot-architecture-v2-layout.md)｜細化計畫 [plans](../plans/godot-architecture-v2/README.md)｜事實底稿 [彙總](../../../../notes/investigations/arch-refactor-2026-12-08/summary/README.md)

**狀態：提案，待使用者定案。** 來源要求是使用者 2026-12-08 的原文（見 [使用者偏好](../../../../workflows/common/user.md)）：重構拆檔、tidy、重新設計架構，程式拆檔交 codex，少寫少跑測試。其餘皆為提案。

## 範圍

只改程式的組織方式、依賴規則與邊界。玩法、數值、state 的鍵、亂數抽取次序、日誌文案都不變，既有核心測試與 parity 重播即驗收，不需要新測試。

## 現況的五個問題

1. 圓場核心用 7 層 `extends` 鏈模擬模組，檔案照繼承次序切；`arena_items.gd` 一檔六種職責。
2. 對手 AI 拿整個 engine 當參數，98 處引用，含私有函式。
3. 介面以 view 當全域，用字串反射取成員，直接寫 state 欄位 7 處。
4. 現役資料與舊 TS 原型混在 `src/`。
5. 圓場與經典兩套模擬各寫一份基礎。

## 設計原則

- **A1 狀態是純資料，規則是純函式。** state 仍是呼叫端持有的 Dictionary。規則模組只有 static 函式，不持有狀態。讀到設定的函式才收 `ctx`，放第一個參數並標型別 `ctx: Config`；純函式不收。`ctx` 是載入後唯讀的設定物件。
- **A2 依賴用 preload 常數明寫，而且必須無環。** 不引入 `class_name`。循環 preload 與不存在的 static 函式都在解析期報錯，分層由解析器守住，取代現在的 untyped `engine.*`。
- **A3 按領域切檔，檔名即職責，單檔不超過 300 行。**
- **A4 單一門面。** 介面、測試、parity 只經 engine；engine 只管步進順序與轉發。
- **A5 介面只送指令、只讀狀態，** 不寫 state 欄位。
- **A6 `src/` 只放現役程式，** 資料在 `data/`，舊版在 `legacy/`。
- **A7 每個檔只搬一次，** 直接落在最終位置。

## 分層與依賴規則

```mermaid
flowchart TB
  ui["src/ui 介面"] --> ae["sim/arena/engine 門面"]
  ui --> ce["sim/classic/engine 門面"]
  ae --> opp["sim/arena/opponents 對手 AI"]
  ae --> rules["sim/arena/rules 規則模組"]
  opp --> rules
  rules --> cfg["sim/arena/config、catalog"]
  rules --> com["sim/common"]
  ce --> com
  cfg -.FileAccess.-> data[("data/*.json")]
```

| 層 | 可以依賴 | 不可以 |
|---|---|---|
| `src/ui` | 兩個 engine 門面、`ui/shared` | 規則模組內部；寫 state 欄位 |
| `sim/arena/engine` | rules、opponents、config | ui |
| `sim/arena/opponents` | rules、config | engine、ui |
| `sim/arena/rules` | 排在自己下面的 rules、config、common | engine、opponents、ui、節點 |
| `sim/classic` | common | arena、ui、節點 |
| `sim/common` | 無 | 其他一切 |

兩個規則模組互相需要時，把共用的一小塊往下抽成新模組，不用回呼或 `call("…")` 繞過。

## 圓場核心

7 層鏈改成規則模組，由低到高。次序即依賴方向，已由細化線以腳本驗證無環，見 [deps](../plans/godot-architecture-v2/deps.md)。

| 模組 | 接手的現有內容 |
|---|---|
| `common/sim_base` | 步長、LCG `next_uint`、倍速表（S2 建立） |
| `config`、`catalog` | 讀 balance、驗證、衍生欄位；卡表 |
| `rules/feedback` | 日誌、效果、數值格式化 |
| `rules/geometry` | 距離、掃掠碰撞、目標合法性、`clamp_fighter` |
| `rules/stones` | `random(state)`、抽石、付款選石與檢查 |
| `rules/equipment` | 雙手判斷、能否裝備、裝備（解掉 `call` 上呼） |
| `rules/status` | buff、體力同步、上糞便持傷、`has_pending_dung_*`、控制狀態 |
| `rules/outcome` | `is_resolving_arena`、生命比例裁決、結算 |
| `rules/deck` | 洗牌、抽牌、揭示、手牌消耗 |
| `rules/damage` | 攻擊力、受傷、擊飛、擊殺獎勵、糞便持傷的推進 |
| `rules/combat` | 箭、近戰、鬥士行動、推擠 |
| `rules/traps` | 放置、移動判定、觸發 |
| `rules/throws` | 發射（原 `_launch_item`）、飛行、落地、命中、拾取、預覽 |
| `rules/card_play` | 可用判斷、驗證、出牌、謹慎思考、`redraw_stones`、`card_fighter` |
| `setup` | 建立開局 state 與七位鬥士 |
| `engine` | 門面：暫停、累積器步進、`_step` 次序、轉發 |

持傷推進放 status 會與 damage 成環；outcome 只依賴 config、feedback，故在 card_play 之下。

門面保留介面與測試現用的全部成員名：圓場公開 API 19 個、測試相容轉發 38 個，另新增 `ctx`；經典 11 個，全屬公開。相容段等測試下次改動時再收。

## 對手 AI

四個策略檔改吃 `ctx` 與規則模組，不再拿 engine。`_position_at`、`_card_fighter` 改成規則模組的公開函式。`opponents/` 分成：`roster`（本場配置）、`turn`（排程與回合，唯一會提交動作的檔）、`policy`、`tactics`、`candidates`（原 geometry，避開規則的同名檔）、`resources`。NPC session 的做法不變。

## 經典模式

`battle_engine.gd` 371 行拆成 `engine`（API 與步進）、`units`（數值表與建立，另收三檔共用的亂數、事件、查找與格式化小工具）、`brain`（行動選擇）、`combat`（傷害與投射物）、`grid`（切比雪夫距離、視線、BFS）。`sim/common` 在 S2 建立，只收兩套逐位元相同的步長、LCG `next_uint`、倍速表；S3 讓經典改用。seed 正規化兩套行為不同，不共用。

## 介面

本輪只做結構，不改任何成員名，UI 測試因此不用重寫。

- **拆 view**：`arena_view` 留作組裝者與門面；回合流程、每幀驅動、所有對核心的指令移到新的 `arena_session`；全量渲染移到 `arena_hud`。view 用屬性轉發保留 `state`、`engine` 等既有成員名。
- **指令化**：倍速、支持者、失焦續行旗標改走 engine 的三個 setter，取代 7 處直接寫入。
- **去反射**：view 與 hand 提供具名的面板來源表，layout 不再用 `view.get("…")`。
- **友元檔**：`layout_gesture` 與 `arena_layout`、`field_pointer` 與 `arena_field` 各是同一類別的分檔，檔頭註明後允許互取私有成員；其餘跨檔不得碰 `_` 成員。
- **清死碼**：沒有發射或沒有接收的 signal、沒有呼叫者的函式。
- **共用存檔**：兩處 `user://` JSON 讀寫合成一個 helper。

view 成員改名、controls 脫離 view、UI 測試改走公開查詢，屬於下一輪，要你另外同意才做。

## 資料與舊版

- `arena-balance.json` 與 meta 搬到 `data/`，匯出設定、測試、字型工具跟著改。
- 舊 TS 原型整包搬到 `legacy/web/`，內部相對路徑不變；讀 balance 的 4 個位置改指 `data/`；meta 的 141 列來源路徑與 `metadata.gd` 的 3 行跟著改。`legacy/` 放 `.gdignore`。
- 本機沒有 Node，舊工具鏈搬完後無法實跑驗證。

## 測試政策

codex 不新增測試，只修因搬檔而斷的路徑與引用；全程不執行 Godot，解析檢查就是主控收件後的第一次 headless 匯入。超過 300 行的 5 個測試檔本輪不拆。每一期結束由主控跑一次 headless 匯入與 CI 那 10 支 runner；動到匯出設定的那一期加跑 PCK 驗證。

## Done when

用 `grep -rn`：`git grep` 搜不到未追蹤的新檔。

- `src/` 下沒有 `.ts`；`src/Core`、`src/Classic`、`src/Godot` 不存在（含其 `.gd.uid`）。
- `grep -rn '^extends "res://src' src/sim` 回傳 0 行。
- `grep -rn 'engine' src/sim/arena/opponents` 回傳 0 行。
- `grep -rn 'call("' src/sim` 回傳 0 行。
- `grep -rnE '^func |^var ' src/sim/arena/rules src/sim/arena/opponents src/sim/common` 及經典 units、brain、combat、grid 回傳 0 行。
- `grep -rn 'src/Core\|src/Classic' src tests tools export_presets.cfg .github` 回傳 0 行。
- `src/` 下每個 `.gd` 不超過 300 行。
- headless 匯入與 CI 的 10 支 runner 回傳 0，測試案例數與[基準](../plans/godot-architecture-v2/baseline.md)相同。
