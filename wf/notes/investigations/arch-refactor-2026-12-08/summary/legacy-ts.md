# 6. 舊 TS／網頁原型

[README](README.md)｜bytes 以 `git ls-tree -r -l HEAD` 重算；逐檔用途見 `../legacy.json`。

## 仍被現役讀取的

已抽到 [legacy-touchpoints.json](legacy-touchpoints.json)（12 列）。欄位：`target`、`reader`、`kind`（runtime／export／test／tool／doc）、`evidence`、`if_moved`。

- **執行期**：只讀 `src/arena/data/arena-balance.json`（15,463 B）。
- **匯出**：只收這個檔。
- **測試**：另讀 `arena-balance-meta.json`（86,805 B）、`balance-schema.ts`、`balance.ts`、meta 指向的 10 個 TS，以及 1 份 wf spec。
- **parity oracle**：讀 3 個入口 TS，遞移共 24 個。只有重產 fixtures 時才會用到，需要 Node。

## 其餘的量

只剩對照價值的共 129 檔、630,860 B：

- src/arena（不含 data）47 檔、252,310 B
- src/game 6 檔
- src/ui 21 檔
- src/main.ts、src/classic.ts
- tests/simulation 34 檔、170,221 B
- tests/e2e 13 檔、79,277 B
- 根目錄 TS 工具鏈 6 檔、51,492 B（含 package-lock 49,128 B）

這 129 檔中，12 個 TS 被 metadata.gd 讀取或斷言。其餘 117 檔在 Godot 端只被 metadata.gd:36-44 的「非空、無 marker」掃描碰到，移走不會讓測試失敗。

舊工具鏈的使用者只有 package.json scripts 與 wf/aos 的 `arena_verify`、`arena_e2e`、`review_move_check`。CI 不跑 npm。

## 把現役資料搬離 `src/arena/` 的牽動

只搬 balance 與 meta 兩個 JSON：

- **執行期 2 處**：`arena_shared.gd:4`、`arena_view.gd:11`。
- **匯出 2 處**：`export_presets.cfg:8,23`。漏改時核心 `_init` 會 `push_error`。能抓到的 packed.gd 不在 CI，CI 只檢查 4 個產物非空。
- **測試 4 處**：`data.gd:4`、`metadata.gd:4-5`、`font.gd:4`。
- **工具 1 處**：`subset-ui-font.py:21`。
- **文件**：`code-map.md:23`、`src/Core/README.md:11`、`src/arena/README.md`、`tests/simulation/README.md`。org 資產裡的 patch 與報告屬紀錄，不改。

連 TS 一起移出 `src/`（例如 oracle 預留的 `legacy/web/src`，`parity-oracle.mjs:10`），還要另改：

- `metadata.gd:6,38,170`
- meta 中指向 TS 的 141 列
- `src/Classic/README.md` 對 `../game/*.ts` 的連結

`tests/simulation` 與 `tests/e2e` 移動不牽動 Godot。
