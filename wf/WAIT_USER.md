# WAIT_USER — 等待使用者（只列 open）

[INDEX](INDEX.md)｜我的進度另記 [SESSION-LOG](SESSION-LOG.md)

需要**使用者親自**做 / 驗證 / 決定的事：實機測試、外部服務登入、環境變數、權限、付費、需帳號的下載、去開另一個 agent。agent 做到結構性驗證的極限，跨不過的那關記這裡。

條目格式：`- [工作流] 請使用者做什麼 → 做完我接著做什麼`，做完即刪。等別的 session / agent 不記這裡（判別表見 [WORKFLOWS](WORKFLOWS.md)）。

> 膨脹就拆：堆多了就開 `wait-user/` 按類別拆檔，本檔只留一張 `| 類別 | open | 清單 |` 導航表，每列連到 `wait-user/<類別>.md`（照 [STRUCTURE](STRUCTURE.md)）。

## 待使用者項

- [refactor] 請定案架構 v2 與七題建議（舊 TS 去留、parity、UI 測試耦合、驗證時機、aos 與部門文件封存、已實作 spec 封存、測試檔不拆）→ 定案後派 codex 做 S1。[待定案表](org/design/assets/specs/godot-architecture-v2-layout.md#待使用者定案)
- [refactor] codex 沙箱在本機開不了 `pwsh`（Store 版，`CreateProcessAsUserW failed: 5`），請選：自己開 codex、允許關閉沙箱、或改用非 Store 版 PowerShell 7 → 選定後才能派 codex 正式工作。
- [game] 請在 [Godot Pages](https://justty32.github.io/arena_cheater/) 試玩捕獸夾，回饋趣味、停追與反擊是否清楚、夾子圖示（舊版 390 寬幾乎看不見）是否放大或重畫。Godot 實機、手機觸控及滑鼠拖曳待驗 → 派 design／dev 小修。
- [game] 請策劃確認四題與後續機制／數值暫定值，及 PD08～PD10：300 秒按 hp 比例裁決、原數值熊勝率 98%、卡色是主因，現有換石使其由 37% 降至 5.6%，數值未改 → 派 design 依裁示調整。[11-25 決策](workflows/decisions.md)｜[細項](org/design/assets/pending-defaults.md)
- [org] 舊環境與 mecha-srpg 共用 Node 鎖無公平性，請選公平排隊或由你排時段 → 改工具或記規矩。
