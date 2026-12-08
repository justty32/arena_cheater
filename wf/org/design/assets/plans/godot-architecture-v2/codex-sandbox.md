# codex 沙箱條款（S2、S3、S4b 共用）

[入口](README.md)

這些條款依主控在本機用 codex-cli 0.174.0 實測的結果。凡是派給 codex 的任務書都要引用本檔，codex 動手前要讀完。

## 啟動

提示詞以 `/goal` 開頭，後面接任務書「goal」段的引文。不可以加 `--ephemeral`，因為 goal 需要持久的 thread。全程不執行 Godot、Node、npm。

## git

沙箱裡的 `.git` 是唯讀的。

- **可以用的唯讀指令：** `git status`、`git grep`、`git diff`、`git ls-files`、`git show`。
- **不能用的指令：** 凡是會寫入 index 的都不行，例如 `git add`、`git mv`、`git rm`。
- 暫存與提交由主控做，所以任務書不寫「用 git mv 保留歷史」。

## 檔案操作

- **一律用 `apply_patch`。** 建新檔、修改、刪舊檔都用它。
- **不用 PowerShell 寫檔或刪檔。** `Remove-Item -Force` 會被政策拒絕。`Set-Content`、`Out-File` 與重導向寫檔都不能用，因為預設編碼會破壞 UTF-8 與 LF。
- **刪舊 `.gd` 時，同名的 `.gd.uid` 也一起刪。**
- **新 `.gd` 不要手寫 `.uid`。** 主控收件後的 headless 匯入會產生，主控再一併提交。
- **不留暫存檔。** 若真的需要暫存檔，也用 `apply_patch` 建立，收工前刪掉。

## shell

shell 是 Windows PowerShell 5.1，每條指令都加 `-NoProfile`。本機 PATH 上沒有 `rg`；codex 自帶就用自帶的，否則改用 `git grep`。

完成條件的指令是 bash 語法，執行方式依序如下：

1. 能用的話，以 `bash -c '<command>'` 執行。
2. bash 不能用時，改用 `git grep` 或 `py -B` 做意思相同的檢查，並在回報中逐列註明是怎麼查的。
3. 正式判定以主控收件後用 Git Bash 複跑的結果為準。

`git grep` 搜不到未追蹤的新檔，查新檔時要用 `git grep --untracked`。

## 回報

回報要逐檔列出實際讀過的規矩檔名（任務書「固定條款」列的那些）與讀到的最後一行行號；開了子 agent 的，子 agent 也要列。沒讀完就先讀完再動手，不以時限為由省略。主控收件時先核對這一段。
