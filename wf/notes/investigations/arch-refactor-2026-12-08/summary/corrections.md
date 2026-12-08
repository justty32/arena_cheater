# 對蒐集線的更正與數字差異

[README](README.md)｜蒐集線原檔未改，更正只記在這裡。

## 影響設計判斷的

**1. meta 的檔案引用數**
`../legacy.md` §4 寫「meta 引用 11 個 src/arena TS 檔」。實際是 10 個 TS（141 列）加 1 份 wf spec `v3-first-slice.md`（60 列）。蒐集線沒有點出這份 spec 與核心測試的耦合。

**2. 子資料夾腳本的匯出**
蒐集線列為缺證據。實際靠 scenes 模式的相依閉包帶入，見 [evidence-checks](evidence-checks.md) 9.1。

**3. 介面寫 state 的處數**
`../README.md` 寫「7 處」，卻列出 8 個行號。其中 `arena_view.gd:143` 只是換參考。正確說法是欄位寫入 7 處加 1 處換參考。這 7 處中 5 處是 speed，是 Classic README 文件化的用法，蒐集線沒有分出指令性質與越權。

**4. arena_hand 的 stones**
蒐集線列為缺證據。實際與核心陣列不是同一參考（9.2）。

**5. 跨層呼叫**
蒐集線只記到 `call("can_equip")`。我掃過全鏈，確認它是唯一的上呼；另有 damage:147-155 在資料面跨層。

## 數字口徑

**6. 超過 8192 B 的 md**
蒐集線三處數字：files-inventory 24 檔，多算封存 1 檔與第三方 7 檔；docs-inventory 16 檔，口徑與我相同；constraints 14 檔，只算 wf。三處都沒有提到工作區的 user.md 已達 10,259 B。

**7.「44 支腳本」**
指 font.gd 掃描的 src 檔數，不是 GodotUI 的檔數（9.4）。

**8. status 寫入行號**
gd-cards-core.md 記 `items:184`，應為 185。

## 行號基準

**9. user.md 行號**
`../constraints.json` 與 `../constraints.md` 引用的 user.md 行號是工作區版本（102 行）。蒐集線 README 稱行號以 HEAD（78 行）為準，兩者不一致。例如 HEAD:38 是「## 對手巫師 AI 完善」。

**10. common/README.md 行號**
constraints.md 寫 :19 是封存路徑、:20 是「測試在哪」欄。實際分別是 :20 與 :17。

## 小差異

**11. WORKFLOWS.md 連結表**
依 data-files.md，三個頂層路由器整檔免標。docs-inventory 說「需傳 --exempt-file」，不算違規。

**12. AI 對 engine 的引用面**
完整數字是 98 處、20 種成員，含 `engine.STEP`。

**13. check-tracked-size 的查證範圍**
補查涵蓋全部追蹤檔、hooks 與 hooksPath，結論仍是 0 個呼叫者。
