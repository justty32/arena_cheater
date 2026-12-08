# Godot 架構 v2：佈局與分期

[規格本文](godot-architecture-v2.md)｜[資產庫](../README.md)

**狀態：提案，待使用者定案。** 函式級的搬移對照表、codex 任務書與基準紀錄已由細化線產出，見 [細化計畫](../plans/godot-architecture-v2/README.md)。

## 目標目錄

```text
data/
  arena-balance.json            現役數值（執行期讀）
  arena-balance-meta.json       數值來源紀錄（只有測試讀）
src/
  sim/                          純模擬，不碰節點
    common/sim_base.gd          步長、倍速表、LCG next_uint（S2 建立）
    arena/
      engine.gd                 門面與步進順序
      setup.gd  config.gd  catalog.gd  README.md
      rules/                    feedback geometry stones equipment status outcome
                                deck damage combat traps throws card_play
                                （次序即依賴方向，由低到高）
      opponents/                roster turn policy tactics candidates resources
    classic/                    grid units combat brain engine  README.md
  ui/                           Godot 節點
    main.gd
    shared/                     widgets.gd  json_store.gd
    arena/                      arena_view  arena_session  arena_hud
                                arena_controls  arena_text  card_art  compact_panels
      hand/  field/  layout/  pregame/
    classic/  input/
legacy/
  web/                          舊 TS／Vite 原型整包，凍結供對照
tests/                          GodotCore、GodotUI、parity 維持原名
tools/  scenes/  addons/  wf/   不動
```

資料夾一律小寫。`tests/` 的資料夾名不改，省下 CI 與文件的連動。

## 現有檔案去向

| 現在 | 之後 |
|------|------|
| `src/Core/arena_shared.gd` | `config`、`common/sim_base`、`rules/feedback`、`geometry`、`stones`（含 `random`）、`status`（`has_pending_dung_*`）、`outcome`（`is_resolving_arena`） |
| `src/Core/arena_damage.gd` | `rules/feedback`、`geometry`（`clamp_fighter`）、`status`、`damage`（含持傷推進） |
| `src/Core/arena_combat.gd` | `rules/combat` |
| `src/Core/arena_items.gd` | `rules/equipment`、`deck`、`stones`、`traps`、`throws`（`_launch_item`）、`card_play`（含 `redraw_stones`、`_card_fighter`） |
| `src/Core/arena_throws.gd` | `rules/throws` |
| `src/Core/arena_opponents.gd` | `opponents/roster`、`opponents/turn` |
| `src/Core/arena_opponent_*.gd` | `opponents/policy`、`tactics`、`candidates`、`resources` |
| `src/Core/arena_engine.gd` | `engine`、`setup`、`rules/outcome`、`common/sim_base`（STEP） |
| `src/Core/arena_catalog.gd` | `sim/arena/catalog.gd` |
| `src/Core/README.md` | `sim/arena/README.md`，路徑改新 |
| `src/Classic/battle_engine.gd` | `sim/classic/` 五檔，units 另收共用的亂數、事件、查找與格式化；LCG、步長、倍速表改用 common |
| `src/Classic/README.md` | `sim/classic/README.md`，路徑改新 |
| `tools/subset-ui-font.py:18` 的資料夾清單 | S2 換 `src/Core` 為 `src/sim`，S3 刪 `src/Classic`，S4 換 `src/Godot` 為 `src/ui` |
| `src/Godot/arena_view.gd` | `ui/arena/` 的 view、session、hud |
| `src/Godot/` 其餘 | `ui/` 對應資料夾，檔名不變 |
| `src/arena/data/*.json` | `data/` |
| `src/arena`、`src/game`、`src/ui`、`src/*.ts`、`tests/simulation`、`tests/e2e`、根目錄 npm／vite／tsconfig 設定 | `legacy/web/` |

## 分期

每一期是 codex 的一個 goal，結束時由主控驗證並提交一次。期與期之間不並行。

| 期 | 內容 | 主要風險 | 驗證 |
|----|------|----------|------|
| S0 | 已完成：[基準](../plans/godot-architecture-v2/baseline.md)、對照表與任務書 | 無 | 10 支 runner |
| S1 | 舊版搬到 `legacy/web/`、資料搬到 `data/`。純搬檔與改路徑 | 匯出漏收 JSON；舊工具鏈無法實跑 | 10 支 runner＋PCK |
| S2 | 建 `sim/common`；圓場核心改成規則模組，AI 改吃 `ctx`，刪 `src/Core` | 呼叫改寫量最大；循環依賴 | 10 支 runner（含 parity 22 案） |
| S3 | 經典拆五檔並改用 `sim/common` | 亂數次序 | 10 支 runner（含 parity 4 案） |
| S4 | 介面搬到 `src/ui`，拆 view、指令化、去反射、清死碼 | UI 測試路徑與節點名；倍速表改用 common 時整數變浮點（`arena_view.gd:81`），先核對字串化 | 10 支 runner＋PCK |
| S5 | code-map 重寫、README 與 CI 文件同步，併入文件 tidy | 無 | 連結檢查 |

S1 先做，是因為 `src/ui`、`src/arena` 這兩個名字現在被舊 TS 佔著。S2 排在 S4 前面，是因為核心有 103 個案例加 parity 保護，改寫最安全，也讓介面之後只面對穩定的門面。

## codex 任務書的固定條款

- 用 goal 設定完成條件，條件寫成可觀察的檔案狀態，不寫「測試全綠」。
- 不新增測試；只修因搬檔而斷的路徑與引用。
- 全程不執行 Godot；解析檢查就是主控收件後的第一次 headless 匯入，其餘驗證也由主控跑。
- 提示詞以 `/goal` 開頭，不可用 `--ephemeral`（goal 需要持久 thread；主控實測 codex-cli 0.174.0）。
- 不改 state 的鍵、亂數抽取次序、日誌文案、函式行為。
- 不 commit、不 push、不連網查資料、不碰 repo 以外。
- astra 帶隊並動核心改寫，sol 做搬檔與改路徑。

## 待使用者定案

| 題 | 建議 | 不照建議的後果 |
|----|------|----------------|
| 舊 TS 的去留 | 整包搬到 `legacy/web/` | 留在 `src/` 的話，新介面資料夾改叫 `src/view`，`src/` 仍是新舊混放 |
| parity | 本輪保留並凍結 | 退役的話少一張保護網，S2、S3 的風險明顯升高 |
| UI 測試耦合 | 本輪不改成員名、不重寫測試 | 現在就處理的話，約 276 處測試存取要改，codex 的時間會大量花在測試 |
| 驗證時機 | 每期結束由主控跑一次；清舊檔前改為先本機 commit | 照舊規矩每搬一塊就驗、清舊前先 push，會與少跑測試及本輪無 push 授權衝突 |
| aos 與部門文件 | 封存 `wf/aos` 與部門角色卡、信件格式、improvements；`wf/org` 各部門的 assets 留著 | 不封存的話，24 份以舊環境為前提的文件繼續留在維護鏈 |
| 已實作的 spec | v3-first-slice、bear-trap 暫不封存，只補封存索引的缺漏 | 現在封存 v3-first-slice 會讓核心測試失敗，除非同時改測試 |
| 超過 300 行的測試檔 | 本輪不拆 | 拆的話是純測試工作，與少寫測試相衝突 |
