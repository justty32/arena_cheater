# 文件與 wf/ 盤點（題 6）入口

只列事實與出處。截至 2026-12-08，HEAD `3b5aac8`；工作區另有 `wf/SESSION-LOG.md`、`wf/workflows/common/user.md` 被他人修改、`wf/notes/investigations/arch-refactor-2026-12-08/` 未追蹤。bytes 以 HEAD 為準。

| 檔 | 內容 |
|----|------|
| 本檔 | 指令、題 1（擠／肥／小檔）、題 2（大清單）、題 3（錨點） |
| [docs-inventory-legacy.md](docs-inventory-legacy.md)＋[legacy-docs.json](legacy-docs.json) | 題 4 舊環境前提 |
| [docs-inventory-specs.md](docs-inventory-specs.md)＋[docs-stale.json](docs-stale.json)＋[docs-specs-plans.json](docs-specs-plans.json) | 題 5 兩週未動、題 6 spec／plan 封存狀態 |
| [docs-inventory-top.md](docs-inventory-top.md)＋[docs-headings.json](docs-headings.json) | 題 7 docs／根目錄文件結構與寫入者 |
| [docs-inventory-codemap.md](docs-inventory-codemap.md)＋[docs-codemap-gap.json](docs-codemap-gap.json) | 題 8 code-map 對照 |
| [docs-biglists.json](docs-biglists.json) | 題 2 的 26 個區塊 |
| raw/t6-*.txt、raw/t6-*.py | 工具原文輸出與我寫的分析腳本 |

## 實際跑的指令（Git Bash，repo 根）

tidy/README.md:35-43 的 `find` 會掃 node_modules、.godot，改用 git 追蹤清單（等價、輸出存 `raw/t6-inventory.txt`）：

```bash
git ls-files | sed 's|/[^/]*$||' | sort | uniq -c | sort -rn | head -12                      # 哪個資料夾擠
git ls-tree -r -l HEAD -- wf docs | awk '{print $4, $5}' | sort -rn | head -8                # 哪個檔肥（$4=bytes）
git ls-tree -r -l HEAD -- wf docs | awk '$4<1024{print $5}' | sed 's|/[^/]*$||' | sort | uniq -c | sort -rn   # 小檔
EX="--exclude-dir archive --exclude-dir arch-refactor-2026-12-08"
python -B wf/tools/find_big_lists.py --min 1024 $EX wf docs AGENTS.md CLAUDE.md PROJECT.md README.md   # raw/t6-biglists.txt
python -B wf/tools/find_big_lists.py --links-only $EX wf docs AGENTS.md CLAUDE.md PROJECT.md README.md # raw/t6-links.txt
python -B wf/tools/check_anchors.py .                                                        # raw/t6-anchors.txt
git grep -n -E 'npm|npx|node |Node|vite|vitest|playwright|/tmp/aos|aos-|wsl|WSL' -- wf docs '*.md' ':!wf/archive' ':!wf/notes/investigations/arch-refactor-2026-12-08'   # raw/t6-legacy-grep.txt（803 行）
git log --since=2026-11-24 --name-only --pretty=format: -- wf docs
git log --name-only --pretty=format:@@%ad --date=short -- wf docs   # 每檔最後日期（raw/t6-stale.py）
```

未跑 tidy/README.md:41 的入站連結量（`grep -rlE '<dir>/'`）；`find <dir> -size +8192c` 改用 files.json。

## 題 1　擠、肥、小檔（引用 folders.json／files-inventory.json）

全 repo 追蹤 869 檔，`wf/` 佔 396（folders.json 列 `wf` total）。`wf/` 位元組：org 9,528,868（208 檔）、aos 172,637（125）、workflows 88,001（25）、notes 72,556（10）、tools 52,590（12）、archive 50,208（9）。

- **擠（直屬檔數）**：`wf/tools` 12、`wf/org/review` 11、`wf/workflows` 10、根目錄 14（8 個 <1 KB）。直屬 ≥16 的：`wf/org/dev/assets/v3-sandbox-2026-11-25/diagnostics` 23、`…/v3-sandbox-2026-11-25` 16、`…/pd10-2026-11-25` 16、`follow-up` 15。
- **肥（wf／docs／根，md > 8192，非封存，共 16）**：docs/combat-prototype.md 22496、wf/notes/investigations/multi-agent-roles.md 16703、wf/org/design/assets/specs/cheating-arena-v2.md 15798、specs/v3-first-slice.md 14396、plans/cheating-arena.md 12838、PROJECT.md 12497、wf/org/README.md 11100，另 9 檔 8340–10970（清單見 files-inventory.json 的 >8192 md 與 raw/t6-inv.py 輸出）。`wf/workflows/common/user.md` HEAD 7159，工作區 10259（他人修改中）。
- **肥（非 md）**：wf/org/dev/assets 的 comparison-summary.json 922680、spells300-results.json 643082，另 diagnostics／follow-up 數十個 30–420 KB 的 results／patch json；qa/assets 的 PNG 至 408 KB；docs/design-sources/game-screen-v2-2026-11-17.pdf 415710。追蹤檔無 >1 MB。
- **小檔多（<1 KB 直屬）**：`wf/aos/defs/{review,qa-triage,kb,integration,design}` 各 8、`{qa,dev-items,dev}` 各 7（共 8 個定義資料夾，每夾 12 檔，共 96 檔，其中 <1 KB 共 61 檔；defs 總計 99 檔含 daemon）；`wf/org/dev/assets/pd10-redraw-v1-2026-11-25` 4、`pd10-2026-11-25` 3、`wf/aos/tools/arena_e2e` 3、`docs/design-sources` 3（folders.json `total_small` 287／869）。
- **SESSION-LOG.md** HEAD 2046 bytes（工作區 2253）；tidy/README.md:28 上限 4096。

## 題 2　大清單（raw/t6-biglists.txt、t6-links.txt）

- `--min 1024`：26 區塊 ≥ 1024 bytes（wf/notes 11、wf/org 9、wf/workflows 2、wf/aos 2、WORKFLOWS.md 1、SESSION-LOG.md 1）。docs/、根目錄 md 為 0。最大：wf/workflows/decisions.md:16-27 表 4522 bytes（12 列、4 連結）；multi-agent-roles.md 有 5 區塊（21-29、43-53、59-79、33-40、11-15）；aos-permissions.md 2；wf/org/README.md:56-64（2115）與 :40-48（1179）。
- 唯一 `linked=all`（連結表）：wf/WORKFLOWS.md:15-25（1360 bytes、11 列、9 連結）；該檔不在工具預設豁免內（需傳 `--exempt-file`，我沒傳），表前無 `<!-- wf-nav -->`。
- `--links-only`：0 區塊 > 10 連結。
- 彙整見 docs-biglists.json（含各檔最後 commit 日期）。

## 題 3　錨點（raw/t6-anchors.txt）

`check_anchors.py .` 輸出 0 行、exit 0（check_anchors.py:195-208 只驗「目標 .md 存在時的 `#片段`」，不報缺檔）。另以 raw/t6-links.py 自查缺檔連結（108 個 md、586 條連結，略過封存與本批產物），見 raw/t6-brokenfiles.txt：

- 缺檔 3 條，皆在 wf/org/dev/assets/v3-sandbox-2026-11-25/spec.md:3（`../README.md`、`../plans/v3-first-slice.md`、`../data/v3-first-slice-proposal.json`）。
- 活文件直連封存檔 2 條：wf/org/design/assets/README.md:28、wf/org/design/assets/specs/v3-first-slice.md:3 → `wf/archive/v3-first-slice-plan-2026-11-25.md`（STRUCTURE.md:66 規定只連 archive/README.md）。
- AGENTS.md 提到的 wf/workflows/planning.md 存在（364 bytes）。

其他觀察：repo 根有兩個未追蹤檔 `1MB`、`8192`（`git status` 顯示 `?? 1MB`、`?? 8192`），疑為某次誤把數字當重新導向檔名；來源不明，未動。
