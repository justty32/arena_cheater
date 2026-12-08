# 題 4　以舊環境為前提的文件

逐檔明細（78 個 md＋6 組非 md）在 [legacy-docs.json](legacy-docs.json)：欄 `premise_legacy`（是／部分／否／記錄性質）、`premise`（前提是什麼）、`hit_lines`（命中行號）、`by_tag`（NODE／TMP／AOS／MAIL／WSL 各自行號）、`active_counterpart`。命中原文 803 行存 raw/t6-legacy-grep.txt（含 .agents、addons、json／log）；判讀用 raw/t6-legacy.py＋t6-legacy2.py（標籤正規式見腳本）。`git grep` 的 `Node` 在 .agents、addons 是 Godot Node，已不計。

## 現役對照（判讀基準）

- 無需 Node／npm：wf/workflows/dev-env.md:7；舊 TS／Vite／npm 僅保留對照：dev-env.md:20、conventions.md:12、testing.md:20。
- 驗證＝Godot headless（`Invoke-GodotHeadless` 匯入、tests/GodotCore/run.gd、tests/GodotUI/run.gd）：dev-env.md:11-14、testing.md:5；CI 同序見 .github/workflows/pages.yml:64-74；PowerShell／MCP helper 見 tools/GODOT-TOOLS.md。
- 協作＝Claude Code 主 agent 派 sub agent、Godot 由主 agent 串行、暫存導向 `.tools/`：wf/workflows/common/user.md「2026-12-08 本輪最新要求」與 :74。
- 現役文件自己已標舊環境：wf/SESSION-LOG.md:16「原 AOS／Node 工具與鎖屬舊環境，適用性待確認」、:22-24；wf/WAIT_USER.md:15。

## 舊前提四類（各類的代表行）

| 前提 | 典型出處 |
|------|----------|
| aos 部門＋agent-fsm＋信件（REQUEST／DONE／BLOCKED／FAILED） | wf/org/README.md:19-25（部門表）、:41、:50、:93-105；wf/org/letters.md 全檔；wf/org/{design,dev,qa,review,integration,kb}/README.md 的「收到誰的什麼信」表（design:50-55、dev:32-38、qa:30-38、review:27-29、integration:40-42、kb:34-37）；wf/aos/README.md 全檔、wf/aos/defs/*/README.md |
| Node 一次一個鎖＋systemd scope（4G／400%／256） | wf/org/README.md:83、:85（鎖檔 `/tmp/aos/arena_cheater/locks/node.lock`，全機共用）；wf/org/dev/README.md:18；wf/org/qa/README.md:18；wf/workflows/decisions.md:23；wf/org/letters.md:14 |
| `npm test`／`npm run build`／`npm run test:e2e`／Playwright／Vite | wf/org/dev/README.md:19（Done when）、wf/org/qa/README.md:10、:23；wf/aos/tools/arena_verify/README.md:15；wf/aos/tools/arena_e2e/README.md:23、:31；wf/org/design/assets/plans/cheating-arena.md:13、:17、:23、:33、:99；PROJECT.md:127；wf/org/qa/improvements.md |
| `/tmp/aos/arena_cheater/` 暫存、留言板、WSL 路徑 `/mnt/c` | wf/org/README.md:64、:77、:79；各部門 README 的「暫存」列（design:45、dev:27、qa:26、review:23、integration:36、kb:30）；wf/import.md:5、:11、:17；wf/aos/defs/daemon/README.md:5 |

## 分類統計（legacy-docs.json 的 `premise_legacy`）

- **是（規範文整份以舊環境為前提）24 個 md＋3 組非 md**：wf/org/README.md、letters.md、六個部門 README、wf/aos/README.md、wf/aos/defs/*/README.md（9，含 daemon）、wf/aos/tools/{arena_verify,arena_e2e}/README.md、wf/org/{integration,kb,qa,review}/improvements.md（4，提案對象為 aos 工具／agent-fsm）。
- **是（歷史）**：wf/import.md（2026-10-29 導入記錄，`.claude/commands/` 提及處 repo 內無 `.claude/` 追蹤檔）；wf/workflows/decisions.md:21-24（決策列未標作廢，:23 為 Node 一次一件）。
- **部分 5 個 md＋1 組非 md**：wf/INDEX.md:3、:30、:33（寫「可試玩的網頁戰鬥原型」、「瀏覽器測試在 tests/」）；PROJECT.md:127；docs/combat-prototype.md:105、:111（驗收紀錄句）；wf/WORKFLOWS.md:49（信件軸）；wf/aos/tools/review_move_check/README.md。
- **記錄性質 38 個 md＋2 組非 md**：wf/org/{dev,qa,design,review}/assets 與 review 下的 2026-11 報告、wf/notes/investigations 的 aos／org-retro／multi-agent-roles；內含舊指令與路徑，但為過往證據。
- **否（只敘述保留對照）9 檔**：dev-env.md、testing.md、conventions.md、code-map.md:25、user.md、data-files-fmt.md、tidy/gotchas.md:39 等。
- **非 md**（表末 6 列）：wf/aos/defs 非 md 定義檔 90 個（body／fsm／interfaces／loop／system／_entry）中 50 個各有 1 行命中 aos、wf/aos/tools 內 .py 與 _tooldef.json、wf/org/{dev,qa}/assets 證據 json／log（73 檔 380 行命中，清單 raw/t6-nonmd-hits.txt）。

## 沒查到的

- 未逐列判讀 wf/WORKFLOWS.md 派發表（:15-25）是否整體依舊 kernel 流程；只確定 :49 寫 multi-agent 信件軸。
- wf/org/*/assets 內部分 md 命中僅 1–2 行（例如 audits）；其歸類為「記錄性質」是依檔案角色，不是逐行確認其前提是否仍有人照做。
- 未確認 `~/aos-home`、`eca-aos` 等 repo 外環境是否仍存在（repo 外，不查）。
