# S1 文件連動

[S1 說明](s1-notes.md)｜[任務書](task-s1.md)

**依 2026-12-08 使用者定案撰寫。** 掃描方式：先用 `git grep` 找舊路徑字串，再用腳本把 md 相對連結逐一解析成實際路徑；不含 `wf/archive`、`wf/notes`。搬移前這 12 份 md 的相對連結全部有效，可以當基準。

## S1 就要改（已列入 s1-edits.json 的 D 列）

判準：連結指向搬走的檔就會斷，或者是開工前必讀的導航。另一種情況是改法純屬機械替換，留到之後只會讓 S2–S4 的執行者讀到錯的路徑。

- **隨套件搬走的 4 份 README，對外連結要多退兩層**（D01–D05）：
  - `legacy/web/src/arena/README.md`：:3、:5，以及 :11–12 指向 data 的兩個連結；
  - `legacy/web/src/ui/README.md:16`；
  - `legacy/web/tests/e2e/README.md`、`legacy/web/tests/simulation/README.md`：各 :3、:5。
- **現役 README**：
  - `src/Core/README.md:11,34`（D06–D07）；
  - `src/Classic/README.md` 指向 `../game/*.ts` 的 6 處（D08）。S3-08 會依此改寫 classic README，屆時要讀到 legacy 的實際位置。
- **測試導航**：
  - `tests/README.md:7`（D09）；
  - `tests/GodotCore/coverage.md:3`（D10），內容是行內路徑字串；
  - `coverage.json` 的 181 個 `old_path`（E16）。
- **wf 活文件**：`wf/workflows/common/code-map.md:23,25`（D11–D12），只換連結；`wf/workflows/testing.md:20`（D13）。
- **產品文件**：`PROJECT.md:29`（D14）、`docs/combat-prototype.md:73`（D15），各有 2 個指向 data 的連結。

## 留給 S5 文件同步

判準：屬於散文描述，或者要等 S2–S4 定形、或等 aos 封存的決定，才知道該怎麼寫。

- **`docs/classic-prototype.md:43,45`**：內文寫 `src/game/`、`src/classic.ts`、`src/ui/`。S4 之後 `src/ui` 會變成 Godot 介面，這兩段要重寫成「舊網頁在 `legacy/web/`」，不能只換字串。
- **`wf/INDEX.md:3,33`**：「目前有可試玩的網頁戰鬥原型」，以及「遊戲原始碼在 src/、瀏覽器測試在 tests/」。
- **`wf/workflows/dev-env.md`**：說明「舊 TypeScript／Vite 與 npm 設定保留」時，補上 `legacy/web/` 這個位置。
- **code-map 整表重寫**：規格本來就排在 S5。
- **以 aos 為前提的 org 文件**：
  - `wf/org/design/README.md` 的數值資料寫權，裡面寫 `src/arena/data/…`；
  - `wf/org/dev/README.md`、`wf/org/qa/README.md`、`wf/org/README.md` 的 npm、flock 規則。
  
  這幾份跟著「aos 與部門文件封存」那一題處理。
- **`wf/aos/tools/arena_verify`、`arena_e2e`、`review_move_check`**：在 repo 根跑 npm，搬完就失效。但它們只能在原 Linux 的 aos 環境跑，前提已不存在，照規格一併封存。
- **仍在維護鏈上的 spec 與 plan**：`v3-first-slice.md`、`bear-trap.md`、`plans/cheating-arena.md`，內文提到 `src/arena/…`。只是路徑字串，S5 一次掃過即可。
- **`export_presets.cfg` 的 exclude_filter**：裡面的 `node_modules/*,dist/*` 已沒有對象。這是無害的殘留，S5 再清。
- **`tools/godot-mcp.ps1:120`**：在根目錄的 `node_modules` 等目錄建 `.gdignore`。搬完後新的 npm 產物會落在 `legacy/web/` 下，已被 `legacy/.gdignore` 涵蓋，這行不必改，S5 可以考慮刪掉多餘的目錄名。

## 紀錄性質，不改

照 moving-things「區分同一個東西的路徑與當時的紀錄」：

- `wf/org/*/assets/` 下的稽核、報告、patch、驗證 log，例如 `numbers-2026-11-24`、`pd10-*`、`v3-sandbox-*`、qa 的 playwright 結果；
- `wf/org/review/*.md`；
- `wf/org/kb/assets/big-lists-baseline.csv`；
- `wf/workflows/testing-*.json`；
- `wf/notes/`、`wf/archive/`；
- 架構 v2 的規格與既有細化檔：它們描述的是搬移本身。

紀錄性的 wf-table json，例如 numbers-audit-data.json、pd10 的 manifest.json，如果有以 `_path` 結尾的欄指向舊路徑，搬完後 `tabledb.py check` 會對它們報斷鏈。這是預期內的；要清就在 S5 由 kb 或 tidy 決定改指 archive 索引，不在 S1 動。
