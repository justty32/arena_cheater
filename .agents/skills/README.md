# 本專案的 Godot skills

由使用者 2026-12-08 提供的來源選擇安裝，使用官方 skill-installer，範圍僅本 repo；不改使用者全域 skills 或 Codex 設定。

`gamedev-skills/awesome-gamedev-agent-skills` 固定 revision `38c4a0267b7fc7e454a53186992ba30d209f04ac`：GDScript、headless testing、nodes/scenes、UI Control、signals/groups、resources、animation、game UI/UX、input systems。

`logi-cmd/godot-game-studio-agent` 固定 revision `5be6de9fa377fc6ad1691a62dda57cbf4c630aeb`：Godot 工作流程與驗證證據分級。沒有執行其 GodotIQ 全域安裝腳本。

使用者本輪要求優先於上游範例：只用 GDScript，所有引擎測試一律 headless，盡量離線，快取與產物留本 repo，控制 CPU／記憶體，不以 headless 結果聲稱畫面或實際手感通過。部門與閱讀要求仍依 `wf/`。

這些技能在後續需要時才讀取，安裝不等於已執行它們附帶的腳本。

## 重疊技能比較

已對照 `vl4dt/godot-skills` (`1ae280d35f2cc3931d4d8eb63f4bac82d6acf4a0`) 與 `thedivergentai/Game-Dev-Agentic-Skills` (`db004d74c40686ca2f7a35fe067b119a9cda593e`) 的同類內容。保留上述九項 gamedev 技能：原生 SceneTree headless 測試不需額外框架，涵蓋 Variant 型別、場景、UI、輸入、訊號、動畫與資源生命週期，較符合本專案需求。Studio 補足工作流程。

實測既有編譯檢查器可通過正常腳本、以非零狀態拒絕錯誤腳本；vl4dt code-review 的 lambda 範例在 `_ready()` 宣告 callback，卻在 `_exit_tree()` 使用，已重現作用域編譯錯誤。其他來源可供個別議題參考，目前不再安裝重疊技能。
