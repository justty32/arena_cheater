# Godot UI 驗證範圍

由主線依 [測試流程](../../wf/workflows/testing.md) 串行執行。下列入口皆位於 `res://tests/GodotUI/`，以 `--script` 指定。

| Runner | 驗證範圍 |
|---|---|
| [input_config_cases.gd](input_config_cases.gd) | 改鍵、標籤、衝突交換、按鍵重複、選項、版本與損壞回退、保存失敗。 |
| [field_controls_cases.gd](field_controls_cases.gd) | 視角投影、選取與平移、施法預覽與觸控保存目標。場邊巫師涵蓋站位、視角變換、角色與法杖輪廓和席名的避讓範圍、標籤完整入框且彼此不重疊，以及 NPC 法杖閃光、淡出與換局清除。包含 336×332 手機場地，預設縮放時巫師從腳底到帽頂至少 24 px。 |
| [hand_pages_cases.gd](hand_pages_cases.gd) | 四槽分頁、改鍵、出牌後退頁、付款及換石狀態、確認委派與階段限制。 |
| [layout_cases.gd](layout_cases.gd) | 面板移動、縮放、折疊、停靠、重設、布局重載，以及窄視口下對手模組標題的可達性。 |
| [pregame_cases.gd](pregame_cases.gd) | 從產品預設入口驗證戰前設定、取消、開始、重開、重試與下一場。 |
| [run.gd](run.gd) | 主場景整合與經典模式回歸，包含開戰、暫停、重開、輸入路由、設定視窗、視角、施法及布局。部分案例經 SubViewport 注入事件。 |
| [packed.gd](packed.gd) | 從匯出 PCK 載入產品預設戰前頁，確認可開啟對手模式並結算，再切換經典模式驗證結算。此入口搭配 `--main-pack`，以外部腳本路徑執行。 |
| [font.gd](font.gd) | 停用系統字型 fallback，檢查隨附字型是否涵蓋介面腳本中的中文字。 |

`pregame_cases.gd` 載入原始 `main.tscn`，從外層 `SubViewport.push_input()` 操作嵌入的戰前視窗。預設設定必須能開始一場有 3 名對手的對局，另驗證 0 與 6 名對手、seed、支持者及難度的提交，以及取消草稿後保留現局。命令尾端加上 `-- --self-test-failure` 可驗證斷言失敗時回傳退出碼 `1`。

固定 seed 的牌組、付款、候選和暫停投擲回歸使用 **solo fixture**。`run.gd` 只在進入這段回歸前以 `start_round(42)` 建立 0 名對手的準備狀態，仍經準備頁確認開戰，並核對重試保留 solo 設定。手牌與場地切片 runner 直接使用 `create_arena(42)` 的 solo 契約。主場景預設入口和 PCK 驗證沿用產品預設對手設定。

場邊巫師的主場景整合使用實際右鍵輸入，驗證成功施法會點亮玩家法杖、付款不合法時維持熄滅，且確認重試後會清除上一局仍在顯示的閃光。主線 `run.gd` 為 **223 項、0 失敗**（`4c5b56662aed4603b24e3a9795bc4f53`）。字型驗證掃描 44 支腳本、516 個不同中文字，0 失敗（`7c587208f9d147a8bad93c1f24f01560`）。

核心另由 [核心 runner](../GodotCore/run.gd) 驗證。最新實跑結果、整合狀態與部署證據見 [主線驗證紀錄](../../wf/workflows/testing.md#判定與狀態)。合成輸入覆蓋操作路由，真機輸入與畫面觀感仍待裝置驗證。

經典模式在 Web 載入時讀取瀏覽器的 `prefers-reduced-motion`，桌面保留手動開關。headless 案例注入兩種偏好，核對開關、棋盤與手動覆寫。實際瀏覽器媒體查詢仍待驗證。
