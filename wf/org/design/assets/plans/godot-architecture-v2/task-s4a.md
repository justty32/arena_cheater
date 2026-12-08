# 任務書 S4a：介面搬到 src/ui（純搬檔與改路徑）

[入口](README.md)｜前置：S3 已提交，`src/sim/arena`、`src/sim/classic` 已存在｜**執行者：Claude 的 agent**（opus 帶 sonnet），不派 codex

**依 2026-12-08 定案撰寫。** 本期只搬檔與改路徑，不改任何程式邏輯、成員名或測試斷言。改寫留給 [S4b](task-s4b.md)。

## 完成條件（全部要成立）

[s4-done-checks.json](s4-done-checks.json) 裡 `phase=S4a` 的 5 列，每列的 `command` 都要在 repo 根目錄用 Git Bash 執行，輸出符合 `expect`。

查法：`py -B wf/tools/tabledb.py wf/org/design/assets/plans/godot-architecture-v2/s4-done-checks.json find phase=S4a`。

這 5 列檢查的是：

- `src/Godot` 已刪除，34 個新檔都在。
- 除了含 `res://src/` 的行，每檔內容都與 HEAD 相同。
- `.gd.uid` 原樣搬過去。
- 程式、測試、場景、設定、工具與 CI 裡都沒有 `src/Godot`。
- 資料夾全是小寫。

## 固定條款

- **先讀規矩。** 動手前通讀：
  - `AGENTS.md`、`wf/STRUCTURE.md`、`wf/WORKFLOWS.md`
  - `wf/workflows/common/` 的 user、conventions、code-map、gotchas
  - `wf/workflows/refactor/` 兩檔
  - 本資料夾的 [s4-notes](s4-notes.md)

  回報時列出實際讀過的檔。
- **分工。** opus 帶隊並負責核對。sonnet 子 agent 最多 2 個，只做搬檔與逐行改路徑。
- **搬檔。** 用 `git mv` 搬 `.gd` 與同名的 `.gd.uid`，uid 內容不改。不用刪除再新建的方式，以免 uid 重新產生。
- **改路徑。** 只改 [s4-edits.json](s4-edits.json) 裡 `phase=S4a` 的 55 行。動手前先用 `grep -rn 'res://src/Godot/'` 重新取得行號；S1–S3 若改過同一行，以 `after` 欄的檔案路徑為準。
- **不改程式。** 不新增或刪除行，不改 state 鍵、成員名、節點名、文案或註解。
- **全程不執行 Godot、Node、npm。**
- **不 commit、不 push。** 用 `git mv` 會更新 index，這是允許的；但不另外 `git add` 其他檔，不 commit。
- **不連網，不碰 repo 以外。** 暫存放 `.tools/s4a/`。

## 步驟

1. **建資料夾並搬檔。** 依 [s4-moves.json](s4-moves.json) 建好 `src/ui` 與底下的子資料夾，再逐列 `git mv` 34 檔及其 `.gd.uid`。全部搬完後，`src/Godot` 應該是空的，把它刪掉。
2. **改程式內的路徑。** 範圍是 `src/ui` 內 38 行的絕對 preload。同一資料夾內的相對 preload，例如 `preload("pregame_panel.gd")`，不用改。
3. **改其他地方的路徑。**
   - 測試 13 行：`tests/GodotCore/copy.gd`、`geometry.gd`，以及 `tests/GodotUI` 的 6 檔。
   - `scenes/main.tscn:3`。
   - `export_presets.cfg` 的 `:8` 與 `:23`：把 `src/Godot/*.gd,src/Godot/*.gd.uid` 換成 `src/ui/*.gd,src/ui/*.gd.uid`。
   - `tools/subset-ui-font.py:18`：把 `"src/Godot"` 換成 `"src/ui"`。
4. **自查。** 逐列執行 S4a 的完成條件。另外用 `grep -rn 'src/Godot' --include='*.md' .` 列出還提到舊路徑的文件。這些文件不要改，留給 S5 處理，只要寫進回報。

## 回報

交給主控，內容包括：

- 讀過的規矩檔。
- 搬移清單，可以貼 `git status --short`。
- S4a 的 5 列完成條件，逐列附上指令與輸出。
- 還提到舊路徑的文件清單。
- 與本計畫不同的地方，逐條附上理由。

主控收件後依序執行：

1. headless 匯入。
2. CI 的 10 支 runner：案例數與檢查數要等於[基準](baseline.md)，font 的腳本數不變，仍是 47。
3. PCK 驗證。

都通過後提交。
