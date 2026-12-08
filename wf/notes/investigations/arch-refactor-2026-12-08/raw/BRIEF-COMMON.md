# 共同任務書（每個子 agent 必讀；本檔是暫存，最後會刪）

repo：`C:\code\mine\arena_cheater`。奇幻自走棋，現役 Godot 4.7.2 純 GDScript，舊 TypeScript／Vite 原型保留對照。
本線是「資料蒐集」：後續有人要依你的產物重新設計架構與拆檔／tidy。你只蒐集**事實**，不做設計、不下建議、不改程式。
每則事實附出處（`路徑:行號`、函式名、指令輸出）。不確定就寫「缺什麼證據」，不要補完。全程繁體中文。

## 動手前必讀（至少）
`AGENTS.md`、`wf/STRUCTURE.md`、`wf/workflows/common/user.md`、`wf/workflows/common/conventions.md`、`wf/workflows/tidy/gotchas.md`、`wf/workflows/common/data-files.md`、`wf/workflows/investigation.md`，再加上你題目相關者（各自任務書列出）。

## 硬性限制
- **唯一可寫位置**：`wf/notes/investigations/arch-refactor-2026-12-08/`。其他檔一律唯讀。暫存檔放其下 `raw/`（檔名加你的批次前綴，例如 `raw/t2a-xxx`）。不寫 repo 根、不寫 repo 以外（含系統 temp、scratchpad）。
- 不 commit／stage／push、不改 git 設定。git 只用唯讀指令（ls-files、log、show、grep、diff）。
- **不執行 Godot、Node、npm、npx、vite、playwright**。可以跑 Python 3 唯讀工具；跑 Python 一律加 `-B`（避免在 `wf/tools/` 產生 `__pycache__`）。
- 不用網路。不碰 repo 以外任何東西。
- 省 CPU／記憶體：不要對整個 repo 跑重型遞迴，略過 `.git/`、`.godot/`、`.tools/`、`node_modules/`、Godot 執行檔。優先用 `git ls-files` 列檔。
- Windows、可能是 CRLF checkout：量 bytes 用 `git show HEAD:<檔> | wc -c`，量行數用 `git show HEAD:<檔> | wc -l`。行號以 `git show HEAD:<檔>` 或直接 Read 工作區檔為準（工作區與 HEAD 對 src/ 應一致）。
- 你不能再開子 agent；自己做完。
- `wf/SESSION-LOG.md`、`wf/workflows/common/user.md` 有別人同時在改，不要動。

## 產出格式
- 給 AI 消化的條列 > 1 KB 存 `.json`，契約 `wf-table/1`：`{"contract":"wf-table/1","source":"<相對本檔的來源，可寫 README.md>","extracted":"2026-12-08","columns":[...],"rows":[{...}]}`。值用字串或巢狀物件。路徑欄若是 repo 路徑而非相對本檔的連結，**不要**列進 `link_columns`、欄名也不要以 `_path`／`_link` 結尾（改叫 `path`、`file` 等）。
- 散文／導航用 md，單一 md ≤ 8192 bytes（用 `wc -c` 量），超過就拆檔。UTF-8、LF。
- 只寫事實與出處，不寫「建議」「應該」「方案」。
- 完成後回報：你寫了哪些檔（路徑＋bytes）、每檔一句內容、拿不準或沒查到的項目（缺什麼證據）。
