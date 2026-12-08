# Godot UI 驗證範圍

由主線串行執行 `--headless --script res://tests/GodotUI/run.gd`。開始、暫停、鬥士選取與重開會經過 SubViewport 的滑鼠座標命中測試。其餘案例使用控制項訊號、拖放回呼或合成觸控事件，檢查操作後的遊戲狀態。拖曳與觸控的覆蓋不等同於完整實機 E2E。

經典模式在 Web 載入時讀取瀏覽器的 `prefers-reduced-motion`，桌面保留手動開關。headless 案例注入兩種偏好，核對開關、棋盤與手動覆寫。實際瀏覽器媒體查詢、真機輸入與畫面觀感仍待裝置驗證。
