# 舊版與殘留（題 5）

資料表：[legacy.json](legacy.json)（27 列，欄 files／bytes 由 [files.json](files.json) 彙總）。只列事實；`godot_evidence` 欄為 Godot 執行期或 Godot 測試的讀取證據，`legacy_or_ci_evidence` 為舊工具鏈、CI 與其他引用。腳本 `raw/t5-legacy.py`。

## 範圍合計

- `src/arena` 49 檔 354,578 bytes（含 data 2、items 4、scene 7、shared 9、sim 5、ui 17、頂層 5）。`src/game` 6 檔 14,994。`src/ui` 21 檔 59,397。`src/main.ts`、`src/classic.ts` 共 3,169。
- `tests/e2e` 13 檔 79,277；`tests/simulation` 34 檔 170,221；`tests/parity/fixtures.json` 1 檔 905,485。
- 根目錄 TS 工具鏈檔：index.html 507、package.json 464、package-lock.json 49,128、vite.config.ts 140、tsconfig.json 433、playwright.config.ts 820。`tools/parity-oracle.mjs` 4,587。
- `wf/` 下另有 25 個 .ts（108,310 bytes），為 `wf/org/dev/assets` 的審計、沙盒腳本與 `native-sources` 內 src/arena 副本。

## 仍被 Godot 讀取

1. 執行期：`src/arena/data/arena-balance.json`（`src/Core/arena_shared.gd:4`、`src/Godot/arena_view.gd:11,55`）。匯出：`export_presets.cfg:8,23` 的 include_filter 只納入此 JSON，TS、meta JSON、tests 均未納入 PCK（exclude_filter :9,24 含 `wf/*`、`tests/*`）。
2. 測試：`arena-balance.json` 另被 `tests/GodotCore/data.gd:4`、`metadata.gd:4`、`tests/GodotUI/font.gd:4`、`tools/subset-ui-font.py:21` 讀取。`arena-balance-meta.json` 被 `metadata.gd:5` 讀取。
3. `tests/parity/fixtures.json`：`tests/GodotCore/parity.gd:3,17`，由 `run.gd:5` 載入。
4. TS 檔被 Godot 測試讀取：`tests/GodotCore/metadata.gd:36-45` 遞迴掃描 `res://src` 下所有 .gd／.ts／.css／.html（副檔名集合在 `_runtime_sources`，約 :182），逐檔檢查非空且不含 authoring marker，並斷言 `src/arena/shared/balance.ts` 在清單內（:38）。`:6,50-56` 以 regex 解析 `balance-schema.ts`，與 `Catalog.SCHEMA` 比對。`:167-172` 驗證 meta 的 source_path 檔存在：meta 引用 11 個 src/arena TS 檔（card-catalog、rules、sim/engine、engine-combat、engine-damage、engine-arrows、items/engine-items、engine-cards、engine-traps、equipment 等，例 meta 第 48、520 行）與 `wf/org/design/assets/specs/v3-first-slice.md`。因此 `src/arena` 下的 TS 不能只當無引用檔；缺少 balance.ts、balance-schema.ts 或 meta 列出的 11 檔會使該測試失敗（由程式推得，本次未執行 Godot）。
5. `src/game`、`src/ui`、`src/main.ts`、`src/classic.ts` 與 `src/arena/scene|ui`：只被上述掃描讀取內容（不被解析）。
6. 文件引用（非執行）：`src/Core/README.md:11,34`、`src/Classic/README.md:23,33-37` 文字提及 model.ts、engine.ts 等舊檔；`tests/GodotCore/coverage.json` 的 old_path 列出 tests/simulation 檔名，`git grep` 顯示無 .gd 讀取 coverage.json。

## 只被舊 TS 工具鏈、CI 或 AI 工具使用

- `package.json` scripts（:8-12）：dev＝`vite --host 0.0.0.0`、build＝`tsc --noEmit && vite build`、preview＝`vite preview --host 0.0.0.0`、test＝`vitest run`、test:e2e＝`playwright test`。devDependencies：@playwright/test 1.64.1、typescript 7.0.2、vite 8.3.5、vitest 5.0.5；engines node>=22.12.0。`package-lock.json` lockfileVersion 3，84 個套件條目。
- `.github/workflows/pages.yml` 不跑 npm：grep `npm|node|vite|tsc|vitest|playwright|setup-node` 無命中。它執行 10 個 Godot runner（:65-74）並匯出 Web（:82）。:87 的 index.html 是 Godot 匯出產物，與根目錄 index.html 無關。
- `vite.config.ts`、`tsconfig.json`、`playwright.config.ts`、`index.html`、`tests/e2e`、`tests/simulation`：Godot 端與 CI 皆無引用，僅 Vite／Vitest／Playwright 使用。`playwright.config.ts` webServer 用 `npm run dev`。
- AI 工具（wf/aos/tools）：`arena_verify/tool.py:68,78,103` 以 package.json、package-lock.json、tsconfig.json、vite.config.ts、src/main.ts 為錨點並呼叫 `npm test`／`npm run build`；`arena_e2e/runner.py:116-122,176-192` 檢查 node／npm／node_modules/@playwright/test 並跑 `npm run test:e2e`；`review_move_check/_tooldef.json:22` 預設 scope 為 src/arena。
- `tools/godot-mcp.ps1:120` 僅在目錄名單列出 node_modules、playwright-report 等，不讀 TS。

## tools/parity-oracle.mjs

讀：`src/arena/sim/engine.ts`、`src/game/engine.ts`、`src/arena/shared/card-catalog.ts`（:19-21），以 import 圖推得傳遞載入 24 個 .ts（arena 18、game 6），其餘 `src/arena/scene|ui`、`src/ui`、`src/main.ts`、`src/classic.ts` 不載入。另讀 `src/arena/data/arena-balance.json` 計 sha256（:82）。寫：`tests/parity/fixtures.json`（:85）。`:10` 優先使用 `legacy/web/src`，HEAD 無此目錄。其註解稱使用 Node 內建 TS erasure、不用 npm（:1）。

## 完全無引用與缺證據項目

- 根目錄 TS 設定檔與 `index.html`：Godot 端與 CI 無引用，僅 wf/aos 工具提及（見上）。
- `wf/` 下 25 個 .ts：自 src/、tests/、tools/、scenes/、project.godot、export_presets.cfg、.github 範圍皆無引用；wf 內部相互引用未逐檔查（缺證據）。
- 未驗證：`tests/simulation/arena-balance-metadata.test.ts` 是否 import meta JSON（未開檔）；Godot 實際跑測試的結果（本任務禁止執行 Godot）。
