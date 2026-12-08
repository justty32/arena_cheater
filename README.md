# arena_cheater

奇幻自動戰鬥遊戲，現役專案採 Godot 4.7.2 與 GDScript。七名獸人鬥士在圓形競技場混戰，玩家從場邊施法、布置陷阱或投送裝備，幫助支持的鬥士獲勝。

## 本機入口

用標準版 Godot 4.7.2 匯入根目錄的 [project.godot](project.godot)。主場景是 [scenes/main.tscn](scenes/main.tscn)，預設進入圓場，可按「經典棋盤」切換到 8 × 8 雙方／四方戰鬥。

圓場保留 V2 五色石、18 種卡各兩張及 V3 戰鬥規則作為移植驗收基準。V3 數值仍為暫定。遊戲規則見 [圓場原型](docs/combat-prototype.md) 與 [經典原型](docs/classic-prototype.md)。

## 開發與發布狀態

Godot／GDScript 移植已完成本機 headless 驗證。主線通過核心 103 案（含舊版 parity）與 UI 121 項檢查。乾淨無 Node 副本也通過匯入和當時的 UI 117 項檢查。最新 Windows PCK 在無原始碼目錄通過圓場與經典模式從按下開始到結算的驗證。指令見 [開發環境](wf/workflows/dev-env.md)，日誌與驗收範圍見 [驗證](wf/workflows/testing.md)。

舊 TypeScript／Vite 程式與測試保留供對照。[GitHub Pages](https://justty32.github.io/arena_cheater/) 已部署 Godot 版（`b558386`），Chromium headless 載入與 canvas 啟動通過。截圖顯示中文字為方框，字型修復與重部署進行中。完整瀏覽器操作、實機及 Windows EXE 驗收尚未完成。 [部署紀錄](https://github.com/justty32/arena_cheater/actions/runs/47962178531)

## 專案文件

- [PROJECT.md](PROJECT.md) 保留原始需求及現況。
- [專案導航](wf/INDEX.md) 連到工作流與規格。
- [程式碼導航](wf/workflows/common/code-map.md) 列出現役入口與對照來源。
- [規劃入口](wf/org/design/assets/README.md) 收錄玩法與分期計畫。
