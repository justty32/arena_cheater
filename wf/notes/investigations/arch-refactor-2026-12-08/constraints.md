# 規矩裡的硬性約束清單（題 7）

資料：[constraints.json](constraints.json)（wf-table/1，61 列）。欄位 id、category、rule、quote、source、scope、hard、verified_by、conflicts。只列事實，不含建議。量測以 `git show HEAD:<檔>`／`git ls-tree -r -l HEAD`／`git grep`，2026-12-08。

`hard` 欄：原文用「一律／不得／必須／只准」寫 hard，用「建議／盡量／訊號」寫 soft，**無修飾詞的陳述句寫 unmarked**（共 29 列，conventions.md 的編碼慣例多屬此類）。

## 分類統計（列數）

process 12、docs-governance 11、testing 8、size-threshold 7、code-style 6、file-layout 4、architecture 4、build-export 4、environment 4、git-identity 1。

## 最容易被重構踩到的條文（事實）

- **編碼慣例**（C01–C05，conventions.md:16）：camelCase 鍵與字串 ID、float、LCG `& 0xffffffff`、避免 `:=` 推斷 Variant、避免循環 preload。無專門檢查工具，靠 parity 重播與匯入解析（間接）。`0xffffffff` 散在 src/Classic/battle_engine.gd、src/Core/arena_engine.gd、arena_opponents.gd、arena_shared.gd 共 6 處；src+tests 有 264 行 `:=`（各行 RHS 型別未逐行判斷）。
- **路徑／UID 保留**（C02、C06）：寫死的 res:// 位置有 project.godot:14（main_scene）、:20（autoload MCPRuntimeProbe）、pages.yml:65-74（10 個測試腳本）、`res://src/arena/data/arena-balance.json`（arena_shared.gd:4、arena_view.gd:11、tests/GodotCore/data.gd:4）、字型（widgets.gd:38）。123 個 .gd.uid 已追蹤。
- **匯出涵蓋執行期 JSON**（C12、C13）：export_presets.cfg:8,23 以文字列舉 `src/Core/*.gd`、`src/Classic/*.gd`、`src/Godot/*.gd`、`src/arena/data/arena-balance.json`、`assets/fonts/*.ttf`；src/Godot 有 5 個子資料夾共 23 個 .gd。`*` 是否跨 `/`、是否靠依賴帶入，缺證據（部署已成功）。pages.yml:87-89 只驗 4 個產物非空。
- **CI 測試清單寫死在 pages.yml**（C15）：import＋10 個 runner；dev-env.md、testing.md、tests/README.md 只列 2 個。
- **驗證只能主 agent 串行、headless**（C16–C18）：工作鎖 `.tools/godot-headless.lock`（godot-env.ps1:35）、預設逾時 120 秒、4 核（:85-96）。refactor/README.md:19「搬完就跑驗證」與此並存。
- **parity 重播**（C20）：tests/GodotCore/parity.gd:3 讀 tests/parity/fixtures.json；產生器 tools/parity-oracle.mjs 為 Node，testing.md:20 稱本輪不補裝 Node 依賴。
- **行為不變**（C24、C59）：AGENTS.md:17；V3 時限 300 秒、裁決規則、背擊 1.2 倍等為已定案（暫定）決定（decisions.md:18,20）。
- **門檻**（C27–C33）：流程文檔 8192 bytes、文檔 300 行、程式碼 300 行、條列 1024 bytes、追蹤檔 1,000,000 bytes。STRUCTURE.md:33 稱前幾項為「訊號、非硬性上限」。現況：src 4 個 .gd >300 行（arena_items.gd 430、battle_engine.gd 371、arena_view.gd 328、settings_panel.gd 308）；tests 5 個 >300（equipment.gd 656、classic.gd 349、pregame_cases.gd 338、integration_controls.gd 320、layout_cases.gd 304）；addons/godot_mcp 14 個 >300；wf 非 archive 的 .md >8192 bytes 共 14 檔；無追蹤檔 >1,000,000 bytes。唯一自動檢查 >1 MB 的是 tools/check-tracked-size.ps1，全 repo 0 處引用；沒有檢查 300 行或 8192 bytes 檔案大小的腳本（wf/tools 只有 find_big_lists.py〔1024 bytes 條列〕與 check_anchors.py 等）。
- **STRUCTURE 拆法無程式碼專章**（C29、C34）：只有 300 行門檻與通用「按職責拆、原路徑留入口」。
- **搬檔流程**（C55）：複製不搬、驗完才清；六類斷裂；清舊前須 commit＋push。
- **文件治理**（C36–C44）：封存只連索引、檔名不改、使用者原文逐字、內容精簡分開 commit、產品文件由 design 寫。
- **git／環境**（C33、C45–C50）：commit 須 justty32（本 repo 目前 git config 為 guanyu.lu）、不刪他人檔、無新增 push 授權、不用 Mono/.NET/C#、離線。

## 互相矛盾或與現況不一致

1. STRUCTURE.md:33（門檻非硬性）對 tidy/README.md:25（`-size +8192c` 須 0）與 AGENTS.md:19（鐵律 >1 KB 走資料檔）。
2. refactor/moving-things.md:13-14（清舊前須已 push）對 AGENTS.md:18、user.md:42（本輪無 push 授權）。
3. user.md:38 commit 身分 justty32；`git config` 在本 repo 為 guanyu.lu <guanyu.lu@teco.com.tw>。
4. analysis.md:12 產物路徑 `analysis/<project>/` 對 user.md:24「筆記一律放 wf/」。
5. common/README.md:19 封存在 `common/archive/`，STRUCTURE.md:64 為 `wf/archive/`。
6. 活文件直連封存檔：wf/org/design/assets/README.md:28、wf/org/design/assets/specs/v3-first-slice.md:3（STRUCTURE.md:66 限連索引）。
7. wf/INDEX.md:13 連 `../AGENTS.md`（STRUCTURE.md:16「下層檔不向上連」）。
8. pages.yml 的錯誤 regex `(^|[[:space:]])ERROR:` 與 godot-env.ps1:145 的 `^ERROR:`、testing.md:24「行首」不同。
9. user.md:72 全程離線 vs pages.yml:33-34 CI 以 curl 下載 Godot（CI 在雲端 runner，非本機）。
10. user.md:32 本輪派線（opus／sonnet／fable／codex）與 org/README.md 的 design／dev／qa／integration（aos agent-fsm）分工並存，無條文說明優先關係；user.md:32 只明示本輪最新要求優先。
11. user.md:90 舊輪「簡單工作與雜活除外」與本輪「一律適用」相反（user.md:34 規定本輪為準）。

## 過時（指向已不存在的環境或檔案）

- org/README.md:64,77,79,83-85 與 decisions.md:23：`/tmp/aos/arena_cheater/...`、`flock`、systemd scope、`arena_verify`／`arena_e2e`、`mine_arena`，皆為 Linux／WSL＋aos 環境；現役為 Windows PowerShell（dev-env.md:7,11）。wf/aos/tools/ 內仍有 arena_verify、arena_e2e、review_move_check（內容未讀）。
- decisions.md:24、org/README.md:21：「熱點檔 app.ts、arena.spec.ts 先拆」；檔案仍在（src/arena/app.ts、src/arena/ui/app.ts、tests/e2e/arena.spec.ts），屬舊 TS 線。
- PROJECT.md:127「技術與參考範圍」仍寫 TypeScript＋Vite、Canvas／DOM、package 與 lockfile；README.md:3、conventions.md:5 現役為 Godot。
- decisions.md:26 稱「目前使用 kernel＋dev」、:27 稱「網頁為目前方向」。
- tests/README.md:6 稱 GodotUI/run.gd 為「主場景與輸入接線」，pages.yml 另有 7 個 UI runner；common/README.md:20 描述 code-map 含「測試在哪」欄，現檔無此欄。
- tidy 流程（README.md:46-50、manager-brief.md）提到的 integration 暫存提交、codex 非互動工人，與本輪 user.md:38,44 的 commit 與 codex 規則並存，未註明何者適用本輪。
- wf/tools 目前沒有 lint 腳本，但 STRUCTURE.md、tidy/gotchas.md:11、data-files.md:42 多處提到「lint」「BIGLIST」「broken=0」；實際只有 find_big_lists.py、check_anchors.py、tabledb.py check。

## 缺證據

- 循環 preload：無工具、本題未建邊表。
- `export_presets` include_filter 對子資料夾的比對行為。
- 「沒有執行案例」判失敗的實作位置。
- wf/org/design/assets 內大檔 spec/plan 是否已「完成」。
