# 經典（classic）呼叫鏈與介面每幀驅動

檔名省略 `src/`。核心 `Classic/battle_engine.gd`（以下簡稱 BE），介面 `Godot/Classic/classic_view.gd`（CV）、`classic_board.gd`（CB）、`classic_display.gd`、`classic_effects.gd`。

## A. 開局
1. `main.gd:20` `show_mode("classic" if "--classic" in OS.get_cmdline_user_args() else "arena")`；或按 `ModeSwitch`（main.gd:19）→ `_switch:22` → `show_mode:25` → `_mount_classic("duel",73021,1.0)`:30（亦被 CV 的 `mode_requested` 連到，main.gd:56）。
2. `_mount_classic@main.gd:45`：`Classic.new()`(:53) → `view.configure(mode,seed,speed)`(:55，CV:42 只存參數) → 加入樹 → `_ready@CV:48` → `_build_ui:59` → `_new_battle:177`(:55)。
3. `_new_battle`:178 `_engine.create_battle(_mode,_seed)` → `create_battle@BE:41`（seed 正規化:42-44；`create_units:154`；`add_event:144` 寫開場訊息:51）；:179 `_state.speed = speed`（介面直接寫）；:181-184 選預設單位。

## B. 每格步進
- 介面驅動（見 D）：`_process@CV:156` → `advance_battle@BE:67`（`accumulator += real*speed`:70；每滿 `STEP=1/30`(BE:8) 呼叫 `_step_battle:115`）。
- `_step_battle`（BE:115-132）：`_check_outcome:95` → `elapsed` 取整步進(:118) → `advance_projectiles:300`(:119) → 影響力回復(:120) → 每個活著的單位：回魔／耐力(:124-125)、`action.remaining` 遞減，到 0 呼叫 `finish_action:223`(:129)；閒置則 `choose_action:181`(:131) → 結尾再 `_check_outcome`(:132)。
- `choose_action`：隨機偏移 `random:139`、排序候選、`can_reach_target:334`（`has_line_of_sight:321`）→ 設定 attack／cast／power，否則 `next_step:338`（8 向 BFS）並**立刻改 unit.x/y**（BE:217-218）。

## C. 清算
- `finish_action`:223 → `roll_damage:243` → guard 近戰 `apply_damage:249`，其他職業 `launch_projectile:276`（寫入 `state.projectiles`:287）。
- 投射物抵達：`advance_projectiles`:300-314 → `apply_damage`（扣 hp、`hitUntil`、寫 event:266；hp≤0 清 action 並寫 death event:271-273）。
- 介入：按鈕 `_use_cheat@CV:213` → `use_cheat@BE:76`（回復 hp／stamina、扣 `influence`、`cheatCount`:85-86、寫 event）。

## D. 結算
- `_check_outcome@BE:95-112`：只剩一隊且無飛行物，或 `elapsed ≥ MAX_BATTLE_SECONDS(180)` → `status=finished`、`winner`、清 projectiles、unit.action 重設、結果 event。
- 介面：`_refresh@CV:220`（:225-227 顯示結果 `Display.result_title`@classic_display.gd:24）；再戰 `_toggle:191` 見 finished → `_reset:198`（`_seed += 1`，`_new_battle`）。切模式 `_request_mode:172` → `mode_requested.emit(mode,_seed+1,speed)` → `main.gd _mount_classic`。

## 介面每幀驅動核心（兩套）
| 項目 | 圓場 | 經典 |
|---|---|---|
| 步進呼叫者 | `arena_view.gd:_process:257` → `engine.advance_arena(state,minf(delta,0.1))`:261 | `classic_view.gd:_process:156` → `_engine.advance_battle(_state,minf(delta,0.1))`:160 |
| 頻率 | 每個渲染幀；`project.godot` `run/max_fps=30`（約 30 次／秒）；`set_process(running and not pregame_open)`（arena_view `refresh` 內）；每幀可消化 ≤0.1 秒×speed 的 1/30 步 | 同；`set_process(_state.status=="running")`（CV:221） |
| 暫停條件 | `pregame_open()` 時 `_process` 直接返回(:258) | `not is_visible_in_tree()` 返回(:157) |
| 失焦 | `main.gd:_notification:61` → `view.pause_on_focus_loss`（`has_method` 檢查，arena_view:206）；暫停同時寫 `pendingDeliberation.resumeOnChoice=false`(:210) | `CV:_notification:165-169`（失焦或不可見且 running 時 `_toggle`） |
| 輸入進核心 | 滑鼠／觸控：`arena_field.gd:_gui_input:218` → `cast_requested` → `arena_view.aim_at:237` → `hand.play`；鍵盤：`arena_view._input:249` → `controls.capture`、`_unhandled_input:253` → `controls.handle`（`arena_controls.gd:73-121`）→ `toggle_battle`／`set_speed`／`hand.*`；按鈕經 `UI.button`(widgets.gd:13) 的 `pressed.connect`。**全 src 無 `Input.` 與 `InputMap` 使用** | 只用 Button.pressed：`_toggle`、`_set_speed`、`_reset`、`_use_cheat`、`_select_unit`（CB:60 `unit_selected`） |
| 繪製 | `refresh@arena_view.gd:279`（`_process` 內每 0.1 秒一次，:268-271）與 `field.present`(:267) 每幀 | `_refresh@CV:220` 僅在 `elapsed` 變動或非 running 時(:161) → `_board.present@CB:38` |
