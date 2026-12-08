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
| 部門模型 | 2026-11-23 定成長期設定，但只是參考，可以依工作量調整。每個部門用哪個模型，以 [org 部門表](../../org/README.md) 為準 |
| 筆記放哪 | 2026-11-23 使用者說：「wf就是你的地盤了，各種筆記啥的都放這裡」。agent 的筆記、調查、規劃一律放 `wf/`，照 [STRUCTURE](../../STRUCTURE.md) 的分層擺 |

領域詞彙常猜錯 → 開 `glossary.md`（見 [common/README](README.md)）。

專案原始需求見 [PROJECT](../../../PROJECT.md)。使用者提供的 repository 為 [justty32/arena_cheater](https://github.com/justty32/arena_cheater)，已設為本機 origin。參考 repo 的偏好與授權不自動套用本專案。

## 2026-12-08 本輪最新要求（現行長期偏好，優先適用）

本節是本輪確認的長期偏好。與下方歷史輪次的模型分派、閱讀豁免或授權記錄有歧義時，以本節及使用者當下的明確指示為準。

工作盡量委派，由主 agent 與使用者交流並整合成果。各 agent 可以再開子 agent，模型可依任務自由選擇，簡單工作與雜活建議用 Sol。所有 agent（含主 agent 與各層子 agent）都須在動手前通讀專案規矩，簡單工作與雜活也一律適用。與使用者一律使用繁體中文。

本專案所有 commit 都必須使用 `justty32` 的 Git 身分。提交前核對 `user.name`、`user.email` 及實際生效的 author 和 committer。當前環境找不到 `justty32` 身分時，唯讀查 WSL 的 Git 設定與有效身分。確認兩種身分都符合後才可提交。下方歷史輪次的 pull、push 授權僅適用於原輪次。

## Godot GDScript 遷移（本輪最新要求，優先適用）

整個專案移植至純 Godot GDScript，完整保留原有玩法與功能。使用 repo 根目錄所提供的 Godot 4.7.2 Windows x64 執行檔。全程離線，不下載工具，不採用 Mono、.NET 或 C#，所有寫入限於 repo。

測試只用 headless。Godot 與 Node 一律由主 agent 統一串行排程，其他 agent 不得自行執行。Windows 的 headless 執行須加單一工作鎖與逾時，最多使用四顆邏輯 CPU，暫存、日誌及使用者資料導向 `.tools/`。

移植時建議保留 TypeScript 狀態 Dictionary 的 camelCase 鍵與字串 ID，GDScript 函式用 snake_case，double 對應 float，LCG 用 `& 0xffffffff` 維持 32 位元行為。對 Variant 來源使用明確型別或 `var x = …`，避免用 `:=` 推斷，也避免循環 preload。

版控追蹤檔不得超過 1,000,000 bytes，發現現有超標檔時只回報。不得刪除其他人的檔案。2026-12-08 使用者追加授權「可以部屬到github pages，去吧」，本輪可提交並推送 Godot 遷移以完成 Pages 部署；commit 仍須以 `justty32` 為 author 與 committer。

## 委派與試玩

2026-11-18 使用者允許並行開多個 agent，但同一時間只能有一個 agent 試玩，以免太多 Node.js 程序同時執行。當輪普通工作交給 Sol，試玩交給 Astra。所有 agent 動手前都要先讀 `wf/` 規矩。

## 2026-11-17 委派與語言

2026-11-17 使用者原文：

> 早上好，先通讀wf/規矩。事情盡量交給agent做，普通工作交給sol，簡單工作與雜活交給terra。agent做事前也要讀過wf/規矩，簡單工作與雜活除外。先git pull。都用繁體中文跟我對話。

本輪盡量委派 agents，普通工作使用 `gpt-6.1-sol`，簡單工作與雜活使用 `gpt-6.1-terra`。一般 agent 動手前須讀過 `wf/` 規矩，簡單工作與雜活除外；以繁體中文與使用者對話。本輪明確授權 pull，沒有新增 push 授權。

## 歷史輪次委派與 push 授權

2026-11-11 使用者原文：

> 先通讀wf/規矩。事情盡量交給agent做，你就負責跟我交流。可以隨意push。

當輪先通讀 `wf/` 規矩，任務盡量由 agents 執行，主 agent 負責與使用者交流及整合成果。當輪 push 已授權，不需重問；不推定未來 session 永久授權，也不擴及其他對外或不可逆操作。下方舊輪的模型選擇與子 agent 授權不當作當輪新指示。

2026-10-29 使用者原文（授權僅適用當輪）：

> 先通讀wf/規矩，然後看看狀況。事情都交給agent做，模型隨你選。agent可以派子agent，agent工作前都要讀過wf/規矩，除了簡單工作與雜活。可以隨意push。
