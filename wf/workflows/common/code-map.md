# code-map — 程式碼導航 index（哪個檔負責什麼）

[common/README](README.md)｜[INDEX](../../INDEX.md)

現役為 Godot 4.7.2 純 GDScript。主場景預設進入七人圓場，可切到 8 × 8 經典棋盤。架構依 [架構 v2 規格](../../org/design/assets/specs/godot-architecture-v2.md)；實跑結果由 [testing](../testing.md) 管理。

## 分層與依賴

模擬（`src/sim`）不碰節點，介面（`src/ui`）只經兩個 engine 門面操作狀態。完整圖與理由見[規格的分層與依賴規則](../../org/design/assets/specs/godot-architecture-v2.md#分層與依賴規則)。

| 層 | 可以依賴 | 不可以 |
|---|---|---|
| `src/ui` | 兩個 engine 門面、`ui/shared` | 規則模組內部；寫 state 欄位 |
| `sim/arena/engine` | rules、opponents、config | ui |
| `sim/arena/opponents` | rules、config | engine、ui |
| `sim/arena/rules` | 排在自己下面的 rules、config、common | engine、opponents、ui、節點 |
| `sim/classic` | common | arena、ui、節點 |
| `sim/common` | 無 | 其他一切 |

## 逐檔職責

`src/` 下每支現役 `.gd` 一列（層、路徑、一句職責）已抽到 [code-map-files.json](code-map-files.json)（64 列）。欄位：`layer` 所在層、`file_path` 相對本檔的連結、`role` 職責。統計：sim/common 1、sim/arena 4、rules 12、opponents 6、sim/classic 5、ui 36（含 S4b 新增的 `arena_session.gd`、`arena_hud.gd`）。

## 領域表

<!-- wf-nav -->
| 領域 | 位置 | 說明 |
|------|------|------|
| 入口 | [project.godot](../../../project.godot)、[main.tscn](../../../scenes/main.tscn)、[main.gd](../../../src/ui/main.gd) | 啟動、預設圓場與經典模式切換。 |
| 數值資料 | [arena-balance.json](../../../data/arena-balance.json)、[metadata](../../../data/arena-balance-meta.json) | 圓場執行期數值與來源記錄，由 `sim/arena/config.gd` 載入；Godot 匯出須涵蓋。 |
| 共用模擬 | `src/sim/common/` | 兩模式共用的 LCG。 |
| 圓場模擬 | `src/sim/arena/`、[契約 README](../../../src/sim/arena/README.md) | `engine.gd` 是唯一門面；`config`／`catalog`／`setup` 管數值與開局。 |
| 圓場規則 | `src/sim/arena/rules/` | 12 個 static 規則模組：石、牌庫、出牌、幾何、投送、陷阱、戰鬥、傷害、狀態、裝備、回饋、結算。 |
| 對手 AI | `src/sim/arena/opponents/` | roster、turn 管組局與排程；policy、tactics、candidates、resources 只讀公開戰況與自身牌石做決策。 |
| 經典模擬 | `src/sim/classic/`、[API README](../../../src/sim/classic/README.md) | engine 門面＋units、brain、combat、grid。 |
| 介面根 | `src/ui/`、`src/ui/shared/` | 主場景與共用元件／theme。 |
| 圓場介面 | `src/ui/arena/` 與 `hand/`、`field/`、`layout/`、`pregame/` | 畫面組裝、對局流程與 HUD；手牌付款；場地投影、瞄準與繪圖；可移動面板；戰前設定與對手資訊。 |
| 輸入 | `src/ui/input/` | 命名動作、改鍵與操作設定。 |
| 經典介面 | `src/ui/classic/` | 經典棋盤畫面、繪製與特效。 |
| UI 字型 | [Arena Sans TC](../../../assets/fonts/README.md)、[子集重建工具](../../../tools/subset-ui-font.py) | 共用 theme 預載隨附字型；介面文字變更後重建子集。 |

## 測試

導航見 [tests/README](../../../tests/README.md)。CI 跑的 10 支 runner（清單以 [pages.yml](../../../.github/workflows/pages.yml) 為準）：

<!-- wf-nav -->
- GodotCore：[run.gd](../../../tests/GodotCore/run.gd)（核心、經典、回歸與 parity）、[opponent_cases.gd](../../../tests/GodotCore/opponent_cases.gd)、[opponent_strategy_cases.gd](../../../tests/GodotCore/opponent_strategy_cases.gd)。其餘 `.gd` 是 run.gd 載入的案例分檔；範圍見 [舊案例對照](../../../tests/GodotCore/coverage.md)，固定資料在 `tests/GodotCore/Fixtures/`。
- GodotUI：[run.gd](../../../tests/GodotUI/run.gd)、[pregame_cases.gd](../../../tests/GodotUI/pregame_cases.gd)、[input_config_cases.gd](../../../tests/GodotUI/input_config_cases.gd)、[field_controls_cases.gd](../../../tests/GodotUI/field_controls_cases.gd)、[hand_pages_cases.gd](../../../tests/GodotUI/hand_pages_cases.gd)、[layout_cases.gd](../../../tests/GodotUI/layout_cases.gd)、[font.gd](../../../tests/GodotUI/font.gd)（缺字）。範圍見 [GodotUI README](../../../tests/GodotUI/README.md)。
- parity：[fixtures.json](../../../tests/parity/fixtures.json)，由 [parity-oracle.mjs](../../../tools/parity-oracle.mjs) 從舊版產生。

## 工具與匯出

<!-- wf-nav -->
- [godot-env.ps1](../../../tools/godot-env.ps1)：本機 headless 執行（單一工作鎖、逾時、快取導向 `.tools/`），用法見 [dev-env](../dev-env.md)。
- [godot-mcp.ps1](../../../tools/godot-mcp.ps1) 與 [GODOT-TOOLS.md](../../../tools/GODOT-TOOLS.md)：Native MCP 與專案內 skills。
- [check-tracked-size.ps1](../../../tools/check-tracked-size.ps1)：commit 前檢查追蹤檔不超過 1,000,000 bytes。
- [subset-ui-font.py](../../../tools/subset-ui-font.py)：重建 UI 字型子集。
- [export_presets.cfg](../../../export_presets.cfg)：Windows Desktop 與 Web 匯出設定。

## 舊版對照

`legacy/web/` 是凍結的 TypeScript／Vite 原型與 Vitest／Playwright 案例，只供行為與資料對照（[圓場模擬](../../../legacy/web/src/arena/README.md)）。

## 真相層與維護鏈

行為以程式及對應測試為準，來源需求見 [PROJECT](../../../PROJECT.md)。修改前用本檔與 json 定位責任；新增、搬移或刪除 `src/**/*.gd` 時同步更新 [code-map-files.json](code-map-files.json) 與上表。
