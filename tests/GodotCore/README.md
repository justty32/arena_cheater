# Godot Core 驗證範圍

由主線依 [測試流程](../../wf/workflows/testing.md) 串行排程。下列入口皆位於 `res://tests/GodotCore/`，以 `--script` 指定。

| Runner | 驗證範圍 |
|---|---|
| [run.gd](run.gd) | 核心規則與舊版 parity。[舊案例對照](coverage.md) |
| [opponent_cases.gd](opponent_cases.gd) | 對手配置、資源隔離、長局、全卡牌與既有交易和戰鬥回歸。 |
| [opponent_strategy_cases.gd](opponent_strategy_cases.gd) | 對手出牌與付款取捨、控制、投送與陷阱延遲、實際拾取、換石和等待、資訊隔離、只讀評估及固定步進重播。 |
| [opponent_evaluation.gd](opponent_evaluation.gd) | 固定 60 局的本機對局評估，不納入 CI。執行方式見 [QA 對局評估](../../wf/org/qa/assets/opponent-evaluation.md)。 |

策略 runner 使用 `advance_opponents()` 提交決策，再由核心步進驗證投送、陷阱和在途箭的結果。單箭案例比較致命來箭與反向箭，確認擊殺射手無法取消已離弦的箭。同一步命中的雙箭依核心順序消耗唯一一次招架，並核對治療後支持者在第二箭命中時實際存活。只讀評估案例另核對試算前後的資源與共享戰場。可加下列旗標，放在 `--` 後方：

- `--baseline-only` 只跑原先三個策略差異案例。
- `--self-test-failure` 驗證測試失敗時退出碼為 `1`。
- `--benchmark` 增跑六席同 tick 的決策耗時取樣，輸出 p95、p99 及最大值。計時區間限於 `advance_opponents()`。

策略 runner 已接入 Pages CI，在 `opponent_cases.gd` 後執行，沿用現有逾時、退出碼及引擎錯誤判定。實際 CI 執行待發布時驗證。效能取樣由主線在同一環境單獨排程。
