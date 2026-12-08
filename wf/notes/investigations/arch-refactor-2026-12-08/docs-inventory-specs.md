# 題 5、6　兩週未動的檔；已完成未封存的 spec／plan

## 題 5　兩週以上沒動（[docs-stale.json](docs-stale.json)）

做法：`git log --since=2026-11-24 --name-only --pretty=format: -- wf docs` 取「近兩週動過」集合，對 `git ls-files wf docs`（405 檔，不含本批未追蹤產物）取差集；最後日期取自一次 `git log --name-only --pretty=format:@@%ad --date=short -- wf docs` 的第一次出現（raw/t6-stale.py、raw/t6-lastdate.json）。

- 近兩週動過 241 檔；**未動 164 檔**（其中 md 54；`wf/aos/defs` 佔 76 檔含 README）。欄：`path`、`last_commit`、`bytes`、`kind`、`area`。
- 未動 164 檔的最後 commit 日：2026-10-29 22 檔、11-11 2、11-17 2、11-23 109、11-24 29。動過的 241 檔最後日：11-24 36、11-25 177、12-08 28。
- 邊界說明：`--since=2026-11-24`（不含時分）被 git 解成「11-24 的當下時分」（實測 12-08 14:19 → 約 11-24 14:19）。故最後日為 11-24 的 29 檔是早於該時分的 commit（例：wf/INDEX.md 最後 `97d460a` 2026-11-24 09:30 +0800）。要以整日算須自行改邊界。
- 未動檔按區：`wf/aos/defs` 76、`wf/org/design` 15、`wf/aos/tools` 13、`wf/tools` 12、`wf/notes/investigations` 9、`wf/workflows`（含 common、tidy、refactor、feature-dev）17、`docs/design-sources` 4（11-11～11-23）、`wf/org/{integration,kb,review,dev,qa}` 共 10、wf/org 直屬 1、其餘 wf 頂層 6（INDEX、STRUCTURE、WORKFLOWS、import、aos/README、archive/bear-trap-plan-2026-11-23.md）加 docs/classic-prototype.md 1。
- 未動的 md 54 檔重點：2026-10-29 者 11（wf/import.md、workflows 的 analysis／patch／investigation／TEMPLATE、common/README／gotchas／reply-style、feature-dev／refactor README、tidy/content-trim.md）；`wf/tools` 全 11 個 .py／json 皆 10-29，find_big_lists.py 11-23；wf/WORKFLOWS.md 11-23；wf/STRUCTURE.md、wf/INDEX.md 11-24；docs/classic-prototype.md 11-11。
- 限制：`git log --name-only` 不追蹤改名，改名後的檔以新路徑最近出現日期為準。

## 題 6　spec／plan 狀態（[docs-specs-plans.json](docs-specs-plans.json)，17 列）

找法：`git ls-files wf docs` 篩檔名或首行含 spec／plan／規格／計畫，再讀檔內狀態字樣，對照 wf/archive/README.md、wf/SESSION-LOG.md、wf/org/design/assets/README.md 與 git log。

**已封存（wf/archive/，8 檔）**：customizable-arena-ui、rival-wizards-prebattle、rival-wizard-ai 各 spec＋plan（6 檔，檔頭「> 封存 2026-12-08」，archive/README.md:8-13 有列，對應實作 1ffa697／d6f3204／1232fed，封存 commit 043d888／06016fe／3b5aac8）；bear-trap-plan-2026-11-23.md（README.md:7 有列，但檔頭無「> 封存」行）；v3-first-slice-plan-2026-11-25.md（封存 commit bc227ce，**archive/README.md 無此列、檔頭也無「> 封存」行**；design/assets/README.md:28、specs/v3-first-slice.md:3 直連此檔）。

**未封存、實作已交付者**：

| 檔 | 證據 |
|----|------|
| wf/org/design/assets/specs/bear-trap.md | :7「已於 079c602 實作…實作計畫已封存」；:57 真人趣味未驗；README roadmap「已落地，工程驗證完成」 |
| wf/org/design/assets/specs/v3-first-slice.md | 檔內 :7 仍寫「2026-11-25 提案，不是落地完成宣告」；README roadmap「實作完成，工程驗收通過…待遊戲策劃確認」；decisions.md:18 暫定定案；commit 03b15e1、bc227ce；SESSION-LOG.md:21「V3 機制／數值標暫定待策劃確認」 |
| wf/org/dev/assets/v3-sandbox-2026-11-25/spec.md | 上列的 6517 bytes 早期快照，:7 同為「提案」；:3 三條連結全壞 |
| wf/org/design/assets/audits/pd10-2026-11-25/README.md | :5「分析已完成」；SESSION-LOG.md:20 待策劃回看 |

**未封存、自述仍有未完成**：specs/cheating-arena-v2.md（README:20「完整 V2 仍未完成」）、plans/cheating-arena.md（V2 三切片已落地，P4／P5 後續）、specs/cheating-arena.md（:5 部分被 V2 取代，快版已落地）、specs/visuals.md（無狀態字樣，缺證據判斷完成與否；Godot 現以程式繪製，docs/combat-prototype.md:89）。

**其他**：docs/design-sources/*.txt 為使用者原文，非 spec；wf/workflows/planning.md 為 364 bytes 入口。SESSION-LOG.md 目前 open 項沒有任何一條指向這些 spec／plan 的施工中狀態（讀取時工作區版本，他人修改中）。
