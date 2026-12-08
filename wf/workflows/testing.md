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

舊 Vitest／Playwright 案例保留在 [simulation](../../legacy/web/tests/simulation/README.md) 與 [e2e](../../legacy/web/tests/e2e/README.md)，供行為盤點。舊 Node 環境缺少 native 依賴，這輪不連網補裝。

## 判定與狀態

runner 應在失敗、沒有執行案例、逾時或日誌出現 `SCRIPT ERROR` 或行首 `ERROR:` 時判失敗。保留 stdout、stderr 和實跑指令。

### 對手巫師 AI 改進

[本輪驗證紀錄](testing-rival-wizard-ai.json) 共 14 列，13 項通過、1 項負向自測按預期退出 1。候選 60 局與 Windows PCK 圓場、經典流程均通過。[QA 對局評估](../org/qa/assets/opponent-evaluation.md) 保存矩陣對照與到期 tick 尾部追蹤。

`1232fed` 已部署至 Pages。正式站確認 0／3／6 名對手配置、NPC 擲石、野性成長、換石及三局重開。補驗確認對手退出灰化、熊勝結算，以及重試保留原配置並重新開戰。 [Actions 執行紀錄](https://github.com/justty32/arena_cheater/actions/runs/47991570094)

### 對手巫師與戰前介面

[本輪驗證紀錄](testing-rival-wizards-prebattle.json) 共 18 列，16 項通過、2 項負向自測按預期退出 1。對手巫師初版 `d6f3204` 已部署，正式站戰前流程與對手出手驗證通過。 [Actions 執行紀錄](https://github.com/justty32/arena_cheater/actions/runs/47981937161)

含手機遮擋修正的場邊巫師版 `aae6902` 已部署。主控核對正式站四張截圖，1280×900 的 0／3／6 名對手配置正確，390×844 的六對手畫面中，玩家與六名對手共七位巫師的帽、袍、杖與名稱皆可辨識。出手閃光由本機 Field／UI 測試驗證。退出灰化經源碼覆審。正式站截圖驗證可見站位。 [Actions 執行紀錄](https://github.com/justty32/arena_cheater/actions/runs/47984847709)

`id` 與 `scope` 識別驗證項目，`status` 與 `result` 記結果，`evidence` 記日誌 ID、部署版本或瀏覽器產物，`runner_path` 導向驗證入口。本機日誌位於 `.tools/godot-runs/<日誌 ID>/`。介面 runner 與範圍見 [Godot UI 驗證範圍](../../tests/GodotUI/README.md)。

前一輪可自訂競技場 UI 的部署版本為 `1ffa697`，詳見[歷史 Actions 執行紀錄](https://github.com/justty32/arena_cheater/actions/runs/47976077196)。

架構 v2 重構版 `8f63fb7` 已部署至 Pages（2026-12-08）；本機每期的 headless 數字見[驗收紀錄](../org/design/assets/plans/godot-architecture-v2/baseline.md)，正式站的實機操作尚待使用者確認。一次 push 的最新提交若帶 `[skip ci]`，整次 push 都不會跑工作流程；含程式變更的 push 要讓最後一個提交不帶此標記，或事後補一個空提交。
