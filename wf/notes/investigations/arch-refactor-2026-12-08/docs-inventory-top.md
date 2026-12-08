# 題 7　docs／根目錄文件結構與寫入者

標題樹全表在 [docs-headings.json](docs-headings.json)（`file`／`line`／`level`／`heading`，略過 code fence）。bytes／行數取自 `git show HEAD:<檔>`（raw/t6-heads.py）。

## 規模

| 檔 | bytes | 行 | 標題 | 備註 |
|----|------:|---:|------|------|
| README.md | 2012 | 22 | `#` 1、`##` 3：本機入口／開發與發布狀態／專案文件 | 人的入口 |
| PROJECT.md | 12497 | 133 | `#` 1、`##` 11：現況（2026-12-08）、原始需求、最新來源與捕獸夾（11-23）、V3 第一切片（11-25）、V2 需求方向（11-17）、前版規劃方向（11-11）、快版試玩回饋、原型階段已確認方向（10-29）、使用者戰鬥需求原文（:81）、舊原型與尚未定案的玩法、技術與參考範圍、現況與下一階段 | 超 8192；章節按日期堆疊，含使用者原文段（:17、:81 起） |
| AGENTS.md | 2003 | 23 | `#` 1、`##` 2：開場與入口、鐵律 | :23 `<!-- wf-kernel v0.6 (2026-09-02) -->`；:10 有 `<!-- wf-insert:AGENTS -->` |
| CLAUDE.md | 275 | 3 | 無標題 | 一行「去讀 AGENTS.md」 |
| docs/combat-prototype.md | 22496 | 127 | `#` 1、`##` 9、`###` 2：試玩操作（:5，44 行）、圓場與戰鬥（含時限與勝負、現值與暫定範圍）、卡牌與資源設定、畫面與模擬邊界、尚未完成的內容、捕獸夾驗證與已知限制（:103）、V3 驗收與已知限制（:109）、對手巫師策略（:113）、驗證 | 單檔最肥；:103、:109 為歷史驗收記錄 |
| docs/classic-prototype.md | 5301 | 51 | `#` 1、`##` 6 | 最後 commit 2026-11-11 |
| docs/design-sources/*.txt（6）、*.pdf（1） | 43–8226、PDF 415710 | 1–198 | 無 | 使用者原文；PDF 的「行數」無意義 |

## 誰可以寫（條文出處）

- **README.md、PROJECT.md、docs/**：wf/org/design/README.md:13「這些文件只有策劃能寫」、:30 可寫 `README.md`、`PROJECT.md`、`docs/`；wf/org/README.md:73 放置表「給人看的產品說明，或使用者提供的原文：docs/、PROJECT.md、README.md（design 寫）」；wf/org/dev/README.md:16「寄信請 design 改」、:25 `docs/` 對 dev 唯讀；wf/org/kb/README.md:15 kb 只管這些文件的「導航」、:18 內容寫信給 design。**以上都是 aos 部門體系的條文**（見題 4）；現役 wf/workflows/common/user.md「2026-12-08 本輪最新要求」沒有針對 README／PROJECT／docs 的寫入者規定，查不到取代條文。
- **docs/design-sources/**：design/README.md:30「只能新增使用者提供的原文，已經在裡面的不能改」；wf/org/integration/README.md:19、:27 原文照原樣提交、不修空白；wf/org/design/assets/README.md「需求原文：使用者提供的逐字文字，僅正規化換行」；user.md 2026-12-08 兩節要求使用者原文逐字保留（tidy/content-trim.md 同）。
- **AGENTS.md**：wf/STRUCTURE.md:13、:16、:18、:20（最頂薄路由器、下層不向上連、鐵律 3–5 條）；wf/workflows/tidy/README.md:46、:49 禁區「不碰 kernel 檔與 AGENTS.md 實質內容」，只准連結路徑修改；wf/org/kb/README.md:22 鐵律只能提案由 main 問使用者、:28 只可修連結；wf/org/README.md 無專條。AGENTS.md:23 標 kernel v0.6。
- **CLAUDE.md**：wf/INDEX.md:14「Claude Code 轉址」；wf/import.md:9 保留於根目錄。寫入者條文：查不到。
- **README.md 的連結**：README.md:22 連 wf/org/design/assets/README.md「規劃入口」。AGENTS.md:9 連 wf/workflows/planning.md（364 bytes 入口，存在）。
- 工作流面：wf/workflows/common/conventions.md:9「文件：繁體中文，區分已確認、提案、實作與驗收，保留來源原文」，未提寫入者。
- 設計文件分工另見 wf/workflows/common/user.md「對手巫師 AI 完善（2026-12-08 當輪）」：該輪設計分工限 repo 內更新規格、計畫、資產入口、使用者原文及該節（當輪限制，非長期條文）。

## 沒查到的

- 沒有任何條文規定 docs/combat-prototype.md 或 PROJECT.md 的章節歸屬或大小上限；套用的是 STRUCTURE.md:26-28「使用手冊／產品文檔單檔 > 300 行／8192 為檢視訊號」。
- README.md 無「作者」欄位或檔內署名。
