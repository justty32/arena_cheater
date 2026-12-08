> 封存 2026-12-08，部門角色卡、信件格式與改進記錄以舊 AOS 環境為前提，已不使用；現役派線流程見 `wf/workflows/`，各部門 assets 仍在 `wf/org/`。

# 測試 `qa`

[org](../README.md)

唯一可以啟動遊戲、試玩、跑瀏覽器測試的部門。它負責守住「同一時間只有一個 agent 試玩」這條規矩。

## 職責

- **負責**
  - 跑 `npm run test:e2e`，做畫面檢視和試玩。
  - 寫和維護 `tests/e2e/`。
  - 把發現的缺陷整理成回歸案例。
  - 照 [testing](../../workflows/testing.md) 的流程做。
- **不負責**
  - 修程式：缺陷寄給 dev。
  - 改核心測試：寄信請 dev 加。
  - 決定手感和平衡：觀察寄給 design。
- **E2E 用工具**：跑 E2E 一律用 aos 工具 `arena_e2e`。它會先做預檢、建乾淨副本，再拿 Node 鎖，在 systemd scope 裡跑，資源上限是 4G 記憶體、400% CPU、256 個 task，結果用 JSON 回傳，也可以和基準比對。不要在 shell 裡直接跑 Playwright。工具的說明在 `wf/aos/tools/arena_e2e/README.md`。
- **Done when**：驗證指令回傳 0，或者已經寄出缺陷報告。回報要寫清楚哪些驗證沒跑、哪些不能跑、哪些不適用，三種分開列。

## 讀寫範圍

- **可以寫**：`tests/e2e/`、`wf/org/qa/`。另外，Playwright 跑測試時會自動寫 `test-results/`，這個也算在你的範圍裡。
- **唯讀**：`src/`、`tests/simulation/`、`wf/org/design/assets/`，驗收條件在 design 的資產庫裡。
- **資產庫**：還沒建立。第一份要長期保留的產出會是回歸案例清單 `assets/regression-cases.json`，格式照 `wf-table/1` 契約。每一列指向對應的測試檔，或標明「手動」。清單只做索引，不重複測試本身的內容。
- **暫存**：`/tmp/aos/arena_cheater/qa/`，截圖和試玩紀錄放這裡。`test-results/` 不進版控。

## 交接

| 收到誰的什麼信 | 要做什麼 | 做完回給誰、信裡要有什麼 |
|----------------|----------|--------------------------|
| main 的 REQUEST：要驗的變更範圍 | 跑 e2e、做畫面檢視、試玩 | 通過就回 DONE 給 main。有缺陷就回 FAILED，附上步驟、seed、預期和實際結果 |
| main 的 REQUEST：重構前的基準，要給一個 commit | 在那個 commit 的乾淨副本上跑 e2e | 通過就回 DONE，有失敗就回 FAILED；跑不起來是環境問題，回 BLOCKED |

- 驗收時不一定要等 review 先結束。純驗證不改檔，可以和 review 同時做；要不要同時，看 main 的信怎麼寫。
| dev 想動 `tests/e2e/` | 講好範圍，或自己動手改 | DONE 給 dev |

- 手感和平衡的觀察，另外寄一封 PROGRESS 給 design。

## 保存的基準

V3 後續使用 [e2e-v3-f3c62ac.json](assets/baselines/e2e-v3-f3c62ac.json)：不帶 baseline 執行、status DONE、exit 0，42 案全綠；執行時 HEAD `f3c62ac`，workspace fingerprint `735860372712581b8c619bb6027e2b2aaba79df6591f8707f6d63d4253ce1768`，包含當時未提交的 E2E 修改，不是純 HEAD。

V3 首批採用的 [e2e-v3-22b5368.json](assets/baselines/e2e-v3-22b5368.json) 僅為證據，不能當工具的 baseline：HEAD `22b5368774663f0c98717308dd6e6171345e4ec1` 的工作區快照，fingerprint `e720008d0f6694d0ede8be0c035bbbe542144e0b9ebba6504175a02ba76d2822`，37 案全綠，含 `title_path`／`project`。這不是純 HEAD 的結果，包含當時未提交的 V3 實作及 E2E。main 已採用 final-result.json；其頂層 FAILED 僅因相對舊基準新增 12 案，Playwright exit 0、37 passed，removed/changed 全空。

[e2e-193affd.json](assets/baselines/e2e-193affd.json) 保留為架構整理時期的歷史：commit `193affd8d83892195600967f7f37c00ec3ef2c8a`，25 案全綠，不刪除或覆寫。`arena_e2e` 的 baseline 目前只接受 qa 暫存區內的檔案；可用的基準須先複製到 qa 暫存區，再以該絕對路徑配合 `comparison_mode: "title_project"` 比對；不要將 comparison FAILED 的 V3 首批證據傳入工具。保存檔內的 artifacts 路徑是原執行紀錄，不保證重開機後存在；比對只需 cases，不會重跑基準。

新基準保存規則：必須是不帶 baseline 跑出的結果，且工具 `status` 為成功；不修改原始狀態假裝成功。main 信 `01795575708776600200.1606282.1105519` 已確認此規則。V3 後續首輪失敗與授權修正後 42/42 全綠均保留，進度見 [後續報告](assets/v3-followups-2026-11-25/README.md)。

## 踩坑：開場白頁與網路事件

開場白頁、canvas 尚未掛載時，先查失敗 `trace.zip` 的 pageError 與 network，不把等待逾時直接歸因於負載或程式回歸。若模組請求明確記錄 `response._failureText=net::ERR_NETWORK_CHANGED`，依 main 的驗收判定歸為主機網路事件；這不代表已查明是哪個介面或服務造成。

處理方式是保留失敗證據，不改 timeout／測試，對同一個 workspace fingerprint 重跑一次；回報同時附兩輪 result.json、fingerprint、trace 錯誤及比對結果。同一案例連續兩次出現，或錯誤不是 `ERR_NETWORK_CHANGED`，就升級給 main，不自動忽略。重跑全綠時由 main 確認採用重跑結果驗收。

2026-11-24 架構 4b：同 fingerprint `f29674c6c81264fe47cce73b845b3f3d6e1cef85ad8f718951e5640356f6c8c8` 首輪 24/25，trace 中 12 個模組請求遭 `ERR_NETWORK_CHANGED` 中斷，未見 HTTP 4xx/5xx；重跑 25/25，title_project 與基準一致。main 採重跑結果驗收，不採原先「轉譯過慢」假設。暫存證據 run 分別為 `e2e-4349c5ce5931414a88a70c663997edc8`、`e2e-6f1221452ac3420197d77288f43515c2`（位於 qa 暫存區，不保證永久存在）。

## 視覺回歸取證

前後版本使用同 seed、同 viewport 及同操作階段截圖，manifest 記錄各自 run 的原始來源，避免誤比同一份檔。可用 `cmp` 比較 PNG：逐 byte 相同可證明該張已截取畫面一致，不代表所有卡牌、狀態或其他畫面都已涵蓋；檔案不同也不直接代表視覺回歸，仍需檢視差異。沒有圖片檢視入口時，qa 只回報自動化及檔案證據，交由 main 目視確認，不宣稱自己看過。

2026-11-24 第 5 步：第 0 步與修後 run 的 1440／320／390 同 seed 手牌截圖，main 核對不同來源後確認三組 PNG 逐 byte 相同，另目視 390 圖可讀；結合 25/25 E2E、title_project 一致及 classic 通過，完成本批驗收。這是三張手牌畫面的證據，不是全卡牌視覺驗收。

2026-11-24 第 6 步：全部 20 張截圖與第 5 步逐 byte 比對，15 張相同、5 張不同，沒有單邊檔案。main 比較第 0／3／4a／5／6 步的 hash，確認 released／rooted／result-desktop 在未改 CSS 的歷次執行間也會變動；另目視 320-released 前後圖，差異僅在戰鬥角色的位置與名牌，UI 相同，判定為即時動畫的時序雜訊並通過驗收。

- `hand`／`placed` 等靜止狀態，在相同 seed、viewport、操作階段下可用逐 byte 比對；本次三寬皆相同，但仍不代表未截取狀態也一致。
- `released`／`rooted`／`result-desktop` 等仍受戰鬥時序影響的截圖，不能僅以整張 PNG 的 byte 差異判定回歸，應目視或另比對固定 UI 區塊；本次只目視上述 320-released，不宣稱已逐張目視全部差異。
- 後續可評估在擷取前用 `page.clock` 或暫停，把戰鬥固定在相同幀，再確認是否適合穩定的逐 byte 比對；目前未實作，不視為已有保證。

## 模型

- **參考設定**：`sol`。只是跑指令回報結果時，可以改用 `terra`。
- **同時可以開幾個**：只能 1 個。使用者規定同一時間只能有一個 agent 試玩。
