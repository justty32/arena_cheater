# 9. 缺證據項補查

[README](README.md)｜只讀原始碼與設定，未執行 Godot。

## 9.1 子資料夾腳本怎麼進 PCK

**結論：靠 `export_filter="scenes"` 的資源相依閉包，不靠 include_filter。**

- 兩個 preset 都只匯出 `res://scenes/main.tscn` 及其相依（`export_presets.cfg:6-7,21-22`）。
- main.tscn:3 引用 main.gd，之後全是 preload。蒐集線的閉包（`../raw/t34-closures.json` 的 `ui_run`）涵蓋全部 47 支 src .gd，字型由 `widgets.gd:38` preload，也在閉包內。
- include_filter 明列的都是閉包抓不到的：用 FileAccess 讀的 balance JSON（`arena_shared.gd:23`）、autoload 的 MCP probe（project.godot:20）、`OFL.txt`。`src/*/*.gd` 幾條與閉包重疊，屬保險。

仍缺：`*` 是否跨 `/` 要看 Godot 原始碼或 PCK 清單，但不影響結論。packed.gd 從 PCK 載入兩種模式成功，結果相符。

對設計的意義：只要 .gd 仍在 main.tscn 的 preload 鏈上，就會被匯出。改用 `load()` 或執行期讀檔的，要補 include_filter。

## 9.2 `arena_hand.gd:131,149` 的 stones

**結論：與核心陣列不是同一參考。它是介面自己的選取暫存，元素是石頭 id（int）。**

`find_payment`（`arena_items.gd:95-114`）每次新建 `selected` 陣列，只 append `stone.id` 後回傳。hand 把它存進自己的 `stones`（:17），之後 :154,156 的 erase／append 只改這份。`state.stones` 只由核心的 `draw_stones`（shared:77）與 `_spend_card`（items:165）改。

## 9.3 check-tracked-size.ps1 的呼叫者

**結論：0 個。**

- `git grep` 全部追蹤檔（含 .github、.codex、.agents）0 筆。
- `.git/hooks` 只有 sample 檔，`core.hooksPath` 未設定。
- 這支檔只在 b558386 加入過一次。
- user.md:40 要求 commit 前檢查 1 MB，但沒指定用哪支工具。

## 9.4 GodotUI README 的支數

**結論：「44 支腳本」是 font.gd 掃描 `res://src` 的 .gd 數（font.gd:17），不是 GodotUI 的檔數。**

- 這句在 e1f0b4c 寫入，當時 src 有 44 支 .gd，HEAD 有 47 支。
- 多出的 3 支是 1232fed 新增的 `arena_opponent_geometry`、`resources`、`tactics`。516 字與 223 項同樣是舊數字。
- GodotUI 實際有 10 支：README 列的 8 支 runner 齊全，另有 2 支沒列的輔助模組（integration_cards、integration_controls）。

## 9.5 state-shape 熱點鍵複核

**結論：nextId、status、speed、effects、items 的 writers 與 state-shape.json 一致，沒有漏掉的別名寫入。**

方法是不限接收者名稱，grep 賦值、`+=`、append、erase 與 `["鍵"] =`。結果見 [state-model](state-model.md)。唯一的落差在蒐集線兩檔之間：status 的行號 184 應為 185。
