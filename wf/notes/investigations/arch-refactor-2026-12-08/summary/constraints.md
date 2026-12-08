# 7. 硬性約束

[README](README.md)｜來源 `../constraints.json`（61 列）。user.md 行號依工作區版本（102 行），不是 HEAD 版本（78 行）。

已分組到 [constraints-groups.json](constraints-groups.json)（30 列）。欄位：`id`、`group`、`rule`、`source`、`flag`（衝突或過時註記）。

## 三組

- **不可違反（16 列）**：鐵律、本輪使用者原話、已定案玩法，以及寫明「一律／不得／必須」且前提仍成立的條文。包括：行為不變、核心控制時間與資源、匯出涵蓋 JSON、headless 串行、1 MB 上限、push 授權、justty32、離線、無 C#、codex 規則、封存與原文規則。
- **可經使用者同意調整（9 列）**：編碼與佈局慣例、保留路徑與 UID、舊 TS 保留、CI 與匯出、parity、門檻、拆法與搬移程序。新架構要動的多半在這組。
- **前提已不存在（5 列）**：以 aos 部門、Node 鎖或網頁方向為前提的條文。

## 彼此衝突

1. **驗證時機**：refactor「搬完就跑驗證」（README:19）、codex 少跑測試（user.md:44）、Godot 只由主 agent 串行跑（:74），三條並存。
2. **清舊與 push**：moving-things:13-14 要求清舊檔前先 push，但本輪沒有 push 授權（user.md:42）。
3. **門檻硬度**：STRUCTURE:33 說門檻是訊號，tidy README:25 卻要求 0，AGENTS:19 又是鐵律。
4. **保留路徑**：conventions:11「保留資源路徑及 UID」與拆檔必然改路徑相衝突。
5. **派線**：本輪派線（user.md:32-36）與 org 部門表並存，部門表未封存。
6. **封存位置**：common/README:20 寫 `common/archive/`，STRUCTURE:64 寫 `wf/archive/`。
7. **ERROR 判定**：pages.yml、godot-env.ps1:145、testing.md:24 三處寫法不同。

## 以已不存在的環境為前提

- **aos**：`wf/org/README.md`、`letters.md`、六個部門 README、`wf/aos/` 全部、decisions.md:21-24。
- **Node 鎖**：decisions.md:23、org/README.md:83-85（flock、systemd、arena_verify）。
- **網頁方向**：PROJECT.md:125-127、decisions.md:27、INDEX.md:3,33。

另外，本 repo 的 git config 不是 justty32，每次 commit 都要覆寫（C47）。
