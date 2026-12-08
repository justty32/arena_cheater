# testing — 驗證

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

Godot 4.7.2 是現役驗證入口。所有 Godot 與舊 Node 工作由主 agent 串行排程。從新工作樹先匯入，再執行 [開發環境](dev-env.md) 中的 headless runner。

| 範圍 | 驗收證據 |
|------|------|
| 匯入與編譯 | Headless 匯入完成，日誌無解析錯誤或缺資源。 |
| 核心與回歸 | [Godot runner](../../tests/GodotCore/run.gd) 有執行案例並回傳 0，日誌無 `SCRIPT ERROR`。範圍見 [舊案例對照](../../tests/GodotCore/coverage.md)。 |
| 舊版 parity | 用 [固定 fixtures](../../tests/parity/fixtures.json) 重播相同 seed 與操作，核對開局、資源、命中、經典局及 V3 結算。 |
| 場景輸入 | 載入現役主場景，送入實際 Godot 輸入事件，確認切換模式、開戰、暫停／倍率、圓場出牌與經典介入的狀態變化。只載入場景屬 smoke。 |
| UI 缺字 | 重建[字型子集](../../assets/fonts/README.md)後，匯入並以 headless 執行 `--script res://tests/GodotUI/font.gd`。runner 停用系統字型 fallback，逐字確認共用 theme 的字型能提供中文字形。 |
| 文件 | 核對路徑、導航，以及已驗證與待驗證狀態。 |

## 回歸重點

圓場覆蓋 18 種卡、精確付款、牌庫回收、補牌補石、範圍與陷阱、投送／箭矢與拾取、防禦、定身與持傷，以及 300 遊戲秒後的在途清算與生命比例裁決。經典模式覆蓋雙方／四方、合法格位、seed、倍速、暫停、藥劑及投射物結算。

舊 Vitest／Playwright 案例保留在 [simulation](../../tests/simulation/README.md) 與 [e2e](../../tests/e2e/README.md)，供行為盤點。舊 Node 環境缺少 native 依賴，這輪不連網補裝。

## 判定與狀態

runner 應在失敗、沒有執行案例、逾時或日誌出現 `SCRIPT ERROR` 或行首 `ERROR:` 時判失敗。保留 stdout、stderr 和實跑指令。

### 可自訂競技場介面本機驗證

| 範圍 | 結果 | 本機日誌 ID |
|------|------|------|
| 核心與舊版 parity | 103 案，0 失敗斷言。 | `673d5661f5984cc8ad1b38a930e0c876` |
| 輸入設定 | 43 項，0 失敗。 | `c9f4c1f2a42d45849856e00353e43097` |
| 場地視角與瞄準 | 22 項，0 失敗。 | `85110afc0e524d9fadd8a05727b537c1` |
| 手牌分頁 | 117 項，0 失敗。 | `dc5642c371e54ac69dac5cd4ce4d2096` |
| UI 整合 | 217 項，0 失敗。 | `ec96d5d0a58e4e0681248ddd60002985` |
| 布局 | 77 項，0 失敗。 | `a660ab03b8154bfbb510a1db8a051971` |
| UI 字型 | 掃描 38 份腳本、驗證 500 個不同中文字，0 失敗。隨附字型 173,376 bytes。 | `0b325ecf2d6d4b49b5d931e2ff21ebba` |
| Windows PCK 匯出 | 匯出成功。 | `7aff4cf57e1c48a781ec08e3047c8ce4` |
| Windows PCK 流程 | 在隔離目錄 `.tools/packed-ui-final` 執行[外部 runner](../../tests/GodotUI/packed.gd)，圓場與經典兩種模式均通過。 | `7c40c85b52e7441392a68d893c460c9d` |

本機日誌位於 `.tools/godot-runs/<日誌 ID>/`。介面 runner 與各自範圍見 [Godot UI 驗證範圍](../../tests/GodotUI/README.md)。

### 正式站部署與瀏覽器驗證

`1ffa697` 已部署至 GitHub Pages。 [Actions 執行紀錄](https://github.com/justty32/arena_cheater/actions/runs/47976077196)

主控以 Windows 原生 headless Chrome 驗證正式站，三次執行均以 0 退出、`runtimeErrors` 均為空陣列，主控已檢視截圖。測試產物位於 `.tools/pages-ui-cdp/`，各次目錄如下。

- `76cede3a1881466e93b12d32e5d61a11` 驗證初始畫面、F2 切換布局編輯，以及場地右鍵阻擋瀏覽器選單。
- `e74397fa94ca459a93de0f4cf5eeab8a` 驗證折疊底部面板後場地擴大、滾輪縮放、按 1 選牌後顯示無法施放的叉號與原因，以及開啟操作設定。
- `62b4af43270c43e790ab8d058b13ea1f` 以滑鼠事件將支持者模組拖離右側面板，重載後位置一致。將下一頁由 E 改為 J，重載後設定與手牌翻頁提示皆顯示 J，IndexedDB 資料比對一致。

本輪瀏覽器驗證覆蓋上述操作與重載持久化。完整瀏覽器玩法、真人手感與真實觸控仍待驗收。
