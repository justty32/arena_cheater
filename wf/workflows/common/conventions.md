# conventions — 專案慣例

[common/README](README.md)｜[code-map](code-map.md)

現役專案採 Godot 4.7.2 與純 GDScript，玩法與介面分離。舊 TypeScript 保留供行為與資料對照。

| 項目 | 規矩 |
|------|------|
| 文件 | 繁體中文，區分已確認、提案、實作與驗收，保留來源原文。 |
| 佈局 | Godot 入口位於根目錄，場景用 `scenes/`，工作流用 `wf/`。 |
| 檔案 | UTF-8、LF。GDScript 檔案與函式用 snake_case，保留既有入口、資源路徑及 UID。 |
| 相依 | 現役使用標準版 Godot，版本與匯出模板保持一致。現有 npm lockfile 隨舊版保留。 |
| 介面變更 | 先用 `rg` 找引用，同步消費端、測試與文件。 |
| 來源 | 參考 repo 唯讀。行為與已確認需求衝突時先釐清。 |

對照舊模擬時保留 Dictionary 的 camelCase 鍵與字串 ID，TypeScript 的雙精度數對應 GDScript `float`，LCG 用 `& 0xffffffff` 保留 32 位元行為。Variant 來源用明確型別或 `var x = …`，避免以 `:=` 推斷及循環 preload。

遊戲時間、seed、傷害、資源與作弊指令由核心模擬控制。介面負責輸入和呈現。改動按範圍補核心回歸或場景輸入驗證，依 [testing](../testing.md) 由主 agent 排程。
