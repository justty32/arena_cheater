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

### 主線已完成的 headless 驗證

| 範圍 | 結果 | 本機日誌 ID |
|------|------|------|
| 根工作樹核心 | 103 案、0 失敗斷言，含舊版 parity。 | `81cdc831262f492889ec08c7305d8f8d` |
| 根工作樹 UI | 字型修正後 121 項、0 失敗。 | `e295d585050b41a29c9b60c1bb460589` |
| 乾淨無 Node 副本 | 匯入通過，當時的 UI 117 項通過。 | 匯入 `79f803603fbc4b02afea9825161e94c5`，UI `62afbbdff97e492aa83e7ffe7b1fd9fa` |
| Windows PCK 匯出與流程 | 匯出成功，圓場與經典模式從開始到結算皆通過。 | 匯出 `0462cdc769af49f1a88a89365499835d`，流程 `022c0b5464f74f929dd0d9ac04992c1a` |
| PCK 預設入口 smoke | Headless 啟動 120 幀後退出。 | `1d9b01101af74bc2ab731d76683c2a48` |

本輪 Windows PCK 重測使用 `.tools/export/ArenaCheater-recheck.pck`，隔離目錄 `.tools/packed-recheck-e044c92850474b9babb96cebf80bb884` 在測試前為空。流程測試以絕對路徑指定 PCK 及 [外部 runner](../../tests/GodotUI/packed.gd)。預設入口 smoke 只用 `--main-pack` 與 `--quit-after 120`，未帶 `--script`。本輪五個命令退出碼皆為 0，stderr 皆為空，stdout 與引擎日誌均未見 `SCRIPT ERROR` 或行首 `ERROR:`。

本機 headless 移植驗證已完成。[覆蓋對照](../../tests/GodotCore/coverage.md) 收錄 181 個舊測試宣告，其中 170 個為 `ported`、11 個為 `replaced`，`partial` 與 `gap` 皆為 0。主線已核對全部映射函式均出現在最終通過日誌。

隨附字型 `arena-sans-tc.ttf` 為 160,504 bytes。停用系統字型 fallback 的 [headless runner](../../tests/GodotUI/font.gd) 掃描 27 份 GDScript、驗證 461 個不同中文字，0 失敗。本機日誌 ID 為 `a796e783705b40fe9e3f7544eefe243a`。

Linux CI 的核心 103 案、UI 121 項和 461 個中文字檢查均為 0 失敗，Web 匯出成功並部署字型修正版 `bc4e980`。 [Actions run 47963012654](https://github.com/justty32/arena_cheater/actions/runs/47963012654)

WSL Chromium headless 線上 smoke 重試仍出現 `ERR_NETWORK_CHANGED`，紀錄在 `.tools/pages-smoke-wsl-retry.json`。Windows 原生 Chrome 首輪只憑狀態遮罩消失判定，截圖仍停在 splash。修正後允許狀態元素移除，且收到 Godot Engine console 啟動訊息才截圖。最終執行退出碼為 0，canvas 已啟動，JS、WASM、PCK 皆為 HTTP 200，失敗清單為空，主線確認截圖為主遊戲畫面且中文可讀。結果在 `.tools/pages-cdp/result.json`，截圖在 `.tools/pages-cdp/live.png`。完整瀏覽器操作、實機及 Windows EXE 驗收尚未完成。
