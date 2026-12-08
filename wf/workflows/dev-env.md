# dev-env — 開發環境與指令

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

## 環境與相依

現役專案使用標準版 Godot 4.7.2 與純 GDScript，Windows 使用根目錄的 `Godot_v4.7.2-stable_win64.exe` 與 console 版。本機驗證可以離線進行，無需 .NET、Node 或 npm。工作流文件工具仍可使用 Python 3。專案內 skills 與 Native MCP 見 [Godot 工具說明](../../tools/GODOT-TOOLS.md)。

## 匯入與測試

由主 agent 在 repo 根目錄按順序使用 PowerShell 7.2 以上執行。先停止同專案的 MCP editor。全新工作樹須先建立 Godot 匯入快取，再執行 runner。

```powershell
. ./tools/godot-env.ps1
Invoke-GodotHeadless -GodotArguments @('--import') -TimeoutSeconds 180
Invoke-GodotHeadless -GodotArguments @('--script', 'res://tests/GodotCore/run.gd')
Invoke-GodotHeadless -GodotArguments @('--script', 'res://tests/GodotUI/run.gd')
```

上列只是最小子集，CI 完整清單以 [pages.yml](../../.github/workflows/pages.yml) 為準：一個匯入步驟（`--import`）加 10 支 runner。GodotCore：`run.gd`、`opponent_cases.gd`、`opponent_strategy_cases.gd`；GodotUI：`run.gd`、`pregame_cases.gd`、`input_config_cases.gd`、`field_controls_cases.gd`、`hand_pages_cases.gd`、`layout_cases.gd`、`font.gd`（皆在 `tests/` 下）。

helper 使用 repo 內的快取、日誌與單一工作鎖。驗收範圍與實跑結果見 [testing](testing.md)。commit 前以 `pwsh ./tools/check-tracked-size.ps1` 確認 git 追蹤檔與 index blob 皆不超過 1,000,000 bytes，超標時列出路徑並以結束碼 1 失敗。舊 TypeScript／Vite 與 npm 設定保留供行為對照，既有 oracle fixtures 可由 Godot 測試讀取。

## GitHub Pages

現有 [Pages 工作流](../../.github/workflows/pages.yml) 會在 CI 安裝標準版 Godot 4.7.2 與對應 templates，依序執行 headless 匯入、核心／parity 與場景測試。通過後匯出 Web 至 runner 暫存目錄，確認必要產物齊全才交給 Pages。沿用 `main` 推送與手動觸發、部署條件、權限和環境規則。

[export_presets.cfg](../../export_presets.cfg) 包含 Windows Desktop 與 Web。Web 預設停用執行緒，避免依賴跨來源隔離標頭。本機未安裝 Web templates，Web 匯出使用 CI 安裝的版本相符模板。 [部署與驗證紀錄](testing.md#判定與狀態)

## Codex CLI

主控從 PowerShell 派 codex（codex-cli 0.174.0）：提示詞以 `/goal` 開頭，不加 `--ephemeral`；加 `-c 'approval_policy="never"'`；沙箱保持開啟。Store 版 `pwsh` 在沙箱內開不了，所以只在該行程的 `PATH` 拿掉含 `WindowsApps` 的項目，codex 會改用 Windows PowerShell 5.1，不改系統或使用者設定。沙箱內指令加 `-NoProfile`；編輯一律用 `apply_patch`，不用 `Set-Content`、`Out-File` 或重導向（會破壞 UTF-8 與 LF）。`.git` 唯讀，不能 `git add`、`git mv`，`Remove-Item -Force` 也被拒；git 寫入由主控做。codex 不執行 Godot。

```powershell
$codex = (Get-Command codex).Source; $old = $env:PATH
$env:PATH = ($env:PATH -split ';' | Where-Object { $_ -and $_ -notmatch 'WindowsApps' }) -join ';'
try { & $codex exec -s workspace-write -c 'approval_policy="never"' -C <repo 根> -o <輸出檔> '/goal …' } finally { $env:PATH = $old }
```

## Done when

在 fresh checkout 完成 Godot 匯入與 [測試規定](testing.md) 的對應驗證，命令與 [程式碼導航](common/code-map.md) 一致。Web 匯出另以實際產物和瀏覽器載入結果驗收。
