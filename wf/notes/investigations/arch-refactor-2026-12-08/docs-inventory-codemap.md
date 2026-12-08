# 題 8　code-map.md 對照實際檔案

來源 wf/workflows/common/code-map.md（HEAD 5288 bytes、29 行、領域表 14 列）。腳本 raw/t6-codemap.py：抽出表內所有 `[文字](相對路徑)` 連結（50 條，解析成 repo 路徑 50 個唯一目標），與 `git ls-files src tests tools scenes`（306 檔）比對。逐檔狀態在 [docs-codemap-gap.json](docs-codemap-gap.json)：`status` 為 `listed`（連結直指該檔）／`under-linked-dir`（所在目錄被連結）／`not-listed`；`ancestor_readme_listed` 為祖先目錄 README 若被表連結則填之。

## A. 表裡提到但不存在的路徑

**0 條**。50 個連結目標在工作區全存在（含 project.godot、export_presets.cfg、assets/fonts/README.md、PROJECT.md、wf/INDEX.md、wf/workflows/common/README.md、wf/workflows/testing.md）。表中另有反引號識別字（`cast_committed` 等）屬函式／訊號名，不是路徑，未查。

## B. 實際存在、表裡沒有的檔（`not-listed` 258、`under-linked-dir` 6；`listed` 42）

分母 306 檔含 81 個 `.uid`／`.import` 資源檔；排除後 225 檔。`not-listed` 258 檔中：.uid 資源 81、舊 TypeScript 111、測試 35（Godot）、GDScript 20、doc 9、tool 2（見 json 的 `kind`）。

**B1　現役 GDScript 未列（20 檔，kind=gdscript；其所在目錄 README 皆未被表連結，除 Core）**

- src/Core（表只連 arena_engine.gd、arena_opponent*.gd 與 Core/README.md；README 已被連結）：arena_catalog.gd 18559、arena_items.gd 16298、arena_damage.gd 8239、arena_throws.gd 6596、arena_combat.gd 6372、arena_shared.gd 5814。表文字有提「共用狀態、卡牌、投送、戰鬥與傷害位於同目錄」。
- src/Godot：arena_text.gd 5336、card_art.gd 2207、compact_panels.gd 1278、card_button.gd 822。
- src/Godot/Field（表列 arena_field、field_pointer、field_aim、field_wizards）：field_paint.gd 8833、field_effects.gd 7650、field_puppet.gd 6811、field_labels.gd 4459、field_equipment.gd 2710。
- src/Godot/Classic（表列 classic_view.gd）：classic_board.gd 6302、classic_effects.gd 5575、classic_display.gd 4169。
- src/Godot/Layout（表列 arena_layout、layout_panel、layout_store）：layout_geometry.gd 5499、layout_gesture.gd 4896（表文字有提「幾何模組」「手勢模組」，無連結）。

**B2　測試（Godot，tests/，35 檔）**：表列 tests/GodotCore/run.gd、opponent_cases.gd、tests/GodotUI/README.md、font.gd、pregame_cases.gd，以及 tests/README.md、tests/parity/fixtures.json。未列：tests/GodotCore 22 個 .gd＋coverage.json（arena、cards、classic、copy、data、effects、equipment、geometry、metadata、opponent_evaluation、opponent_evaluation_observer、opponent_strategy_{cases,replay,resources,scenarios,tactics}、parity、resource_edges、rewards_dung、snapshots、timing、trap_lifecycle）、Fixtures 4 個 json、tests/GodotUI 8 個 .gd（field_controls_cases、hand_pages_cases、input_config_cases、integration_cards、integration_controls、layout_cases、packed、run）。coverage.json 為 60610 bytes；coverage.md、tests/GodotCore/README.md 也未列。注意 `tests/README.md` 在表中的連結文字是「舊測試」（舊版對照列），但它同時是 Godot 測試導航（tests/README.md:7 另列 GodotCore／GodotUI）。pages.yml:64-74 除 `--import` 外的 10 個 runner script 中，表直接列 4 個（GodotCore/run.gd、opponent_cases、pregame_cases、font）；GodotUI/run.gd 只經 README 連結。

**B3　tools／doc**：tools/GODOT-TOOLS.md、tools/godot-mcp.ps1、tools/check-tracked-size.ps1；src/Classic/README.md、src/ui/README.md、src/ui/effects/README.md、src/ui/styles/README.md、tests/GodotCore/README.md、tests/GodotCore/coverage.md。表列的 tools：godot-env.ps1、parity-oracle.mjs、subset-ui-font.py。

**B4　舊 TypeScript（表只列 src/arena/README.md、src/arena/data/*.json、src/game/ 目錄）**：src/arena 子目錄 items 4、scene 7、shared 9、sim 5、ui 17、根 4；src/ui 9＋effects 4＋styles 5；src 根 2；tests/simulation 33、tests/e2e 12。`src/game/` 6 個 .ts 屬 `under-linked-dir`（表以目錄連結）。

**B5　scenes／addons／assets**：scenes/ 僅 main.tscn，已列。addons/godot_mcp、assets/ 不在本題比對範圍（assets/fonts/README.md 已列）。

## 沒查到的

- 表內的行為敘述（例如「手勢模組處理拖曳、調整尺寸及停靠」）是否與程式一致，未逐句核對。
- `src/Godot/**` 內有無 `class_name` 重名或舊檔被改名未更新：未查。
