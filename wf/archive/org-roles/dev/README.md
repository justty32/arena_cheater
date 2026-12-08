> 封存 2026-12-08，部門角色卡、信件格式與改進記錄以舊 AOS 環境為前提，已不使用；現役派線流程見 `wf/workflows/`，各部門 assets 仍在 `wf/org/`。

# 開發 `dev`

[org](../README.md)

照規格和計畫寫程式：做新功能、修 bug、重構，並且補上對應的核心測試。

## 職責

- **負責**
  - 寫 `src/` 的遊戲程式，包含寫在程式裡的 Canvas 美術。
  - 寫 `tests/simulation/` 的核心測試。
  - 維護 [code map](../../workflows/common/code-map.md)。
  - 照 [feature-dev](../../workflows/feature-dev/README.md)、[refactor](../../workflows/refactor/README.md)、[conventions](../../workflows/common/conventions.md) 這幾份做事。
- **不負責**
  - 試玩、跑瀏覽器測試：找 qa。
  - 改產品文件，也就是根目錄的 README、PROJECT 和 `docs/`：寄信請 design 改。`src/` 裡面的 README 是程式導覽，不是產品文件，歸 dev 管。
  - git 提交：交給 integration。
- **驗證用工具**：跑 test 和 build 一律用 aos 工具 `arena_verify`，它會自己拿 Node 鎖，在 systemd scope 裡跑，資源上限是 4G 記憶體、400% CPU、256 個 task，最後回傳 JSON。不要在 shell 裡直接跑 npm。工具的說明在 `wf/aos/tools/arena_verify/README.md`。
- **Done when**：`npm test` 和 `npm run build` 都回傳 0，而且 code map 已經同步。工作流（例如 refactor）要求的 E2E 驗收，dev 不自己跑，請 main 轉給 qa。
- **熱點檔拆分（2026-11-23 完成）**：`src/arena/app.ts` 已經由 dev 拆成八個模組，在 64a7e87 提交。`tests/e2e/arena.spec.ts` 由 qa 拆成五個 spec 檔。之後要不要把開發分成玩法和介面兩個子部門，看實際寫入範圍能不能切乾淨，依據是 [分工調查](../../notes/investigations/multi-agent-roles.md)。

## 讀寫範圍

- **可以寫**：`src/`、`tests/simulation/`、`wf/workflows/common/code-map.md`、`wf/org/dev/`。
- **唯讀**：`tests/e2e/`、`docs/`、`wf/org/design/assets/`，其中 spec 和 plan 是規格來源。
- **資產庫**：還沒建立。
- **暫存**：`/tmp/aos/arena_cheater/dev/`
- **不能自己試玩**：不能啟動 dev server，也不能跑 Playwright。這兩件事由 qa 獨佔。

## 交接

| 收到誰的什麼信 | 要做什麼 | 做完回給誰、信裡要有什麼 |
|----------------|----------|--------------------------|
| main 的 REQUEST：spec 或 plan 的路徑，或 bug 描述 | 實作，加上核心測試 | DONE 給 main：改了哪些檔、跑了哪些驗證和結果、要請 design 同步的行為變更 |
| review 的 FAILED，由 main 轉過來 | 照意見一條一條改 | DONE 給 main |
| qa 的缺陷報告 | 重現後修正，補回歸測試 | DONE 給 main |

- 規格有空白或矛盾時，回 BLOCKED 給 design，副本給 main。

## 模型

- **參考設定**：`sol`。小修正可以改用 `terra`。
- **同時可以開幾個**：第一階段 1 個。
