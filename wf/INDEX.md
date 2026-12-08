# INDEX — arena_cheater 專案地圖

奇幻類自走棋，主要看點為場邊作弊；現役為 Godot／GDScript，舊網頁原型保留在 `legacy/web/` 供對照。

## 專案入口

| 路徑 | 內容 |
|------|------|
| [README.md](../README.md) | 人的入口與目前可用內容 |
| [PROJECT.md](../PROJECT.md) | 原始需求、已確認方向與待定玩法 |
| [戰鬥原型](../docs/combat-prototype.md) | 操作、試玩規則與邏輯／畫面邊界 |
| [經典原型](../docs/classic-prototype.md) | 舊版棋盤原型的操作與規則 |
| [AGENTS.md](../AGENTS.md) | Agent 薄入口 |
| [CLAUDE.md](../CLAUDE.md) | Claude Code 轉址 |
| `.gitattributes`／`.gitignore` | LF 換行設定與本機環境／工具快取排除 |
| `wf/tools/` | 自帶工作流檢查與資料檔工具；不屬於遊戲程式 |

## 工作流入口

| 檔案 | 角色 |
|------|------|
| [WORKFLOWS.md](WORKFLOWS.md) | 意圖 → 工作流派發器 |
| [common/README.md](workflows/common/README.md) | 共用慣例與使用者資訊 |
| [planning.md](workflows/planning.md) | 想法、下一階段與規格落點 |
| [STRUCTURE.md](STRUCTURE.md) | 結構整理參考 |
| [SESSION-LOG.md](SESSION-LOG.md) | 只列進行中工作 |
| [WAIT_USER.md](WAIT_USER.md) | 只列必須由使用者處理的阻礙 |
| [import.md](import.md) | 導入來源、版本與適配範圍 |
| [org/README.md](org/README.md) | 各部門資產庫（角色卡與 aos 設定已封存） |
| [archive/README.md](archive/README.md) | 封存文件索引 |

遊戲原始碼在 `src/`，Godot 核心、介面與 parity 測試在 `tests/`；檔案職責見 [code map](workflows/common/code-map.md)，啟動見 [dev-env](workflows/dev-env.md)，驗證見 [testing](workflows/testing.md)。
