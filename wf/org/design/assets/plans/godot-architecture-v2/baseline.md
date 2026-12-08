# 測試基準（S0）

[入口](README.md)｜規格 [Done when](../../specs/godot-architecture-v2.md#done-when)

主控 2026-12-08 在 HEAD `3b5aac8` 執行，當時工作區只有文件變動。headless 匯入與 CI 的 10 支 runner 全部回傳 0，沒有 SCRIPT ERROR。

| runner | 數量 |
|---|---|
| core | 103 個案例，0 個斷言失敗 |
| opponents | 463 項檢查 |
| opponent-strategy | 71 項檢查 |
| ui | 223 項檢查 |
| pregame | 67 項檢查 |
| input | 43 項檢查 |
| field | 244 項檢查 |
| hand | 117 項檢查 |
| layout | 83 項檢查 |
| font | 47 支腳本，516 個相異中文字 |

## 用途

S1 到 S4 每期驗收時，各 runner 的案例數與檢查數要與上表相同。數字變了就代表測試被漏跑或被改動，要先查明再提交。

font 的腳本數會因拆檔而改變，這是預期的變化，不算不符，由主控在該期另外記錄新數字。相異中文字數仍要相同。

本機紀錄在 `.tools/godot-runs/`，不進版控。

## 各期驗收紀錄（2026-12-08）

主控每期跑 headless 匯入、10 支 runner 與 PCK 隔離驗證，全部回傳 0，上表數字逐期相同。font 的腳本數依拆檔變動：S1 47、S2 58、S3 62、S4a 62、S4b 64；相異中文字都是 516。提交：S1 `1c27484`、S2 `991a7e7`、S3 `9802787`、S4a `5cfb4f1`、S4b `eb700af`、S5 文件 `c33021a`。CI 以 `8f63fb7` 通過並部署，正式站的 `index.pck` 為 487,764 bytes，與本機 S4b 驗證時匯出的 PCK 大小相同。
