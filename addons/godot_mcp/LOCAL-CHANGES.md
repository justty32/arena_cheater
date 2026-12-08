# 本專案安裝紀錄

來源：https://github.com/yurineko73/Godot-MCP-Native

固定 revision：`eef4807190e7765e69d59c9e707d0ba170f6770d`。僅安裝 `addons/godot_mcp/`，保留上游 MIT LICENSE。

`native_mcp/mcp_http_server_legacy.gd` 有兩處本機修正：HTTP TCP listener 僅綁定 `127.0.0.1`；`set_port` 重設同一埠時直接返回，避免 UI 更新造成啟動後的假錯誤。

使用根目錄 `tools/godot-mcp.ps1` 控制 headless editor，專案 MCP 設定為 `.codex/config.toml`。停用會啟動遊戲視窗的 `run_project` 工具；遊戲驗證走專案 headless runner。

一般 headless 匯入／測試不初始化 editor 外掛；只有帶 `--mcp-server` 才啟動其 UI 與除錯資源，避免匯入結束時的資源洩漏。圖形編輯器行為維持上游設定。

外掛圖示改為匯入完成後才載入，headless 不載入圖示；首次圖形匯入尚無 SVG 快取時使用編輯器內建圖示，避免乾淨 checkout 在解析外掛時失敗。

更新上游時需保留或重新檢查以上修正，並重新執行握手、tools/list 與 get_project_info 驗證。
