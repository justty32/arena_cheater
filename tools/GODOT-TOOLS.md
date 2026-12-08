# Godot skills 與 MCP

2026-12-08 完成專案內安裝。技能來源、固定 revision 與重疊比較見 [skills 說明](../.agents/skills/README.md)。MCP 外掛的來源、固定 revision 與本機修正統一見 [addon 紀錄](../addons/godot_mcp/LOCAL-CHANGES.md)。

## 使用方式

在本專案根目錄使用 PowerShell 7.2 以上：

```powershell
pwsh -NoProfile -File tools/godot-mcp.ps1 start
pwsh -NoProfile -File tools/godot-mcp.ps1 status
pwsh -NoProfile -File tools/godot-mcp.ps1 stop
```

需要根目錄的 Godot 4.7.2 Windows 一般版與 console 執行檔。helper 啟動 headless editor，最多四顆邏輯 CPU、20 FPS；環境、日誌與 PID 留在 `.tools/`。45 秒內完成 MCP 握手才回報成功。status 顯示記憶體與累計 CPU；用完 stop，避免與其他引擎驗證同時運作。服務沒有硬性記憶體上限。

`.codex/config.toml` 指向 `http://127.0.0.1:19080/mcp`。Codex 載入專案設定並重新連線後才能使用；當前對話的工具清單不保證即時更新。技能可在下一輪使用。若服務未啟動，HTTP MCP 無法連線，先執行 start 再重新連線。

上游提供 30 個工具；專案設定停用 `run_project`，遊戲測試仍使用 headless runner。外掛啟用時會登記 `MCPRuntimeProbe` autoload。`.tools/`、舊網頁依賴與 `wf/` 不參與 Godot 資產匯入。

## Headless 驗證工具

`tools/godot-env.ps1` 提供 `Invoke-GodotHeadless`，由主線串行排程。預設以 repo 根目錄為專案路徑。使用 `-ProjectPath` 可以指定 repo 內已存在的隔離目錄，再以 `--main-pack` 載入待驗證的 PCK，讓測試從沒有原始碼的目錄啟動。helper 掃描日誌中的 `SCRIPT ERROR` 與行首 `ERROR:`，即使引擎回傳 0 也會判定失敗。

## 驗證範圍

隔離專案完成 initialize、tools/list（30 項）和 get_project_info，修正後沒有引擎錯誤。編譯檢查技能通過正常腳本並以非零狀態拒絕錯誤腳本。

正式專案完成 initialize、get_project_info（名稱「詐賭競技場」）、loopback listener、重複 start 與 stop 驗證。測試時約 753 MiB working set；驗證完已停止服務。原始日誌留 `.tools/mcp/` 與 `.tools/mcp-smoke/`。

主線已在乾淨無 Node 副本通過 headless 匯入與當時的 UI 117 項檢查。根工作樹通過核心 103 案與 UI 121 項，後者包含之後加上的 4 項偏好檢查。日誌 ID 見 [驗證紀錄](../wf/workflows/testing.md#主線已完成的-headless-驗證)。

最新 Windows PCK 在無原始碼目錄使用 `-ProjectPath`、`--main-pack` 與 [外部驗證 runner](../tests/GodotUI/packed.gd)，圓場與經典模式皆通過從按下開始到結算的 headless 驗證。CI 已部署 Web 字型修正版 `bc4e980`，Windows 原生 Chrome headless 載入與啟動通過，主線從主遊戲截圖確認中文可讀。完整瀏覽器操作、實機及 Windows EXE 驗收尚未完成。 [部署與驗證紀錄](../wf/workflows/testing.md#判定與狀態)
