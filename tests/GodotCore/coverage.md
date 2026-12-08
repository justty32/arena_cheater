# Godot 回歸測試覆蓋

[逐案對照資料](coverage.json) 收錄舊 `legacy/web/tests/simulation` 的 181 個測試宣告。參數化測試以一個宣告計。欄位記錄舊測試的類別、檔案、行號、案例名稱、新函式與覆蓋狀態。`ported` 表示已移植對應斷言。`replaced` 表示舊版以 DOM 或 TypeScript 原始碼正規表示式驗證的契約，已由實際 Godot 檢查驗證。`partial` 表示只覆蓋部分情境，`gap` 表示尚無對應。

目前 170 個 `ported`、11 個 `replaced`、0 個 `partial`、0 個 `gap`。這些是舊宣告的映射筆數，Godot 核心 runner 實際通過 103 案。主線已核對全部映射函式均存在，且出現在最終通過日誌中。

[固定快照](Fixtures/) 保存由舊 TypeScript 轉出的入場 RNG、資源序列、平衡值與卡面原文。[整局重播](parity.gd) 另讀取由舊引擎產生的 [26 個案例](../parity/fixtures.json)，逐步比對命令回傳與狀態。

主線串行執行 `Godot --headless --path . --script tests/GodotCore/run.gd`。加上 `-- --self-test-failure` 可驗證失敗退出碼。
