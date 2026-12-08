# 4. 超標與拆檔候選

[README](README.md)｜區段取自 `../gd-cards-*.json` 的 `sections` 欄；tests 的區段是我依函式行號整理的。

已抽到 [split-candidates.json](split-candidates.json)（15 列）。欄位：`path`、`lines`、`over_300`、`multi_rank`（一檔多職責排名，空白表示不在前 10）、`sections`（行號與職責）、`note`。

**超過 300 行**：
- src 4 支：arena_items 430、battle_engine 371、arena_view 328、settings_panel 308。另有 3 支在 293–299 行：arena_field、classic_view、arena_hand。
- tests 5 支：equipment 656、classic 349、pregame_cases 338、integration_controls 320、layout_cases 304。

**多職責前 10**：arena_items → arena_view → battle_engine → classic_view → arena_field → arena_hand → settings_panel → arena_layout → input_config → arena_shared。

**切分時的牽連**：
- `arena_items` 是鏈的第 4 層，上層與 AI 都呼叫它。
- view 與 hand 共 23 個成員被 layout 以字串取用。
- `arena_field` 被測試耦合最深（15 列）。
- `battle_engine` 沒有 preload，只被 Classic 介面 3 檔與 `tests/GodotCore/run.gd:4` 引用，搬動成本最低。

STRUCTURE 只有 300 行的訊號門檻與通用拆法，沒有程式碼專章（C29、C34）。
