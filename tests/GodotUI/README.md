# Godot UI 驗證範圍

由主線依 [測試流程](../../wf/workflows/testing.md) 串行執行。下列入口皆位於 `res://tests/GodotUI/`，以 `--script` 指定。

| Runner | 驗證範圍 |
|---|---|
| [input_config_cases.gd](input_config_cases.gd) | 改鍵、標籤、衝突交換、按鍵重複、選項、版本與損壞回退、保存失敗。 |
| [field_controls_cases.gd](field_controls_cases.gd) | 視角投影、選取與平移、施法目標及範圍預覽、觸控保存目標。 |
| [hand_pages_cases.gd](hand_pages_cases.gd) | 四槽分頁、改鍵、出牌後退頁、付款及換石狀態、確認委派與階段限制。 |
| [layout_cases.gd](layout_cases.gd) | 面板移動、縮放、折疊、停靠、重設及布局重載與視窗邊界。 |
| [run.gd](run.gd) | 主場景整合與經典模式回歸，包含開戰、暫停、重開、輸入路由、設定視窗、視角、施法及布局。部分案例經 SubViewport 注入事件。 |

核心另由 [核心 runner](../GodotCore/run.gd) 驗證。最新實跑結果、整合狀態與部署證據見 [主線驗證紀錄](../../wf/workflows/testing.md#判定與狀態)。合成輸入覆蓋操作路由，真機輸入與畫面觀感仍待裝置驗證。

經典模式在 Web 載入時讀取瀏覽器的 `prefers-reduced-motion`，桌面保留手動開關。headless 案例注入兩種偏好，核對開關、棋盤與手動覆寫。實際瀏覽器媒體查詢仍待驗證。
