# code-map — 程式碼導航 index（哪個檔負責什麼）

[common/README](README.md)｜[INDEX](../../INDEX.md)

現役目標為 Godot 4.7.2 純 GDScript。主要場景預設進入七人圓場，並提供 8 × 8 經典棋盤切換。表列程式入口與分工，實跑結果由 [驗證](../testing.md) 管理。

## 領域表

<!-- wf-nav -->
| 領域 | 檔案 | 職責 |
|------|------|------|
| 主場景與模式 | [project.godot](../../../project.godot)、[main.tscn](../../../scenes/main.tscn)、[main.gd](../../../src/Godot/main.gd) | 入口、預設圓場與經典模式切換。 |
| 圓場核心 | [arena_engine.gd](../../../src/Core/arena_engine.gd)、[Core](../../../src/Core/README.md) | 開局、seed、模擬步進、清算與結算。共用狀態、卡牌、投送、戰鬥與傷害位於同目錄。 |
| 圓場呈現 | [arena_view.gd](../../../src/Godot/arena_view.gd)、[arena_hand.gd](../../../src/Godot/arena_hand.gd)、[arena_field.gd](../../../src/Godot/Field/arena_field.gd) | 場地、HUD、手牌、付款、目標輸入與視覺呈現。 |
| UI 字型 | [Arena Sans TC](../../../assets/fonts/README.md)、[共用 theme](../../../src/Godot/widgets.gd)、[子集重建工具](../../../tools/subset-ui-font.py)、[缺字 runner](../../../tests/GodotUI/font.gd) | 共用 theme 預載隨附的繁體字型。介面文字變更後重建字型子集，並停用系統字型 fallback 驗證字元覆蓋。 |
| 經典棋盤 | [battle_engine.gd](../../../src/Classic/battle_engine.gd)、[classic_view.gd](../../../src/Godot/Classic/classic_view.gd) | 雙方／四方即時戰鬥、格位、資源、投射物和棋盤操作。 |
| 數值資料 | [arena-balance.json](../../../src/arena/data/arena-balance.json)、[metadata](../../../src/arena/data/arena-balance-meta.json) | 圓場共用數值與來源記錄，Godot 匯出須涵蓋執行期 JSON。 |
| 測試與環境 | [Godot runner](../../../tests/GodotCore/run.gd)、[parity fixtures](../../../tests/parity/fixtures.json)、[PowerShell helper](../../../tools/godot-env.ps1)、[匯出預設](../../../export_presets.cfg) | 核心、對照回歸、本機 headless 排程入口與匯出設定。 |
| 舊版對照 | [src/arena](../../../src/arena/README.md)、[src/game](../../../src/game/)、[舊測試](../../../tests/README.md)、[oracle](../../../tools/parity-oracle.mjs) | 保留 TypeScript 模擬、Vite 介面、Vitest／Playwright 與對照資料產生器。 |

## 真相層與維護鏈

目前行為以程式及對應測試為準，來源需求見 [PROJECT](../../../PROJECT.md)。修改前用本表定位責任，修改後同步該領域的導航和文件。生成產物不得作為唯一依據。
