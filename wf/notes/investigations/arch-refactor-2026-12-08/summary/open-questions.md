# 10. 待拍板的開放問題

[README](README.md)｜只列選項與牽動範圍，不給推薦。

已抽到 [open-questions.json](open-questions.json)（16 列）。欄位：`id`、`question`、`decider`、`options`（A／B／C）、`scope`（每個選項牽動的範圍）。

**使用者決定**（涉及刪除、對照基準、規矩、文件去留）：
- Q01 舊 TS 的去留
- Q08 parity 保留與否
- Q09 metadata 斷言
- Q10 UI 測試耦合
- Q13 aos／org 文件封存
- Q14 已實作 spec 封存
- Q16 驗證時機與 push 衝突

**設計者決定**（純結構）：
- Q02 balance 資料位置
- Q03 兩核心共用基礎
- Q04 class_name
- Q05 7 層鏈
- Q06 AI 私有呼叫
- Q07 介面寫 state
- Q11 layout 反射
- Q12 CI 清單
- Q15 src/Godot 子資料夾

## 連動

- **Q01、Q09、Q14**：只要 Q09 維持現狀，移走舊 TS 或封存 v3 spec 都會讓 core runner 失敗。
- **Q08**：若 parity 凍結，Q03、Q05、Q07 只能重排結構，不能改 state 鍵、RNG 次序或 log 文案。
- **Q04**：成本隨 Q05、Q15 的搬動量增加。現況有 81 條邊、30 處測試路徑。
- **Q10**：介面改名時一定會碰到（與 Q07、Q11 相關），背景是使用者要求 codex 少寫、少跑測試。
- **Q16**：決定 codex 任務書的驗證段怎麼寫。
