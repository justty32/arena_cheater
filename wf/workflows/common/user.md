# user — 使用者偏好與確認邊界

[common/README](README.md)

agent 不用重猜的事。always-on 鐵律在 AGENTS.md，這裡是**這位使用者**的偏好——改了改這裡，不改鐵律。

**何時用**：使用者說了偏好、講定了確認邊界（哪些事可以直接做、哪些一定先問）、或講定分支慣例／時區／語言時，記到這裡。
**何時不用**：一次性的小事不必記（例如「這次先不要跑測試」）——那是當下的指示，不是長期偏好；長期知識歸屬層的原則見 [STRUCTURE](../../STRUCTURE.md)。

## Done when

對應的那一列已更新（或新開一列），沒有留下與新偏好矛盾的舊值。

| 項目 | 設定 |
|------|------|
| 語言 | 繁體中文（依目前對話）；識別字沿技術慣例 |
| 分支慣例 | 主分支為 main；尚未指定提交訊息／PR 慣例 |
| 圖像與設計 | 圖像／設計相關工作交給 `gpt-6-astra` 處理 |
| 直接做、不用問 | 已授權的非侵入式導入、專案文件適配、參考 repo 唯讀查閱與本機驗證 |
| 一定先問 | 未有既定授權的對外或不可逆操作（push 與對外動作依鐵律 2）|
| 回覆風格 | 通用風格見 [reply-style.md](reply-style.md)；這位使用者的例外：尚未指定額外偏好；使用者問「要不要」時附**可執行判準**（門檻數字）與後果，讓他能改數字 |
| 時區 | Asia/Taipei（工作環境提供） |
| 部門模型 | 2026-11-23 定成長期設定，但只是參考，可以依工作量調整。舊 org 部門表已封存（見[封存索引](../../archive/README.md)），現行分派以下方「2026-12-08 本輪最新要求」為準 |
| 筆記放哪 | 2026-11-23 使用者說：「wf就是你的地盤了，各種筆記啥的都放這裡」。agent 的筆記、調查、規劃一律放 `wf/`，照 [STRUCTURE](../../STRUCTURE.md) 的分層擺 |

領域詞彙常猜錯 → 開 `glossary.md`（見 [common/README](README.md)）。

專案原始需求見 [PROJECT](../../../PROJECT.md)。使用者提供的 repository 為 [justty32/arena_cheater](https://github.com/justty32/arena_cheater)，已設為本機 origin。參考 repo 的偏好與授權不自動套用本專案。

## 2026-12-08 本輪最新要求（現行長期偏好，優先適用）

本節是本輪確認的長期偏好。與[歷史輪次](user-history.md)的模型分派、閱讀豁免或授權記錄有歧義時，以本節及使用者當下的明確指示為準。

本輪主控是 Claude Code。主 agent 只負責與使用者交流與整合，事情盡量交給 agent。普通工作交給 opus，簡單工作與雜活交給 sonnet。agent 可以再開子 agent。所有 agent（含主 agent 與各層子 agent）都須在動手前通讀 `wf/` 規矩，簡單工作與雜活也一律適用。與使用者一律使用繁體中文。

正規派線流程：一個 opus 帶隊指揮 sonnet 蒐集資料，另一個 opus 彙總並交給 fable，fable 設計規劃與架構，另一個 opus 細化（可多個），再由 opus 帶隊指揮 sonnet 實作。適用大部分任務。低難度任務簡化成 opus 帶隊指揮 sonnet。

本專案所有 commit 都必須使用 `justty32` 的 Git 身分。當前環境找不到時，用 WSL 的 Git 設定。2026-12-08 查到 WSL global 為 `justty32 <justty32@gmail.com>`，Windows global 是別的身分。提交時逐次覆寫 author 與 committer，提交後核對實際生效的值。[歷史輪次](user-history.md)的 pull、push 授權僅適用於原輪次。

commit 前確認 git 追蹤檔沒有超過 1 MB 的大檔，有就拆分。注意 CPU 與記憶體用量，不動本 repo 以外的東西。測試只能 headless。盡量不用網路。

本輪任務：由 Claude 做 tidy 並重新設計架構。順序是先定新架構，再依新架構定拆檔方式，程式拆檔交 codex。本輪沒有新增 push 授權。

codex 由主控（Claude）用 PowerShell 呼叫 codex CLI 開啟。本機為 codex-cli 0.174.0，`goals` 功能為 stable、已啟用。能力對應：astra 約等同 opus，sol 約等同 sonnet。正規派線流程照此嫁接到 codex：astra 帶隊，sol 做簡單工作與雜活。派 codex 時一定要設置 goal，因為 astra 與 sol 容易做到一半就停下來。派 codex（GPT 系模型）時，任務書要明寫盡量少寫測試、少跑測試，只做必要的；GPT 系模型容易把大部分時間花在寫測試與跑測試上。架構 v2 與七題已照建議定案；codex 的開法由主控決定，做法見 [dev-env](../dev-env.md#codex-cli)。

2026-12-08 使用者原文：

> 確保你已經通讀過wf/規矩，如果還沒那就去讀。事情盡量交給agent做，你就負責跟我交流。普通工作交給opus，簡單工作與雜活交給sonnet。agent可以開子agent。所有agent做事前也都要通讀過wf/規矩。所有git commit都必須使用justty32這個帳號，找不到的話就去使用wsl的git設定。commit前要注意git tracked中沒有超過1MB的大檔案，有的話就拆分。請用繁體中文跟我對話。要注意cpu/mem的使用，並且要小心不要動到這個repo以外的東西。可以測試，但必須使用headless方式。盡量不要使用網路。一條正規的任務派線流程是讓一個opus帶隊、指揮sonnet蒐集資料、另一個opus彙總並交給fable、fable設計規劃與架構、另一個opus細化(可以多個)、opus帶隊指揮sonnet實作。此流程可適用於大部分任務，低難度任務可以簡單讓opus帶隊指揮sonnet即可。

2026-12-08 使用者原文（本輪任務）：

> 好，先前這個repo是用codex gpt做的。這次讓你來，是想要請你做重構拆檔+tidy，另一方面也是想請你重新設計架構。之後我再讓codex實作

2026-12-08 使用者原文（codex 相關，三段）：

> 那不如先定新架構好了，然後再來定拆檔方式。我之後再讓codex去拆。或是你可以直接用powershell呼叫codex cli讓他去用

> 好，那就你開。codex這塊，其模型的能力評級大約是：astra等同opus，sol等同sonnet，派線方式可以嫁接入我們先前提到的那個。然後請一定要設置goal，因為astra/sol都很容易做到一半就停下來。

> 還有，gpt系模型很喜歡寫測試和做測試，搞到有八成的時間都浪費在測試上，請讓他盡量少寫測試、做測試，只做必要的就好。

2026-12-08 使用者原文（回覆架構定案與 codex 沙箱兩題）：

> 1.可以。2.都可以，隨你

## Godot GDScript 遷移

整個專案移植至純 Godot GDScript，完整保留原有玩法與功能。使用 repo 根目錄所提供的 Godot 4.7.2 Windows x64 執行檔。全程離線，不下載工具，不採用 Mono、.NET 或 C#，所有寫入限於 repo。

測試只用 headless。Godot 與 Node 一律由主 agent 統一串行排程，其他 agent 不得自行執行。Windows 的 headless 執行須加單一工作鎖與逾時，最多使用四顆邏輯 CPU，暫存、日誌及使用者資料導向 `.tools/`。

移植時建議保留 TypeScript 狀態 Dictionary 的 camelCase 鍵與字串 ID，GDScript 函式用 snake_case，double 對應 float，LCG 用 `& 0xffffffff` 維持 32 位元行為。對 Variant 來源使用明確型別或 `var x = …`，避免用 `:=` 推斷，也避免循環 preload。

版控追蹤檔不得超過 1,000,000 bytes，發現現有超標檔時只回報。不得刪除其他人的檔案。

歷史輪次的目標與當輪授權（僅適用原輪次，不是現行授權）見 [user-history.md](user-history.md)。
