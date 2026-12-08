# 3. 邊界與耦合痛點

[README](README.md)｜只列事實與影響，不做取捨。

已抽到 [pain-points.json](pain-points.json)（17 列）。欄位：`id`、`title`、`evidence`（行號）、`impact`（對拆檔、可讀性或 codex 維護的影響）、`scope`（牽動的檔與測試）。

## 分組

- **路徑（P01、P12、P17）**：沒有 class_name。src 81 條依賴、tests 30 處、CI 10 條、匯出 2 行全是路徑字串，是任何搬檔方案都要付的固定成本。
- **核心內部（P02–P05）**：對外是單一 engine。內部幾乎單向，例外是 combat:103 與 damage:147-155。AI 和測試都摸到私有函式。
- **邊界（P06）**：介面直接寫 state 7 處，其中 5 處是 speed；真正越權的只有 resumeOnChoice。
- **介面內部（P07–P09、P15、P16）**：view 是事實上的全域。layout 以字串反射取 view 的控制項。gesture 與 pointer 讀寫宿主的私有成員。Core runner 也 preload 了介面檔。
- **重複與死碼（P10、P11、P14）**：常數與卡 id 散在 7 檔以上；兩套核心基礎各自實作；6 檔有孤兒。
- **反向綁定（P13）**：metadata.gd 綁住舊 TS 與 wf spec。

## 牽動量最大

1. **P01**：每搬一檔，要改 preload、測試路徑，以及 CI 或匯出設定。
2. **P07＋P09**：改 view 或 hand 的成員名，會連動 layout、controls、match_setup，以及 UI 測試約 276 處。
3. **P04＋P13**：私有函式改名或文件搬位置，要到執行期才失敗，解析器不會報錯。
