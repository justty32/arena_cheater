# 風險與建議修改規格

[入口](README.md)｜風險表 [risks.json](risks.json)（13 列）｜規格修改建議 [spec-changes.json](spec-changes.json)（11 列）

## 風險

risks.json 的欄位：`class`（執行期、解析、匯出、行為、工具、行數）、`phase`（S2／S3）、`risk`、`where`（行號或範圍）、`fix`。統計：執行期 7、解析 1、解析或執行期 1、匯出 1、行為 1、工具 1、行數 1。

**前五名：解析期不報錯、執行期才壞。**

1. **漏寫測試相容轉發。** 測試的 engine 變數沒有型別，漏寫或拼錯要到呼叫時才出錯。對策：照 facade.json 的 38 列逐名寫，完成條件用 grep 逐名核對。
2. **函式名當 Callable。** 兩處：`arena_shared.gd:113` 的 `any(has_pending_dung_tick)`、`arena_throws.gd:93` 的 `sort_custom(_contact_before)`。對策：都改成 lambda，行為不變。
3. **Policy 測試傳 engine。** 新 policy 的首參型別是 Config，傳 engine 會在執行期出錯。對策：測試 3 行改傳 `engine.ctx`。
4. **`policy._options` 的 ctx 撞名。** 先把原參數改名 context，再把 engine 改名 ctx。
5. **轉發漏掉預設引數。** 對策：逐字複製原簽名。

**沒有發現的風險點：**

- 核心 12 檔與經典沒有 `has_method`、`get("…")`／`set("…")` 動態取成員，也沒有 `Callable(…)` 或 `.bind(`。
- 字串呼叫只有 `call("can_equip")` 一處，改成直呼後反而變成解析期檢查。
- 沒有新模組估計超過 300 行。最大的是 catalog 228 行，原封搬移；其次是 engine 約 200 行。
- 現有鏈中沒有同名覆寫。我把 7 層的所有函式、常數、變數名做了重複檢查，結果是 0 筆。

**介面在 S2、S3 不受影響。** 介面層的 `view.get(...)` 反射與私有存取都屬 S4，S2、S3 不碰。介面只經 engine 與 `EngineScript.*` 常數，門面保留全部成員名。

## 建議修改規格

逐條含理由與證據，見 spec-changes.json。其中影響設計判斷的四條：

1. **S01：`sim/common` 提前到 S2 建立。** 圓場的 STEP 與 `next_uint` 在 S2 就要搬走。若等到 S3，S2 就得先找地方暫放，S3 再搬一次，違反 A7「每個檔只搬一次」。
2. **S02、S03：規則模組照拓撲序排列。** `advance_dung_damage` 要放 damage，不能放 status。outcome 只依賴 config 與 feedback，必須排在 card_play 之下。照規格字面安排會產生 status↔damage 環。
3. **S05：只有需要設定的函式才收 ctx。** 115 個函式中 63 個收，並標型別 `ctx: Config`，讓解析期就能檢查欄位名。
4. **S07：解析檢查由主控跑。** 固定條款「每期結束做一次解析檢查」與 user.md「Godot 只由主 agent 串行排程」衝突。建議 codex 全程不碰 Godot。

其餘七條：

- **S04：** 補齊各函式的歸屬。
- **S06：** 更正門面數字。
- **S08：** Done when 加四條 grep。
- **S09：** 放寬經典 units 的職責。
- **S10：** S4 共用倍速表時，要注意整數改浮點會改變字串化。
- **S11：** 規格漏列的連動，包括 README 搬移與字型子集工具。

## 這份細化沒有驗證到的

- **語言行為沒有實測。** `const X = Other.X` 轉發常數，以及用 `Config.DEFAULT_PATH` 當預設引數，在 Godot 4.7.2 是否都能過解析，我沒有執行 Godot 確認。兩者都寫了退路：改寫字面值。
- **掃描以 HEAD 為準。** 呼叫邊是腳本用文字比對抽的，以 HEAD `3b5aac8` 為準。S1 提交後已在 HEAD `1c27484` 重跑 `scripts/gen.py` 至 `gen4.py`，函式表、依賴、門面與 AI 改寫表逐位元不變。
