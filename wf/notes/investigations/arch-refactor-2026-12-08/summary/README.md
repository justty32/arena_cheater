# 架構重設設計底稿（彙總線，2026-12-08）

[蒐集線底稿](../README.md)｜給架構設計者。本資料夾足以設計新架構；要查細節，各檔標有對應的蒐集線檔案與筆數。行號以 HEAD `3b5aac8` 為準，user.md 例外，見 [corrections](corrections.md)。本資料夾不含設計建議。

## 設計者先讀的十件事

以下行號都已開原始碼核對。

**1. 核心是 7 層 extends 鏈，對外只有一個 engine。** 鏈為 engine → opponents → throws → items → combat → damage → shared，共 1,272 行。下層呼叫上層只有 `arena_combat.gd:103` 的 `call("can_equip")` 一處。主因是各層共用 `arena_shared.gd:8-15` 的實例欄位。→ [architecture](architecture.md)

**2. 對手 AI 拿整個 engine 當參數。** 4 檔共 98 處 `engine.*`，含私有 `_position_at`（geometry:72-73）與 `_card_fighter`（:12）；測試也呼叫 `_card_fighter` 6 處（opponent_cases.gd:89 等）。

**3. 狀態是呼叫端持有的 Dictionary，核心不碰節點。** 介面直接寫核心欄位 7 處，其中 5 處是 speed（arena_view:138,203；match_setup:93；classic_view:179,204），已由 Classic README:11 列為公開用法。唯一越權寫入是 `arena_view.gd:210` 的 `resumeOnChoice`。→ [state-model](state-model.md)

**4. 兩套核心沒有共用碼，重複 15 類概念。** `distance` 同名異義：`arena_shared.gd:80` 是歐氏距離，`battle_engine.gd:317` 是切比雪夫距離。→ [classic-core-dup.json](classic-core-dup.json)

**5. 依賴全靠路徑字串。** 沒有 class_name，也沒有 uid 引用。src 81 條依賴、tests 30 處、CI 10 條（`pages.yml:65-74`）、匯出 2 行（`export_presets.cfg:8,23`）都寫死 `res://` 路徑。→ [pain-points](pain-points.md)

**6. 介面層以反射與私有存取互相綁住。** `arena_layout.gd:48-107` 以 `view.get`／`hand.get` 取 23 個成員後 reparent；`layout_gesture.gd:26-143` 讀寫 `_layout` 的私有成員。

**7. 測試阻力集中在 UI 測試。** 私有成員存取 75 處，最多是 layout_cases 26 處；view／hand 成員存取約 201 處；src 裡 `arena_field` 被引用最多（15 列）。Core 測試幾乎只走 engine API。→ [tests](tests.md)

**8. 舊 TS 仍被讀，還連帶一份 wf spec。** 執行期讀 `src/arena/data/arena-balance.json`（`arena_shared.gd:4`）。`metadata.gd` 斷言 `balance.ts` 存在（:38）、解析 schema（:50-58），並要求 meta 指向的 10 個 TS 與 `v3-first-slice.md`（60 列）存在（:167-172）。→ [legacy-ts](legacy-ts.md)

**9. parity 凍結 state 形狀，匯出靠相依閉包。** parity 要求鍵集完全相等（`run.gd:94-103`），fixture 只能用 Node 重產。匯出用 scenes 模式，main.tscn 的 preload 閉包涵蓋全部 47 檔。→ [evidence-checks](evidence-checks.md)

**10. 規矩互相衝突，部分以舊環境為前提。** refactor 要求「搬完就跑驗證」（README:19），本輪 codex 卻要少跑測試；moving-things 要求清舊前先 push（:13-14），本輪沒有 push 授權。aos、Node 鎖、`/tmp/aos` 相關條文已過時。→ [constraints](constraints.md)

## 檔案

<!-- wf-nav -->
| 題 | 檔 | 內容 |
|---|---|---|
| 1 | [architecture.md](architecture.md)、[classic-core-dup.json](classic-core-dup.json) | 分層圖、7 層鏈、AI 耦合、重複 |
| 2 | [state-model.md](state-model.md) | 持有權、頂層鍵、熱點鍵、介面寫入、signal、場景樹 |
| 3 | [pain-points.md](pain-points.md)、[pain-points.json](pain-points.json) | 17 條痛點 |
| 4 | [split-candidates.md](split-candidates.md)、[split-candidates.json](split-candidates.json) | 超過 300 行與多職責前 10 |
| 5 | [tests.md](tests.md) | runner、CI、耦合計數、parity、阻力 |
| 6 | [legacy-ts.md](legacy-ts.md)、[legacy-touchpoints.json](legacy-touchpoints.json) | 舊 TS 讀取點與搬移牽動 |
| 7 | [constraints.md](constraints.md)、[constraints-groups.json](constraints-groups.json) | 三組約束、衝突、過時條文 |
| 8 | [docs-tidy.md](docs-tidy.md)、[docs-big-md.json](docs-big-md.json) | 文件病灶 |
| 9 | [evidence-checks.md](evidence-checks.md) | 5 項補查 |
| 10 | [open-questions.md](open-questions.md)、[open-questions.json](open-questions.json) | 16 題與連動 |
| — | [corrections.md](corrections.md) | 更正蒐集線與口徑差異 |
