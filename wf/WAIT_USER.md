# WAIT_USER — 等待使用者（只列 open）

[INDEX](INDEX.md)｜我的進度另記 [SESSION-LOG](SESSION-LOG.md)

需要**使用者親自**做 / 驗證 / 決定的事：實機測試、外部服務登入、環境變數、權限、付費、需帳號的下載、去開另一個 agent。agent 做到結構性驗證的極限，跨不過的那關記這裡。

條目格式：`- [工作流] 請使用者做什麼 → 做完我接著做什麼`，做完即刪。等別的 session / agent 不記這裡（判別表見 [WORKFLOWS](WORKFLOWS.md)）。

> 膨脹就拆：堆多了就開 `wait-user/` 按類別拆檔，本檔只留一張 `| 類別 | open | 清單 |` 導航表，每列連到 `wait-user/<類別>.md`（照 [STRUCTURE](STRUCTURE.md)）。

## 待使用者項

- [game] 請在 [Godot Pages](https://justty32.github.io/arena_cheater/) 試玩捕獸夾，回饋趣味、停追與反擊是否清楚、夾子圖示（舊版 390 寬幾乎看不見）是否放大或重畫。Godot 實機、手機觸控及滑鼠拖曳待驗 → 派 design／dev 小修。
- [game] 請策劃確認四題與後續機制／數值暫定值，及 PD08～PD10：300 秒按 hp 比例裁決、原數值熊勝率 98%、卡色是主因，現有換石使其由 37% 降至 5.6%，數值未改 → 派 design 依裁示調整。[11-25 決策](workflows/decisions.md)｜[細項](org/design/assets/pending-defaults.md)
- [org] 舊環境與 mecha-srpg 共用 Node 鎖無公平性，請選公平排隊或由你排時段 → 改工具或記規矩。
- [refactor] 請在 [Godot Pages](https://justty32.github.io/arena_cheater/) 實際操作重構後的圓場（戰前頁、出牌、換石、倍速、選支持者、重試、版面拖曳）與經典模式；介面拆檔後只有 headless 測試驗過 → 有問題我修，沒問題就封存架構 v2 的規格與計畫。
- [refactor] 請決定三個不影響行為的小尾巴要不要清：`arena_layout.gd` 已無呼叫者的 `ensure_module`、`compact_panels.gd` 恆為 false 的 `compact` 與相關分支、門面是否補回舊 engine 的 `redraw_cooldown` 屬性 → 你說清我就派一小批。
- [org] `wf/aos` 已封存：[SESSION-LOG](SESSION-LOG.md) 的三條舊 AOS 項與本檔的 Node 鎖一題是否可以關掉 → 你同意我就刪。
