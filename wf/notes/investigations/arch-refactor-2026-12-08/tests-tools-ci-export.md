# tools／CI／匯出

## 3. tools/ 每個檔
| 檔 | 用途 | 輸入 → 輸出 | 被誰呼叫／引用 |
|---|---|---|---|
| `godot-env.ps1`（166 行） | 定義 `Invoke-GodotHeadless`：以 `Godot_v4.7.2-stable_win64_console.exe` 跑 `--headless --path <專案> --log-file …`；單一鎖 `.tools/godot-headless.lock`、CPU 親和性限 4 顆、逾時（預設 120 秒）、行程樹 >2 GiB 終止；日誌含 `SCRIPT ERROR` 或行首 `ERROR:` 判失敗；環境（APPDATA、TEMP 等）導向 `.tools/` | 參數 `-GodotArguments`、`-ProjectPath`（限 repo 內）、`-TimeoutSeconds` → 物件 `{ExitCode, LogDirectory}`（`.tools/godot-runs/<guid>/{stdout,stderr,godot}.log`） | 點載入（`. ./tools/godot-env.ps1`）：`wf/workflows/dev-env.md`、`tools/GODOT-TOOLS.md`、`code-map.md`；CI 不用它（pages.yml 內自寫 `run_godot`） |
| `godot-mcp.ps1`（232 行） | `start｜stop｜status`：以 `--headless --editor --path <repo> --max-fps 20 -- --mcp-server --mcp-port=19080 --mcp-transport=http` 啟動 Godot MCP editor；45 秒內 initialize 握手；首次 start 會在 `.tools`、`node_modules`、`dist`、`playwright-report`、`test-results` 建 `.gdignore` | Action → 行程與 `.tools/mcp/{process.json,*.log}`；status 印記憶體／CPU | `tools/GODOT-TOOLS.md`；`.codex/config.toml` 指向 `http://127.0.0.1:19080/mcp`（`disabled_tools=["run_project"]`） |
| `check-tracked-size.ps1`（86 行） | 掃 `git ls-files --stage -z`：工作樹檔與 index blob 任一 >1,000,000 bytes 即 exit 1 | 無參數 → stderr 列超大檔、stdout 訊息 | **git grep 全 repo（排除 wf/notes）未發現任何引用**（pages.yml、dev-env、testing、GODOT-TOOLS 皆無） |
| `subset-ui-font.py`（44 行） | 以 fonttools 對 Noto Sans TC 做子集：取字範圍＝ASCII 32-126 ＋ `src/Core`、`src/Classic`、`src/Godot` 所有 .gd 字元 ＋ `arena-balance.json` 字元；固定 wght 400；改名 Arena Sans TC | `python tools/subset-ui-font.py SOURCE.ttf` → `assets/fonts/arena-sans-tc.ttf`；>1,000,000 bytes 則失敗；stdout 印 sha256／bytes／glyph 數 | `assets/fonts/README.md:7`、`code-map.md`；測試端對應 `tests/GodotUI/font.gd` |
| `parity-oracle.mjs`（88 行） | 離線以舊 TS 引擎產生參考快照（見 tests-tools.md §2） | 讀 `src/arena/sim/engine.ts`、`src/game/engine.ts`、`src/arena/shared/card-catalog.ts`、`arena-balance.json` → `tests/parity/fixtures.json` | `code-map.md:25`；git grep 無其他程式引用 |
| `GODOT-TOOLS.md`（31 行） | 文件：skills／MCP 用法、Headless 驗證說明 | — | `AGENTS`／wf 導航 |

## 4. .github/workflows/pages.yml（111 行，唯一 workflow）
- 觸發：`push` 到 `main`、`workflow_dispatch`；`permissions: contents: read`；`concurrency: group github-pages, cancel-in-progress: false`。
- job `build`（ubuntu-latest，timeout 15 分，`GODOT_VERSION=4.7.2`）：
  1. `Checkout`（actions/checkout 以 SHA 固定，:22）。
  2. `Install Godot and matching export templates`（:24-46）：從 godot-builds 下載 Linux 引擎與 templates.tpz，只解 `version.txt` 與 `web_*.zip`，確認版本 `4.7.2.stable`，裝到 `~/.local/share/godot/export_templates/4.7.2.stable`，確認 `web_nothreads_release.zip` 非空，加入 PATH。
  3. `Run Godot headless validation`（:47-74，timeout 5 分）：函式 `run_godot name args…` 以 `timeout 90s godot --headless --path $GITHUB_WORKSPACE`，非零或 log 含 `SCRIPT ERROR|(^|\s)ERROR:` 即失敗。依序：`import --import`、core、opponents、opponent-strategy、ui、pregame、input、field、hand、layout、font（腳本路徑見 tests-inventory.json meta）。**不含** `packed.gd`、`opponent_evaluation.gd`。
  4. `Export and verify Web files`（:75-89，timeout 3 分）：`godot --headless --path … --export-release Web $RUNNER_TEMP/godot-pages/index.html`（120s），log 含錯誤即失敗；要求 `index.html index.js index.wasm index.pck` 皆非空。
  5. `Upload site`（upload-pages-artifact，路徑 `$RUNNER_TEMP/godot-pages`，:90）。
- job `deploy`（:95-，`needs: build`，僅 `github.ref == main`，permissions pages／id-token write，environment github-pages）：`Configure Pages`、`Deploy`（deploy-pages）。
- 無 Node／npm 步驟；無 Vitest／Playwright。

## 5. export_presets.cfg（33 行）
- 兩個 preset：`preset.0` Windows Desktop、`preset.1` Web。兩者 `export_filter="scenes"`、`export_files=("res://scenes/main.tscn")`（只匯出主場景＋其資源相依，含被 `preload` 的腳本與字型）。
- `include_filter`（兩 preset 相同，以逗號分隔）：`src/Core/*.gd`、`src/Core/*.gd.uid`、`src/Classic/*.gd(.uid)`、`src/Godot/*.gd(.uid)`、`addons/godot_mcp/runtime/mcp_runtime_probe.gd(.uid)`、**`src/arena/data/arena-balance.json`**、`assets/fonts/*.ttf`、`assets/fonts/OFL.txt`。**包含執行期 JSON**；`arena-balance-meta.json` 不在其中（metadata.gd:12 另有「runtime 不得含 authoring 標記」檢查）。
- 注意：`src/Godot/*.gd` 字面只寫一層；`Field/`、`Layout/` 等子目錄的腳本是否靠 `*` 跨 `/` 或靠 scenes 模式的相依自動打包，**缺證據**（需匯出 PCK 檢視；packed.gd 實測過 PCK 內可載入全部流程，但那是結果非機制）。
- `exclude_filter`：Windows `wf/*,tests/*,.tools/*,node_modules/*,dist/*`；Web 另加 `exports/*`。
- 匯出路徑：Windows `.tools/export/ArenaCheater.exe`（`embed_pck=true`、x86_64）；Web `exports/web/index.html`（CI 以命令列覆寫為 `$RUNNER_TEMP/godot-pages/index.html`；`exports/` 在 `.gitignore:38`）。Web 選項：`variant/thread_support=false`、`extensions_support=false`、`html/canvas_resize_policy=2`、`focus_canvas_on_start=true`、`progressive_web_app/enabled=false`、`html/export_icon=true`。
- 無 `.tres` preset、無 icon、無簽章設定。
