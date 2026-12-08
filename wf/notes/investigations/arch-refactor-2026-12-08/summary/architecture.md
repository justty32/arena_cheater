# 1. 現況架構

[README](README.md)｜行數取 `git show HEAD:<檔> | wc -l`。

## 模組分層

實線＝靜態 `preload`／`extends`，共 81 條（`../deps-edges.json`）；虛線＝執行期讀檔或反呼。

```mermaid
flowchart TB
  subgraph UI["src/Godot 34 檔 4,834 行"]
    main["main.gd 64：模式切換"]
    root["根 11 檔 1,169：arena_view 328、arena_hand 293、arena_controls、widgets…"]
    sub["Field 9/1,336、Layout 5/780、Input 2/556、Pregame 3/301"]
    cview["Classic 4/692"]
  end
  subgraph CORE["src/Core 12 檔 2,005 行"]
    eng["engine 111：建局、步進順序、結算"]
    opp["opponents 96：組局、NPC 排程"]
    thr["throws 157：投送飛行、落地、拾取"]
    itm["items 430：裝備、牌庫、付款、出牌、陷阱"]
    cmb["combat 150：箭、近戰、act 68 行"]
    dmg["damage 185：日誌、持傷、受傷、獎勵"]
    shr["shared 143：載 balance、LCG、幾何"]
    cat["catalog 228：SCHEMA＋18 卡"]
    ai["AI 4 檔 505"]
  end
  be["src/Classic/battle_engine.gd 371"]
  data[("src/arena/data/arena-balance.json")]
  main --> root --> sub
  main --> cview --> be
  root --> eng --> opp --> thr --> itm --> cmb --> dmg --> shr --> cat
  opp --> ai
  ai -.engine.* 含私有.-> eng
  cmb -.call can_equip.-> itm
  shr -.FileAccess.-> data
  root -.FileAccess.-> data
```

測試在 tests/GodotCore（24 支，4,816 行）與 tests/GodotUI（10 支，2,153 行）。tools/ 有 6 檔，舊 TS 見 [legacy-ts](legacy-ts.md)。Core 與 Classic 對節點、`Input`、`get_tree` 都是 0 命中；全 src 沒有 `class_name`、`uid://`、`load(`。

## 7 層繼承鏈為什麼是繼承

鏈為 engine → opponents → throws → items → combat → damage → shared → RefCounted，7 檔合計 1,272 行，各檔 :1 以路徑 extends。從碼看得出四個原因：

1. **共用實例欄位**：`balance`、`cards` 等 8 個欄位只在 `arena_shared.gd:8-15` 宣告，由 `_init`（:17-36）填一次；各層直接讀，免傳參。
2. **單一物件 API**：介面、測試與 parity 重播都經同一個 `engine`（`src/Core/README.md:3-9`、`parity.gd:35-62`）。
3. **對應舊 TS 模組**：meta 的 source_path 指向 engine.ts、engine-combat.ts、engine-damage.ts 等，與各層大致對應。
4. **層次幾乎單向**：腳本掃全部呼叫，下層呼叫上層只有 `arena_combat.gd:103` 的 `call("can_equip")` 一處（定義在子類 `arena_items.gd:10`）。另有資料面跨層：`arena_damage.gd:147-155` 直接改 `state.opponents`。

## 對手 AI 四檔與 engine 的耦合

四檔皆 static，首參 `engine` 無型別。`arena_opponents.gd:70,86` 把 `self` 傳給 Policy。四檔共引用 `engine.*` 98 處、20 種成員：

- **欄位**：`balance` 47、`throw_profiles` 5、`cards` 5、`throw_origin` 3。
- **方法**：`distance` 13、`can_equip`、`attack_damage`、`swept_circle_time` 各 3，其餘 8 種。
- **常數**：`STEP`，定義在頂層 engine。
- **私有**：`_position_at`（geometry:72-73）與 `_card_fighter`（geometry:12）。

AI 只做唯讀規劃，提交由 `arena_opponents.gd:77,82,87` 執行。NPC 回合以 `actor.duplicate(true)` 為 session，掛上 WORLD 9 鍵的參考（:67-69），結束後寫回 RESOURCES 9 鍵（:90-92）。

## 重複

Classic 與 Core 互不引用，重複 15 類概念，逐條出處見 [classic-core-dup.json](classic-core-dup.json)，我抽查 STEP、LCG、seed 三條相符。Core 內部也有重複：

- seed 正規化：`arena_opponents.gd:27`
- Fisher-Yates 洗牌：`arena_engine.gd:19-23`、`arena_items.gd:29-34`
- 攻擊距離公式：combat:113、tactics:9-17、geometry:18-19
- 付款選石：`find_payment`（items:95）、`payment`（resources:52）
- 1e-9 字面值：6 處
