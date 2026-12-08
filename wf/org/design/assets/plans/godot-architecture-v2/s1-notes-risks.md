# S1 風險、驗證與規格建議

[S1 說明](s1-notes.md)｜[任務書](task-s1.md)

**依 2026-12-08 使用者定案撰寫。**

## 六類斷裂逐類掃描（moving-things）

1. **硬編碼路徑**：
   - `res://` 字串 8 處：執行期 2、Godot 測試 6。
   - 匯出設定 2 處、工具 2 處、meta 141 列、coverage.json 181 列。
   - 全部列在 s1-edits.json。
   - `project.godot`、`.github/workflows/pages.yml`、`.codex/`、`.agents/` 都沒有舊網頁路徑；`.claude/` 不存在。pages.yml 裡的 `index.html` 是 Godot Web 匯出的產物名，不是舊網頁入口。
2. **相對自身推導**：
   - `subset-ui-font.py:15` 用 `parents[1]`、`parity-oracle.mjs:9` 用 `import.meta.dirname/..`，兩支工具都不搬，基準點不變。
   - oracle `:10` 依 `legacy/web/src` 是否存在來選來源，搬完會選到新位置。
   - 舊 TS 的 `import.meta.glob('/src/**')` 與 playwright 的 `testDir` 以 `legacy/web` 為根，跟著搬，不變。
3. **import 與 preload**：
   - Godot 端沒有任何 preload 指向舊網頁。
   - 舊 TS 內部的相對 import 一起搬，不變。只有跨出套件的 4 個 JSON import 和 1 個前綴要改（E19–E23）。
4. **md 連結**：見 [文件連動](s1-notes-docs.md)。S1-11 會驗 12 份 md。
5. **CI 與外部設定**：
   - pages.yml 只引用 `tests/Godot*`，不必改。
   - `.gitignore` 的 `node_modules/`、`dist/`、`coverage/`、`playwright-report/`、`test-results/` 都沒錨定，在 `legacy/web/` 下照樣忽略。
   - `.gitattributes` 不必改。
   - `git check-ignore` 確認 `data/` 與 `legacy/` 不會被忽略。
6. **執行期資料目錄**：
   - 根目錄未追蹤的 `node_modules/`、`dist/`、`test-results/` 留在原地，不搬也不刪。
   - 有兩個「目錄不存在就恆真通過」的點，都有防護：
     - `metadata.gd` 掃一個不存在的目錄會得到空清單，迴圈恆真；由 E11 的存在斷言擋住。
     - `font.gd` 掃不到腳本時會在 `scripts == 0` 判失敗。

## 解析期不報、執行期才壞的

- **匯出漏收 JSON（最危險）**：
  - FileAccess 讀的檔不在資源相依閉包裡，只能靠 include_filter 收進 PCK。
  - 漏了的話，`arena_shared._init` 只會 `push_error` 後 return，遊戲會用空的 balance 啟動。
  - CI 的 Web 匯出只檢查 4 個產物非空，抓不到。只有本機的 PCK 驗證抓得到。
- **res:// 字串常數**：
  - 寫錯不會報解析錯。
  - 執行期 2 處寫錯時，CI runner 的日誌會出現 `ERROR:` 而判失敗。
  - 測試常數寫錯時，由該 runner 失敗。
- **meta 的 `source_path`、前綴規則**：只有 core runner 的 metadata 案例會檢查。
- **舊 TS 的 import、Vite 設定**：沒有任何本機驗證會檢查。
- **coverage.json 與 md 連結**：只有 `tabledb.py check` 與 S1-11 會檢查。

## 風險前五名

1. **匯出漏收 `data/arena-balance.json`。** 對策：E03–E04、S1-13，加上主控做 PCK 驗證。
2. **metadata.gd 改漏一處。** 它有 7 個改點加 1 行插入，漏改任一處 core runner 都會失敗，只是到主控實跑才看得到。對策：S1-07、S1-09，並列出插入後的行號。
3. **`.gdignore` 底下的 `DirAccess` 行為沒有實證。** 對策：E11 的斷言會自我驗證；萬一失敗，退路是把 legacy 的掃描改成固定清單。退路要另外批准。
4. **舊工具鏈靜默失效**，包括 Vite 的 fs.allow 與 TS 對 JSON 的處理。對策：E24，並在文件註明「搬後未實跑」。
5. **S2 細化檔的行號位移。** `metadata.gd` 插入一行後，S2 edits.json 的 S2-09 會從 :37 變成 :38，S2-08 的 :3 不變。plan README 交接第 2 步原本就要求 S1 後重跑腳本並校正行號，主控派 S2 前照做。

## 主控驗證

在 repo 根目錄，用 PowerShell 7 依序執行：

```powershell
. ./tools/godot-env.ps1
Invoke-GodotHeadless -GodotArguments @('--import') -TimeoutSeconds 180
# 接著跑 CI 的 10 支 runner（清單見 dev-env.md），數字比對 baseline.md
$pck = Join-Path (Get-Location) '.tools/export/ArenaCheater-s1.pck'
$r = Invoke-GodotHeadless -GodotArguments @('--export-pack', 'Windows Desktop', $pck) -TimeoutSeconds 180
Select-String -LiteralPath (Join-Path $r.LogDirectory 'godot.log') -Pattern 'res://data/arena-balance.json|res://src/arena|res://legacy'
New-Item -ItemType Directory -Force .tools/packed-s1 | Out-Null
Invoke-GodotHeadless -ProjectPath .tools/packed-s1 -GodotArguments @('--main-pack', $pck, '--script', (Resolve-Path tests/GodotUI/packed.gd).Path)
```

**判準**：

- 匯出日誌的 `savepack` 行只出現 `res://data/arena-balance.json`，不出現 `res://src/arena` 或 `res://legacy`。HEAD 時的同類日誌 `c0be32…` 列的是 `res://src/arena/data/arena-balance.json`，可以對照。
- packed.gd 印出 `Packed flows: 2 modes, 0 failures`。

**前置條件與證據**：

- 匯入過的 `.godot/`。
- PCK 匯出不需要 export templates：`.tools/godot-user/roaming/Godot/export_templates` 是空的，S0 之前的 PCK 匯出照樣成功。
- 隔離目錄必須在 repo 內，helper 會拒絕 repo 外的目錄。之前的 `.tools/packed-*` 都是空目錄，照樣跑過。
- 外部腳本的絕對路徑寫法是依 GODOT-TOOLS.md 與 packed.gd 檔頭推斷的。過去實際用的指令沒有留在日誌裡，所以這一行屬「推斷，未實證」。

**未驗的**：Web 匯出，要等 CI；舊 TS 工具鏈，本機沒有 Node。

## 建議修改規格

1. **`metadata.gd` 不是「3 行」，是 7 處加 1 行插入。** 規格寫 :6、:38、:170，實際還要改 :4、:5（資料路徑）與 :97、:98（負向案例字串，保原意）。另外 :38 要成立，必須讓 :36 也掃 `res://legacy/web/src`。
2. **讀 balance 的位置不是「4 個」。** 執行期 2、匯出 2、Godot 測試 4 個常數、工具 2、舊 TS 4，共 14 處；加上 meta 的 141 列和 coverage.json 的 181 列。
3. **補上 oracle `:82`。** 規格說 oracle 不必改，但 `:82` 用 `source` 拼 data 路徑，搬完會 ENOENT（E18）。
4. **補上 Vite 的 fs.allow。** 跨出套件讀 `data/`，dev server 預設會擋（E24）。
5. **資料不在 legacy 留副本。** 現在舊 TS 與 Godot 讀的是同一份 balance，parity fixtures 的 sha256 也取自它。留兩份會分岔，而且 design 的數值寫權只涵蓋一份。
6. **S1 的執行者改為 Claude agent。** 原因是 codex 的沙箱裡 `.git` 唯讀。layout 的「codex 任務書的固定條款」對 S1 不適用：`git mv` 是刻意的，與 S2「不用 git mv」不同。
7. **`tests/simulation`、`tests/e2e` 跟著搬是對的。** 它們只被 Godot 端當紀錄引用，也就是 coverage.json；沒有任何現役測試讀它們。
