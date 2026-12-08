# 測試導航

| 目錄 | 範圍 |
|------|------|
| [GodotCore/run.gd](GodotCore/run.gd) | 現役核心 runner，含圓場、經典棋盤、回歸與 [舊版 parity fixtures](parity/fixtures.json)。 |
| [GodotUI/run.gd](GodotUI/run.gd) | 現役場景 runner，驗證主場景與輸入接線。 |
| [simulation/](simulation/README.md)、[e2e/](e2e/README.md) | 舊版 Vitest 與 Playwright 案例，保留作行為對照。 |

Godot 4.7.2 的 fresh checkout 先 headless 匯入，再依序執行核心與 UI runner。本機由主 agent 串行排程，指令見 [開發環境](../wf/workflows/dev-env.md)。[Pages CI](../.github/workflows/pages.yml) 同樣依序執行，並將非零退出、逾時及日誌錯誤視為失敗。

Headless UI 測試驗證輸入與狀態轉換。畫面驗收及匯出的 Web 成品實際載入須另行執行。驗收範圍見 [testing](../wf/workflows/testing.md)。
