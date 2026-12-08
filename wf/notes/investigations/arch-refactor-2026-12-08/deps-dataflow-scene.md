# 場景樹、project.godot、uid／import／tres

## scenes/main.tscn（15 行，`git show HEAD:` 量）
- 標頭 `[gd_scene load_steps=2 format=3]`，**無 scene 自身 uid**；`scenes/main.tscn.uid` 不存在於 `git ls-files`。
- `[ext_resource type="Script" path="res://src/Godot/main.gd" id="1"]`（無 uid 屬性，以 path 引用）。
- 唯一節點：`[node name="Main" type="MarginContainer"]`，`anchors_preset=15`、anchor_right／bottom=1.0、grow_horizontal／vertical=2，`theme_override_constants` margin_left／right=12、top／bottom=8，`script = ExtResource("1")`（:15）。無子節點、無 signal 連線、無 sub_resource。
- 其餘 UI 全在執行期由程式建立（`main.gd:_ready:12`）：`Main`（`main.gd`）> `Workspace`(VBoxContainer，UI.add 命名) > `Header`(HBox)［`Title` Label、`ModeSwitch` Button］＋內容：圓場為 `Arena`（`arena_view.gd` Control，main.gd:33-37）；經典為 `ClassicScroll`(ScrollContainer) > `Classic`（`classic_view.gd`，main.gd:47-58）。
- 圓場執行期子節點（arena_view.gd `_ready:53-125`）：`Page` > `Workspace`(BoxContainer) > `Stage`［Clock、SupportSummary、SupportHealth、FieldPanel > ArenaField(+`Result` PanelContainer 由 arena_controls.gd:123 建)、Controls、Speeds、Delivery、HandPanel > Layout > Feedback/Hand］與 `Sidebar`［Roster、Inspector、BattleLog、OpponentDetails］；另加到 `Arena` 下：`ArenaLayout`(arena_layout.gd:40)、設定 `Window`（settings_panel）、`Pregame` Window（pregame_panel.gd:26）、`arena_match_setup`(Node)。`arena_view.gd:54` 設 `gui_embed_subwindows = true`。

## project.godot（46 行，全部設定）
- `config_version=5`。`[application]`：`config/name="詐賭競技場"`、`run/main_scene="res://scenes/main.tscn"`、`config/features=("4.7","GL Compatibility")`、`run/max_fps=30`。
- `[autoload]`：`MCPRuntimeProbe="*res://addons/godot_mcp/runtime/mcp_runtime_probe.gd"`（單例）。
- `[debug]`：`file_logging/enable_file_logging.pc=false`、`file_logging/log_path="res://.tools/godot/logs/arena.log"`。
- `[display]`：`window/size/viewport_width=1200`、`viewport_height=820`、`window_width_override=1120`、`window_height_override=800`。無 stretch 設定。
- `[editor_plugins]`：`enabled=("res://addons/godot_mcp/plugin.cfg")`。
- `[physics]`：`common/physics_ticks_per_second=30`。
- `[rendering]`：`renderer/rendering_method="gl_compatibility"`、`renderer/rendering_method.mobile="gl_compatibility"`、`environment/defaults/default_clear_color=Color(0.056, 0.078, 0.086, 1)`。
- **無 `[input]` 段**（沒有 InputMap 動作）；鍵位由 `src/Godot/Input/input_config.gd` 自管並存 `user://arena-input.json`（input_config.gd:7）。無 `[layer_names]`、`[gui]`、`[internationalization]`。

## 版控中的 uid／import／tres（`git ls-files`）
- `*.tres`：**0 個**。`*.tscn`：2 個（`scenes/main.tscn`、`addons/godot_mcp/ui/mcp_panel_native.tscn`）。
- `*.uid` 共 123：`src` 47（與 47 個 .gd 一一對應：Classic 1、Core 12、Godot 34）、`tests` 34（GodotCore 24、GodotUI 10，與 34 個 .gd 對應）、`addons/godot_mcp` 42。每檔 1 行，例 `src/Godot/main.gd.uid` = `uid://c8adly7cossmf`。
- `*.import` 共 5：`addons/godot_mcp/icon.png.import`、`icon.svg.import`、`translations/mcp_panel.csv.import`、`translations/tool_descriptions.csv.import`、`assets/fonts/arena-sans-tc.ttf.import`（40／43／3／3／36 行）。
- 匯出規則提到 `*.gd.uid` 一併納入（export_presets.cfg include_filter）。`.godot/` 在 `.gitignore:35`，`exports/`:38，`/.tools/`:27。
- 腳本互相以路徑字串引用（`res://src/...`），**未使用 uid:// 引用**（grep `uid://` 於 src／scenes 的 .gd／.tscn：0 命中，僅 `.uid` 檔本身含）。
