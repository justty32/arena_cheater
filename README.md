# arena_cheater

奇幻自動戰鬥遊戲，現役專案採 Godot 4.7.2 與 GDScript。七名獸人鬥士在圓形競技場混戰，玩家從場邊施法、布置陷阱或投送裝備，幫助支持的鬥士獲勝。

## 本機入口

用標準版 Godot 4.7.2 匯入根目錄的 [project.godot](project.godot)。主場景是 [scenes/main.tscn](scenes/main.tscn)，預設進入圓場，可按「經典棋盤」切換到 8 × 8 雙方／四方戰鬥。

圓場保留 V2 五色石、18 種卡各兩張及 V3 戰鬥規則作為移植驗收基準。V3 數值仍為暫定。遊戲規則見 [圓場原型](docs/combat-prototype.md) 與 [經典原型](docs/classic-prototype.md)。

進入圓場先在「戰前準備」選支持鬥士、seed、對手人數與難度。預設 3 名 AI 對手，可調 0–6 名。AI 各自持有獨立牌石，沿用玩家的卡牌資源規則。對手支持的鬥士陣亡後，該對手停止介入。「對手巫師」模組可查看其支持對象、資源數量與最近行動，結算會標示勝出的賭客。重開、重試和下一場都須再經戰前確認，取消保留原局。 [操作與規則](docs/combat-prototype.md#試玩操作)

## 開發與發布狀態

對手巫師與戰前介面已接入，本機驗收進行中，正式站發布狀態待主控更新。巫師職業能力與養成仍待後續。

Godot／GDScript 移植已完成本機 headless 驗證。主線通過核心 103 案（含舊版 parity）與 UI 121 項檢查。乾淨無 Node 副本也通過匯入和當時的 UI 117 項檢查。最新 Windows PCK 在無原始碼目錄通過圓場與經典模式從按下開始到結算的驗證。指令見 [開發環境](wf/workflows/dev-env.md)，日誌與驗收範圍見 [驗證](wf/workflows/testing.md)。

舊 TypeScript／Vite 程式與測試保留供對照。先前的 Godot 字型修正版（`bc4e980`）已發布至 GitHub Pages。Windows 原生 Chrome headless 載入與啟動通過，主線從主遊戲截圖確認中文可讀。完整瀏覽器操作、實機及 Windows EXE 驗收尚未完成。 [部署紀錄](https://github.com/justty32/arena_cheater/actions/runs/47963012654)

## 專案文件

- [PROJECT.md](PROJECT.md) 保留原始需求及現況。
- [專案導航](wf/INDEX.md) 連到工作流與規格。
- [程式碼導航](wf/workflows/common/code-map.md) 列出現役入口與對照來源。
- [規劃入口](wf/org/design/assets/README.md) 收錄玩法與分期計畫。
