# 2. 狀態模型

[README](README.md)｜全鍵 writers／readers 見 `../state-shape.json`，signal 全表見 `../signals.json`。

## 持有權

兩套核心都是無狀態的 `RefCounted` 引擎，狀態 Dictionary 由呼叫端持有。

- **圓場**：`arena_view.gd:12-13` 持有 `engine` 與 `state`，經 `install_round`（:142-153）交給 `hand.bind`，每幀交給 `field.present`。`arena_match_setup` 反讀 `_view.state`、`_view.engine`。
- **經典**：`classic_view.gd:178` 持有 `_engine` 與 `_state`。
- **核心本身**：只有載入後唯讀的實例欄位（`arena_shared.gd:8-15`）。

## 頂層鍵

圓場共 28 鍵。`create_arena` 建立 21 鍵（`arena_engine.gd:38-43`）。其餘 7 鍵在對局中途才出現：

- pendingDeliberation（`arena_items.gd:184`）
- opponents、difficulty、opponentOpeningId（`arena_opponents.gd:43-46`）
- latestThrow（`arena_items.gd:344`）
- winnerId、resultReason（`arena_engine.gd:104-110`）

對手 actor 另有 14 鍵，資源鍵與玩家同名同形（`arena_opponents.gd:35-39`）。經典共 16 鍵（`battle_engine.gd:45-50`），與圓場同名的只有 status、speed、accumulator、seed。

## 熱點鍵（前 5，人工複核）

我不限接收者名稱，重新 grep 全 src 的賦值、`+=`、append、erase。結果與 state-shape.json 一致：

- **nextId**：12 處寫入、7 檔，是全域配號器。NPC 用 session 配號後寫回（opponents:93）；擊殺獎勵在 damage:150-152 暫借 actor 配號。
- **status**：圓場 4 處（engine:49,95；items:185,201），經典 3 處。另有 policy:13 寫在 preview 複本上。
- **speed**：5 處，全部在介面。
- **effects**：4 處（damage:9、throws:55、items:316、engine:82）。
- **items**：2 處整體寫入（items:337、throws:136）。

## 介面直接寫核心狀態

欄位寫入 7 處，另有 1 處只換參考（`arena_view.gd:143`）：

- **speed 5 處**（arena_view:138,203；match_setup:93；classic_view:179,204）：屬指令性質。核心沒有 setter，且 `src/Classic/README.md:11` 把 `state.speed = 2.0` 列為公開用法。
- **supportedId**（`arena_view.gd:137`）：在 solo 局換支持者，繞過 `configure_match` 的驗證。
- **pendingDeliberation.resumeOnChoice**（`arena_view.gd:210`）：失焦時改核心的流程旗標，決定 `choose_deliberation` 之後要不要恢復執行（items:184,201）。這是唯一改變核心流程語意的寫入。

其餘變更都經核心函式，清單見 `../deps-dataflow-boundary.md` §1。

## signal、場景樹、autoload

**signal**：自訂宣告 21、emit 32、connect 21；內建 signal 的 connect 37；`emit_signal` 0。字串式 connect 只有 `arena_hand.gd:27,30`。

孤兒 signal 兩組：`arena_field.gd:6 card_dropped` 沒有 emit，接收端 `drop_card` 是 `pass`；`card_button.gd:3-5` 有 emit 但沒人 connect。核心沒有 signal，介面在 `_process` 輪詢狀態（`arena_view.gd:268-271`）。

**場景樹**：`main.tscn` 只有一個 `Main` 節點掛 `main.gd`，其餘 UI 全在 `_ready` 用 `.new()` 建。`arena_hand.refresh` 每次清空重建按鈕。`arena_layout.install` 把 23 個控制項 reparent 進 11 個面板。

**autoload 與輸入**：唯一 autoload 是第三方的 `MCPRuntimeProbe`（`project.godot:20`）。專案沒有 `[input]` 段，鍵位由 `input_config.gd` 自管，存在 `user://arena-input.json`。
