# SESSION-LOG — 進度（只列 open）

[INDEX](INDEX.md)｜等使用者的另記 [WAIT_USER](WAIT_USER.md)

**寫入時機**：
1. **開始**多步驟工作前先寫一行 open（不是做完才寫）；硬中斷時本檔才有「進行中」。
2. **每次 commit 後**更新或刪除該行。
3. 條目格式：`- [工作流] 一句 open 狀態 → 下一步 / 連結`；完成即刪，歷史交給 git log，決策落到 [workflows/decisions.md](workflows/decisions.md)。

> 膨脹就拆：過大就開 `session_logs/` 按工作流拆檔＋index（照 [STRUCTURE](STRUCTURE.md)）；記成日誌時照 [STRUCTURE 日誌寫法](STRUCTURE.md#日誌寫法)。

## 最新進度

- [game] 可自訂競技場 UI 開發中：輸入設定、Field 與 Layout 分工實作，主線整合手牌並串行 headless 驗證後部署 → 依 [計畫](org/design/assets/plans/customizable-arena-ui.md) 推進輸入、視角、施法預覽與模組布局。


現役規矩見 [使用者偏好](workflows/common/user.md)、[Godot 開發環境](workflows/dev-env.md) 與 [驗證](workflows/testing.md)。原 AOS／Node 工具與鎖屬舊環境，適用性待確認，入口見 [AOS](aos/README.md)。

- [game] 碰撞直徑 1 m 為候選 → 排入前由 art／dev 核對畫面與碰撞。[V3 第一切片結論](workflows/decisions.md)
- [design] PD10 固定換石政策待策劃／真人回看，確認方向。[PD10 分析結論](org/design/assets/audits/pd10-2026-11-25/conclusions.md)
- [game] V3 機制／數值標「暫定」待策劃確認；捕獸夾與 PD08～PD10 見 [WAIT_USER](WAIT_USER.md)。種子、惠惠、未實作武器／法術仍未排程。
- [org] 舊 AOS 帳號切換待確認 → 下次啟動核對 mine_arena 使用 `~/.claude-alt`。`wf/aos/defs/daemon/.env` 已設定 `CLAUDE_CONFIG_DIR`，上層設定優先。eca-aos 待確認；切換靠文件接續，勿信舊摘要。
- [org] 舊環境 Node 共用鎖待決定 → 依 [WAIT_USER](WAIT_USER.md) 確認公平排隊或分時。
- [org] 舊 AOS 背景 sleep 擋住 `new_mail` 的原因待 eca-aos 查明。該環境定時用 `clock_register`，等人用 `goal` 的 pause／resume。[AOS 回報](notes/investigations/aos-feedback.md)

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|
