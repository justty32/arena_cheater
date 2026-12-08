# 8. 文件與 wf tidy 病灶

[README](README.md)｜以 `git ls-tree -r -l HEAD` 量 HEAD blob 的 LF bytes。

## 超過 8192 B 的活 md

口徑：不含 `wf/archive/`，不含第三方的 addons 與 `.agents`，以 HEAD 計。共 **16 檔**：wf 14、`docs/combat-prototype.md`、`PROJECT.md`。另有工作區的 user.md 已達 10,259 B（HEAD 為 7,159 B），照現況提交就會超標。清單在 [docs-big-md.json](docs-big-md.json)（17 列）。蒐集線另有 24、14 兩個數字，差異說明見 [corrections](corrections.md)。

## 封存缺口

已實作或已完成、但還沒封存：

- `specs/bear-trap.md`
- `specs/v3-first-slice.md`：封存會讓 metadata.gd 失敗。
- `v3-sandbox-2026-11-25/spec.md`：:3 有 3 條壞連結。
- `audits/pd10-2026-11-25/README.md`

已封存但不合規：

- `bear-trap-plan` 首行缺封存說明。
- `v3-first-slice-plan` 首行缺封存說明，archive/README 也沒有這一列，且被 `design/assets/README.md:28` 與 `specs/v3-first-slice.md:3` 直連。

## 以舊環境為前提（`../legacy-docs.json`）

- **整份過時（24 md）**：org/README、letters、六個部門 README、aos/README、九個 defs README、arena_verify 與 arena_e2e 的 README、四份 improvements。
- **部分過時（5 md）**：INDEX.md:3,33；PROJECT.md:125-127；combat-prototype.md:105,111；WORKFLOWS.md:49；review_move_check。
- **記錄性質（38 md）**：保留不改。

## code-map 缺口

**未列的現役 .gd 共 20 支**：

- Core 6：catalog、items、damage、throws、combat、shared
- Godot 根 4：arena_text、card_art、compact_panels、card_button
- Field 5、Classic 3
- Layout 2：geometry、gesture

**其他缺口**：

- 測試 35 檔未列；CI 的 10 支 runner 只連了 4 支。
- 工具與文件未列：`godot-mcp.ps1`、`check-tracked-size.ps1`、`GODOT-TOOLS.md`、`src/Classic/README.md`。
- `common/README.md:17` 說有「測試在哪」欄，實際沒有。

## 連結與條列

- 錨點檢查 0 錯。缺檔連結 3 條，全在 v3-sandbox `spec.md:3`。直連封存檔 2 條，見上。
- `find_big_lists` 找到 26 個超過 1 KB 的區塊，最大是 `decisions.md:16-27`（4,522 B）。WORKFLOWS 屬頂層路由器，整檔免標。

## 導航與現役流程不符

- CI 跑 10 支 runner，`dev-env.md:11-14` 與 `tests/README.md:5-6` 只列 2 支。
- `tests/GodotUI/README.md:20` 寫「44 支腳本」，現在是 47 支。
- 沒有文件提到 `check-tracked-size.ps1`。
- data-files.md:22,42 與 tidy/gotchas.md:11,25,34 提到的 lint，沒有對應的腳本。
- `common/README.md:20` 的封存路徑與 STRUCTURE 不一致；INDEX.md:30 仍列 aos。
