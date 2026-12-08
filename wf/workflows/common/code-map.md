# code-map — 程式碼導航 index（哪個檔負責什麼）

[common/README](README.md)｜[INDEX](../../INDEX.md)

現役目標為 Godot 4.7.2 純 GDScript。主要場景預設進入七人圓場，並提供 8 × 8 經典棋盤切換。表列程式入口與分工，實跑結果由 [驗證](../testing.md) 管理。

## 領域表

<!-- wf-nav -->
| 領域 | 檔案 | 職責 |
|------|------|------|
| 主場景與模式 | [project.godot](../../../project.godot)、[main.tscn](../../../scenes/main.tscn)、[main.gd](../../../src/Godot/main.gd) | 入口、預設圓場與經典模式切換。 |
| 圓場核心 | [arena_engine.gd](../../../src/Core/arena_engine.gd)、[Core](../../../src/Core/README.md) | 開局、seed、模擬步進、清算與結算。共用狀態、卡牌、投送、戰鬥與傷害位於同目錄。 |
| 對手巫師與戰前準備 | [arena_opponents.gd](../../../src/Core/arena_opponents.gd)、[arena_opponent_policy.gd](../../../src/Core/arena_opponent_policy.gd)、[arena_match_setup.gd](../../../src/Godot/Pregame/arena_match_setup.gd)、[pregame_panel.gd](../../../src/Godot/Pregame/pregame_panel.gd)、[opponent_panel.gd](../../../src/Godot/Pregame/opponent_panel.gd) | 本場配置、獨立牌石與固定步進 AI；戰前草稿與確認、取消及重試；對手狀態與賭客結果。驗證入口為 [對手核心案例](../../../tests/GodotCore/opponent_cases.gd) 與 [戰前介面案例](../../../tests/GodotUI/pregame_cases.gd)。 |
| 對手策略評估 | [arena_opponent_tactics.gd](../../../src/Core/arena_opponent_tactics.gd)、[arena_opponent_geometry.gd](../../../src/Core/arena_opponent_geometry.gd)、[arena_opponent_resources.gd](../../../src/Core/arena_opponent_resources.gd) | Tactics 評估公開威脅與卡牌效果，Geometry 產生有限的區域、投送與陷阱候選，Resources 選擇保色付款與換石。Policy 整合出牌、換石、等待及謹慎思考；只用公開戰況、自身牌石及已揭示的牌。 |
| 圓場介面與手牌 | [arena_view.gd](../../../src/Godot/arena_view.gd)、[arena_hand.gd](../../../src/Godot/arena_hand.gd)、[hand_cards.gd](../../../src/Godot/hand_cards.gd)、[hand_resources.gd](../../../src/Godot/hand_resources.gd) | 組裝場景與 HUD、管理四槽手牌分頁及付款與換石、呈現石盤及資源摘要。 |
| 圓場輸入 | [arena_controls.gd](../../../src/Godot/arena_controls.gd)、[input_config.gd](../../../src/Godot/Input/input_config.gd)、[settings_panel.gd](../../../src/Godot/Input/settings_panel.gd) | 命名動作、情境路由、改鍵衝突、操作設定及本機保存。 |
| 場地視角與瞄準 | [arena_field.gd](../../../src/Godot/Field/arena_field.gd)、[field_pointer.gd](../../../src/Godot/Field/field_pointer.gd)、[field_aim.gd](../../../src/Godot/Field/field_aim.gd) | 投影與縮放、點選和平移手勢、觸控目標保存、施法預覽與驗證。 |
| 場邊巫師繪圖 | [field_wizards.gd](../../../src/Godot/Field/field_wizards.gd) | 以場地投影繪製玩家與 NPC 巫師、支持標籤、出手亮起與退出灰化。玩家成功出牌後，手牌的 `cast_committed` 經圓場視圖接到 Field，只觸發視覺。NPC 亮起讀取既有行動紀錄。 |
| 介面布局 | [arena_layout.gd](../../../src/Godot/Layout/arena_layout.gd)、[layout_panel.gd](../../../src/Godot/Layout/layout_panel.gd)、[layout_store.gd](../../../src/Godot/Layout/layout_store.gd) | 組裝面板與模組，管理折疊、比例與保存。幾何模組負責浮動位置、停靠排列與場地可用空間，手勢模組處理拖曳、調整尺寸及停靠。 |
| UI 字型 | [Arena Sans TC](../../../assets/fonts/README.md)、[共用 theme](../../../src/Godot/widgets.gd)、[子集重建工具](../../../tools/subset-ui-font.py)、[缺字 runner](../../../tests/GodotUI/font.gd) | 共用 theme 預載隨附的繁體字型。介面文字變更後重建字型子集，並停用系統字型 fallback 驗證字元覆蓋。 |
| 經典棋盤 | [battle_engine.gd](../../../src/Classic/battle_engine.gd)、[classic_view.gd](../../../src/Godot/Classic/classic_view.gd) | 雙方／四方即時戰鬥、格位、資源、投射物和棋盤操作。 |
| 數值資料 | [arena-balance.json](../../../data/arena-balance.json)、[metadata](../../../data/arena-balance-meta.json) | 圓場共用數值與來源記錄，Godot 匯出須涵蓋執行期 JSON。 |
| 測試與環境 | [核心 runner](../../../tests/GodotCore/run.gd)、[Godot UI runners](../../../tests/GodotUI/README.md)、[parity fixtures](../../../tests/parity/fixtures.json)、[PowerShell helper](../../../tools/godot-env.ps1)、[匯出預設](../../../export_presets.cfg) | 核心、對照回歸、介面切片與整合測試、本機 headless 排程及匯出設定。 |
| 舊版對照 | [legacy/web/src/arena](../../../legacy/web/src/arena/README.md)、[legacy/web/src/game](../../../legacy/web/src/game/)、[舊測試](../../../tests/README.md)、[oracle](../../../tools/parity-oracle.mjs) | 保留 TypeScript 模擬、Vite 介面、Vitest／Playwright 與對照資料產生器。 |

## 真相層與維護鏈

目前行為以程式及對應測試為準，來源需求見 [PROJECT](../../../PROJECT.md)。修改前用本表定位責任，修改後同步該領域的導航和文件。生成產物不得作為唯一依據。
