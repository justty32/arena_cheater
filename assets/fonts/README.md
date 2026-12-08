# 遊戲中文字型

`arena-sans-tc.ttf` 為 Noto Sans TC Regular 的遊戲文字子集，改名為 Arena Sans TC，隨 Web 與桌面版本打包，避免依賴作業系統中文字型。授權見 [OFL.txt](OFL.txt)。

上游：[Google Fonts Noto Sans TC](https://github.com/google/fonts/tree/main/ofl/notosanstc)。來源檔 `NotoSansTC[wght].ttf` 的 SHA-256 為 `864727d210d54f2537bbe23b3a839436c3992af72de9322af5270897246bd44f`，2026-12-08 取得。

使用 fonttools 4.69.1 執行 `python tools/subset-ui-font.py SOURCE.ttf` 重建。工具固定字重 400，收錄現役 GDScript 與平衡資料中的字元。新增介面文字後須重建，並執行 `tests/GodotUI/font.gd` 的 headless 缺字檢查。上游完整字型與 Python 相依留在忽略的 `.tools/`，不加入版控。
