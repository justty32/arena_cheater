# S1 細化說明：搬移、Godot 匯入、舊工具鏈

[入口](README.md)｜[任務書](task-s1.md)｜[文件連動](s1-notes-docs.md)｜[風險、驗證與規格建議](s1-notes-risks.md)

**依 2026-12-08 使用者定案撰寫。** 依據 HEAD `cd0dbe2`，只讀檔與 grep，未執行 Godot 或 Node。

## 結論

- **做得到。** 搬移只靠 `git mv`。改路徑共 39 列，見 [s1-edits.json](s1-edits.json)：程式與設定 24 列，文件 15 列。
- **能事前確定的**：Godot 端的影響範圍。
- **只能靠主控收件後的實跑確認的**：
  - 匯出漏收 JSON：只有 PCK 驗證抓得到。
  - 舊 TS 工具鏈：本機沒有 Node，只能靜態判斷。
- **判斷有據、但尚無實證的**：`.gdignore` 底下的 `DirAccess` 能不能列目錄。

## 對帳

`git ls-files` 共 980 檔，分成四類：

| 類別 | 檔數 | bytes |
|---|---|---|
| 舊網頁，搬到 `legacy/web/` | 129 | 630,860 |
| 現役資料，搬到 `data/` | 2 | 102,268 |
| 現役 Godot、共用與 wf，留下 | 849 | — |

逐組列在 [s1-moves.json](s1-moves.json)：M 列 16 筆是要搬或新增的，K 列 7 組是留下的。

舊網頁的 129 檔、630,860 B 與 [legacy-ts.md](../../../../../notes/investigations/arch-refactor-2026-12-08/summary/legacy-ts.md) 完全相符，用 `git ls-tree -r -l HEAD` 重算。兩邊口徑相同：src/arena 不含 data。

`src/` 下非 Godot 的檔已逐一歸類，全部在上述清單內：

- 61 個 `.ts`，其中沒有 `.d.ts` 宣告檔；
- 11 個 `.css`；
- 4 個 `.md`；
- 2 個 `.json`，就是要搬到 `data/` 的那兩個。

repo 根沒有 `public/`、icon、獨立的 vitest 設定，vitest 設定寫在 `vite.config.ts` 裡。

`src/arena/README.md`、`src/ui/README.md` 等 7 份 md 隨套件搬走，視為舊網頁的凍結文件，只修對外連結（D01–D05）。

## Godot 匯入

### `.gdignore`

照規格放在 `legacy/`，內容與 `wf/.gdignore` 相同：1 byte，只有一個 LF。

**實證**：`metadata.gd:172` 用 `FileAccess.file_exists("res://wf/org/design/assets/specs/…")` 驗證 meta 的 60 列。`wf/` 有 `.gdignore`，S0 的 core 基準仍是 0 失敗。這證明 headless 非匯出執行時，`res://` 對應實體目錄，`.gdignore` 只影響編輯器的匯入掃描。

**推斷**：`FileAccess` 讀 `res://legacy/…` 的 TS 檔可行。`metadata.gd:181,184` 的 `DirAccess.get_files_at`／`get_directories_at` 同屬檔案系統層，應該也可行，但 repo 裡沒有在 gdignore 目錄下列目錄的實證。

這個推斷會自我驗證：如果列目錄失敗，E11 的「`balance.ts` 在掃描清單裡」那一條檢查會失敗，core runner 會報出來。

### data/ 下的 JSON

Godot 4 把 `.json` 當 JSON 資源直接讀，不產生 `.import`，也不產生 `.uid`。證據：`src/arena/data/` 現在就是這樣，沒有任何追蹤中的 `.import` 或 `.uid`。

搬到 `data/` 後行為相同：

- 不用放 `.gdignore`。
- 匯出時靠 include_filter 明列，見 E03–E04。
- meta 不在 include_filter 裡，維持不匯出。

### `.import` 與快取

- 追蹤中的 `.import` 只有 5 個，全在 `addons/` 與 `assets/fonts/`，舊網頁裡 0 個。
- 舊網頁只有 ts、css、md、html、json，沒有圖片，不必搬或刪任何 `.import`。
- `.godot/imported` 裡有 `arena-bow.png` 等檔，來源是根目錄未追蹤的 `test-results/` 等目錄，在它們加 `.gdignore` 之前匯入的。這些快取與 S1 無關，不處理。主控的第一次 `--import` 會重掃。

## 舊工具鏈（本機沒有 Node，只能靜態判斷）

### 靜態看沒問題

整包搬走後，相對位置不變：

- **package.json scripts**：`vite`、`tsc`、`vitest`、`playwright` 都在 cwd，也就是 `legacy/web`，執行。
- **index.html:12**：`/src/main.ts` 相對於 Vite root。
- **tsconfig.json:15**：`include` 的四項都是相對路徑。JSON import 到 include 以外的檔，tsc 仍會跟著 import 收進來。
- **vite.config.ts:5**：`tests/**/*.test.ts`。
- **arena-balance-metadata.test.ts:7**：`import.meta.glob('/src/**')` 以 Vite root 為根。
- **playwright.config.ts:8,21**：`testDir: './tests/e2e'`、`webServer` 的 `npm run dev`，都相對於設定檔所在目錄。
- **tests/simulation 的 `../../src/…` import 共 115 處**：兩邊一起搬，不變。
- **node_modules 解析**：Node 會往上層找，根目錄現有、未追蹤的 `node_modules/` 照樣找得到。

### 跨出 legacy/web 的（已列入 edits）

- 4 個 JSON import 改指根目錄 `data/`：E19–E22。
- 舊 meta 驗證器的前綴：E23。
- **parity-oracle.mjs**：
  - `:10` 在 `legacy/web/src` 存在時就選它，所以搬完後 `:19-21` 會讀 `legacy/web/src/arena/sim/engine.ts` 等檔，不必改。
  - 但 `:82` 用 `<source>/arena/data/` 算 sha256，搬完會找不到檔，所以改讀 `data/`：E18。
  - sha 只寫進 fixtures，Godot 不讀。
- **Vite dev server 會擋根目錄的 `data/`**：Vite 的 `server.fs.allow` 預設是 workspace 根；找不到 workspace 標記時，退回最近的 package.json 所在目錄，也就是 `legacy/web`。根目錄的 `data/` 因此在允許範圍外，dev server 與靠它的 e2e 會被擋。補一行 `allow: ['../..']`：E24。

### 無法驗證

- **E24 是否必要、是否足夠。** 依據是對 Vite 8 預設的記憶推斷。vitest 與 `vite build` 是否也受 fs.allow 影響，同樣無法確認。
- **TS 7 對 JSON import attributes 與跨 include 的處理。**
- **Node 的 type erasure 載入路徑。** oracle 的 `registerHooks` 只對沒有副檔名的相對路徑補 `.ts`；JSON 路徑有副檔名，不受影響。
- **舊 Node 環境本來就缺 native 依賴**（testing.md），搬前搬後都跑不起來。
