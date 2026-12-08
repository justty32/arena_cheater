# 任務書 S1：舊網頁搬到 legacy/web、資料搬到 data

[入口](README.md)｜說明 [s1-notes](s1-notes.md)｜前置：工作區乾淨，HEAD 含本資料夾的 `s1-*` 檔

**依 2026-12-08 使用者定案撰寫**（架構 v2 與七題建議全部照建議，含「舊 TS 整包搬到 `legacy/web/`」）。依據 HEAD `cd0dbe2` 的檔案推導，未執行 Godot 或 Node。

**執行者**：Claude Code 的一個 opus 帶隊，指揮 sonnet。不派 codex：codex 的 workspace-write 沙箱裡 `.git` 是唯讀的，`git mv` 會失敗。

## 目標

把舊 TypeScript／Vite 網頁原型整包搬到 `legacy/web/`，內部相對路徑不變。把 `src/arena/data/` 的兩個數值 JSON 搬到 `data/`。只修因搬檔而斷的路徑與連結，不改任何行為。

## 完成條件（全部要成立）

[s1-done-checks.json](s1-done-checks.json) 有 15 列，每列的 `command` 在 repo 根目錄用 Git Bash 執行，輸出都要符合 `expect`。查法：`py -B wf/tools/tabledb.py wf/org/design/assets/plans/godot-architecture-v2/s1-done-checks.json find phase=S1`。

這 15 列檢查的是：

- **路徑**：舊位置不存在；`legacy/web` 有 129 檔；`data/` 有 2 檔；`src/` 只剩 Core、Classic、Godot；`legacy/.gdignore` 存在。
- **git 狀態**：index 只有 131 筆純改名（R100）；未追蹤的新檔只有 `.gdignore`；改過內容的檔恰好 27 個。
- **舊路徑**：`grep` 現役程式、測試、工具與設定，舊路徑回 0 行。
- **引用都指向存在的檔**：`res://` 字串、meta 的 `source_path`、舊 TS 的 JSON import、12 份 md 的連結、coverage.json 的連結。
- **讀根目錄 data/**：匯出設定、oracle、Vite 設定都已改好。

其中 S1-08 到 S1-11 呼叫 [s1-check.py](s1-check.py)，它只讀工作樹、不寫檔，印出 `[]` 表示通過。

## 規矩

- **先讀規矩。** 帶隊與每個 sonnet 動手前都要通讀以下各檔，並在回報列出實際讀過的檔名：
  - `AGENTS.md`、`wf/STRUCTURE.md`、`wf/WORKFLOWS.md`、`wf/INDEX.md`；
  - `wf/workflows/common/` 的 user、conventions、code-map、reply-style、gotchas、data-files；
  - `wf/workflows/` 的 dev-env、testing、decisions、`refactor/README.md`、`refactor/moving-things.md`、`tidy/gotchas.md`。
  
  接著讀 [s1-notes](s1-notes.md)。
- **git**：
  - 搬移一律用 `git mv`，保留歷史。`git mv` 會把改名寫進 index，這是本期唯一允許的 index 變動。
  - 不 `git add`、不 commit、不 push、不改 git 設定。暫存與提交由主控另派。
- **不執行 Godot、Node、npm、npx。** 驗證由主控跑。
- **不連網，不碰 repo 以外的東西。** 暫存放 scratchpad，或 `.tools/s1/`。
- **只改清單內的東西。**
  - 不新增測試，不改測試邏輯，不改程式行為、數值、文案。
  - 只改 [s1-edits.json](s1-edits.json) 列出的字串。
  - 清單沒寫到的斷點，停下回報，不自行擴大範圍。
- **紀錄不改。** 不跑 `wf/tools/fix_moved_links.py --apply`，因為它會改到報告、稽核等紀錄檔。
- **派工。** 同時最多 3 個 sonnet。兩個 sonnet 不碰同一個檔，同一個檔的所有列交給同一人。
- **shell 與編碼。**
  - shell 字串裡的 `>` 要加引號。
  - Git Bash 沒有 `python3`，用 `py -B`。
  - 改內容用 Edit 工具。
  - 新檔 UTF-8、LF。
  - 本機 `core.autocrlf=true`，工作樹有些檔是 CRLF，例如 coverage.json。保持原狀，不要轉換整檔換行。

## 步驟

**1. 帶隊搬資料（先做，自己做）。** 照 [s1-moves.json](s1-moves.json) 的 M01、M02：先 `mkdir -p data`，再 `git mv` 兩個 JSON。

**2. 帶隊搬舊網頁。** 照 M03–M15 的順序：

- `mkdir -p legacy/web/src legacy/web/tests`。
- 資料夾整個 `git mv`，例如 `git mv src/arena legacy/web/src/arena`。
- 根目錄 6 個檔逐一 `git mv` 到 `legacy/web/`。
- 若殘留空目錄 `src/arena/data`，用 `rmdir` 刪掉。
- 根目錄未追蹤的 `node_modules/`、`dist/`、`test-results/` 不是版控檔，**不動**。

**3. 建 `legacy/.gdignore`**（M16），內容只有一個 LF。

**4. sonnet 改路徑。** 照 s1-edits.json 的 39 列，依檔案分給最多 3 個 sonnet。建議分法：

- **甲：Godot 端。** E01–E14、E16、D06–D10。
  - E10 是在 metadata.gd 插入一行，之後 :38、:97、:98、:170 各往下移一行。
  - E16 是在 coverage.json 機械替換，恰 181 處。
- **乙：資料、工具與舊 TS。** E15、E17–E24、D01–D05。
  - E15 是在 meta 機械替換，恰 141 處。
  - E24 是在 vite.config.ts 插入一行。
- **丙：文件。** D11–D15。

規則：

- `file` 欄寫的是搬移後的路徑，`line` 是 HEAD 的行號。
- 找不到 `before` 時用 grep 找，不要猜。
- 機械替換前後都用 `grep -c` 核對次數。

**5. 帶隊自檢**，見下節。不符的先修，修不了就停下回報。

## 自檢指令（做完由帶隊跑）

在 repo 根目錄用 Git Bash 執行：

```sh
F=wf/org/design/assets/plans/godot-architecture-v2/s1-done-checks.json
py -B wf/tools/tabledb.py "$F" find phase=S1   # 逐列取 command 執行並比對 expect
git status --short | head -200
git diff --cached -M --name-status | awk '{print $1}' | sort | uniq -c   # 應只有 131 R100
git diff --name-only                       # 應為 s1-edits.json 的 27 個檔
grep -c '"source_path": "legacy/web/src/arena/' data/arena-balance-meta.json   # 141
grep -c '"old_path": "../../legacy/web/tests/simulation/' tests/GodotCore/coverage.json   # 181
grep -n 'legacy/web/src' tests/GodotCore/metadata.gd   # :6、:37、:39、:98、:99、:171
```

## 回報

交給主控，內容：

- 每個 agent 讀過的規矩檔名。
- `git status --short` 全文。
- done-checks 15 列，逐列貼指令與輸出。
- 與本任務書不同之處，逐條附理由。
- 開了哪些 sonnet、各改了哪些檔。

主控收件後依序執行：

1. headless 匯入。
2. CI 的 10 支 runner，案例數與檢查數要等於[基準](baseline.md)。
3. PCK 匯出與隔離驗證，指令見 [s1-notes-risks](s1-notes-risks.md#主控驗證)。
4. 另派提交，`legacy/.gdignore` 要一起 add。
