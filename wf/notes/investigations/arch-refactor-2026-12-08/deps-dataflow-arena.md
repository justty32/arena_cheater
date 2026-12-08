# 圓場（arena）呼叫鏈

格式：函式@檔:行 → 呼叫 → 函式@檔:行。檔名省略 `src/`。Core 全是 `arena_engine.gd` 單一實例的方法（繼承鏈），故「檔」只表定義處。

## A. 開局（建立狀態）
1. `show_mode@Godot/main.gd:25`（`:20` 預設 arena）→ `Arena.new()`:33 → 加入樹後 `_ready@Godot/arena_view.gd:53`。
2. `_ready`:55 → `EngineScript.new(FileAccess.get_file_as_string(BALANCE_PATH))` → `_init@Core/arena_shared.gd:17` → `load_balance:38`（驗 `wf-table/1`、schema_version 2、逐列比對 `Catalog.SCHEMA`）→ `Catalog.build_cards@Core/arena_catalog.gd:208`（shared:28）→ 組 `throw_profiles`（shared:34-36）。
3. `_ready`:110 → `create_arena@Core/arena_engine.gd:11`：入場 RNG 洗 gates（:17-23）→ 7 隻 fighter（:25-37）→ state 字典（:38-43）→ `initialize_cards@Core/arena_items.gd:80`（`_shuffle_cards:29`、`draw_card:55`×initialHand、`draw_stones@arena_shared.gd:75`）。
4. `install_round@arena_view.gd:142` → `hand.bind@arena_hand.gd:65`；`_ready`:128 `match_setup.open_initial.call_deferred` → `open@Pregame/arena_match_setup.gd:32`。
5. 戰前確認：`start_requested` → `_commit@arena_match_setup.gd:85` → `_preview:59` → `create_arena`:70 → `configure_match@Core/arena_opponents.gd:13`（對手牌石各自 `initialize_cards(actor)`:40）→ `install_round`:97 → `begin_round@arena_view.gd:193` → `_toggle_active_round:197` → `toggle_arena@arena_engine.gd:47`（status→running）。

## B. 每格步進
- `advance_arena@arena_engine.gd:51`：`accumulator += elapsed*speed`（:54），每滿 `STEP=1/30`（:3）呼叫 `_step:61`。
- `_step`（:61-89）依序：`time += STEP`(:63) → `advance_items@Core/arena_throws.gd:114`(:64) → `advance_arrows@arena_combat.gd:17`(:65) → `advance_dung_damage@arena_damage.gd:42`(:66) → `trap_movement_start@arena_items.gd:363`(:68) → 每隻 `act@arena_combat.gd:63`(:71)（結算中改 `sync_stamina`＋`advance_control@arena_damage.gd:157`，:73-74）→ `separate_fighters@arena_combat.gd:132`(:77) → `advance_traps@arena_items.gd:381`(:79) → `advance_opponents@arena_opponents.gd:50`(:81) → 過濾 effects（:82，存活 1.8 秒）→ 結算中清 traps（:85）。
- `act` 內：近戰命中 `hit@arena_combat.gd:40`（弓 `fire_arrow:3`；近戰 `damage_fighter@arena_damage.gd:77`）；移動直接改 fighter x/y（:127-128）。
- NPC：`advance_opponents`:50 → `_opponent_turn:64`（複製 actor＋WORLD 鍵參考，:67-69）→ `Policy.plan@Core/arena_opponent_policy.gd:29`（→ `Tactics.assess`、`_options`、`Resources.payment/exchange`）→ `play_card@arena_items.gd:290` 或 `redraw_stones:210`（opponents:77,82）→ 抽到「謹慎思考」時 `Policy.choose_offer:7` ＋ `choose_deliberation:188`（opponents:84-87）→ RESOURCES 鍵寫回 actor（:90-93）→ `actor.lastAction`（:95）→ `arena_log`。
- 玩家出牌（輸入進核心）：`_gui_input@Godot/Field/arena_field.gd:218` → `_pointer.handle@field_pointer.gd` → `confirm_at:201` → `_submit:206` → `cast_requested.emit`:209 → `aim_at@arena_view.gd:237` → `hand.play@arena_hand.gd:173` → `validate_card_play@arena_items.gd:239`(hand:179) → `play_card:290`(hand:187) → `consume_card:169`／`begin_deliberation:173` → 依 `card.target`：`apply_health_damage`/`place_trap:353`/`_launch_item:334`（:298-326）→ `draw_stones`＋`draw_card`（:327-328）→ `reveal_upcoming_cards:61`（直覺）。成功後 `cast_committed.emit`(hand:189) → `field.notice_cast`（arena_view.gd:92，只觸發視覺）。

## C. 清算
- 傷害：`damage_fighter@arena_damage.gd:77`（招架:84-95、背擊／格擋:96-101、`hundredths` 取整:102）→ `apply_health_damage:122`（`hp` 寫入:125）。
- 死亡：`apply_health_damage`:126-132（pose=dead、erase knockback/dungDamage/rootedUntil、log「倒下了」）；狼擊殺狂熱（:138-141）；支持者擊殺獎勵 `draw_stones(state,killReward)`＋`supportKillRewardStones`（:142-146）；對手巫師獎勵（:147-155，改寫 actor 與 `state.nextId`）。
- 投擲／物品：`advance_items:114` → `_flight_contacts:70`（`swept_circle_time`@arena_shared:118，`_contact_before:59` 排序）→ `_hit_with_item:96`（→ `apply_health_damage` 或 `damage_fighter`、`apply_dung_status:27`）→ `_land_item:42`；落地可拾取 `_try_pickup:138` → `equip@arena_items.gd:18`。
- 陷阱：`advance_traps`:381 → `_trigger_trap:420`（傷害、`rootedUntil`）。箭：`advance_arrows`:17 → `damage_fighter`:32。持傷：`advance_dung_damage`:42。

## D. 結算
- `_step`:86-89：`alive>1` 且 `time<matchDuration` 則返回；否則箭、item 皆落地且無待結算持傷才 `_finish@arena_engine.gd:94`（`_compare_hp:91` 以 hp/maxHp 比例）→ 寫 `status=finished`（:95）、`winnerId`／`resultReason`（:104-110）、log。
- 結算期不可出牌：`is_resolving_arena@arena_shared.gd:115`（time≥matchDuration 或存活≤1）。
- 介面端：`_process@arena_view.gd:262` 見 finished → `hand.clear_choice`、`refresh`；`refresh`:319-322 → `TEXT.result@arena_text.gd:42`、`OpponentPanel.result_summary@opponent_panel.gd:23`。重試／下一場：`reset_round@arena_view.gd:166` → `match_setup.open`。
