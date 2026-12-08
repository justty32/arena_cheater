import json,re
O='wf/notes/investigations/arch-refactor-2026-12-08/'
rows=json.load(open(O+'raw/t6-legacy-auto.json',encoding='utf8'))
CUR_ORG='現役：user.md「2026-12-08 本輪最新要求」（主 agent 派 sub agent、無 aos 部門）；dev-env.md:7（無需 Node／npm）；user.md:74（Godot headless 由主 agent 串行、暫存導向 .tools/）；testing.md:5'
def fix(r):
    f=r['file']; role=r['role']
    if f.endswith('improvements.md'): role='部門改進清單'
    elif f.startswith('wf/org/') and '/assets/' in f and not re.search(r'audits|review',f): role='部門長期產出（規格／計畫／證據）'
    r['role']=role
    if role in('部門角色卡／規矩（規範文）','aos 設定／定義說明','aos 工具說明'):
        v='是'; p='整份規矩以 aos 部門 agent（main 外皆 agent-fsm）、aos 信件（REQUEST／DONE／BLOCKED）、/tmp/aos 暫存、Node 一次一個鎖、arena_verify（npm test＋build）／arena_e2e（Playwright）為前提'; c=CUR_ORG
    elif role=='部門改進清單':
        v='是'; p='提案與工具皆針對 aos 工具／agent-fsm／arena_e2e（Playwright）的改進'; c=CUR_ORG
    elif role in('部門歷史證據／審查紀錄','部門長期產出（規格／計畫／證據）','調查筆記（歷史）'):
        v='記錄性質'; p='記錄當時（2026-11）舊環境的驗證與流程：npm test／build、Playwright E2E、arena_verify／arena_e2e、/tmp/aos 暫存；非現役規範，但內含的路徑與指令在現役環境不可重現'; c='現役驗證見 testing.md、dev-env.md（Godot headless）'
    else:
        v='否（僅敘述）'; p='提到舊環境是敘述「保留對照」或歷史決策，不是現役流程前提'; c='—'
    r['premise_legacy']=v; r['premise']=p; r['active_counterpart']=c
spec={
'wf/org/README.md':('是','部門表（:19-25）列 main＝eca＋design／dev／qa／review／integration／kb；:47 mem_mb 規矩；:64、:77、:79 /tmp/aos/arena_cheater/ 暫存與留言板；:83、:85 Node.js 一次一個、全機共用 flock /tmp/aos/arena_cheater/locks/node.lock；:97-105 agent 形態（agent-fsm、aos-llm、eca-aos 窗口）；:41、:50、:59-62 信件與 DONE／BLOCKED／NEEDS-USER／FAILED'),
'wf/org/letters.md':('是','整份定義 aos 信件的開工信與回信格式；:14 「資源規矩：要不要拿 Node 鎖」'),
'wf/org/dev/README.md':('是',':18 驗證一律 aos 工具 arena_verify（Node 鎖、systemd scope、4G／400%／256）；:19 Done when＝`npm test` 與 `npm run build` 回傳 0；:27 暫存 /tmp/aos/arena_cheater/dev/；:28 不能跑 Playwright；:32-38 信件表'),
'wf/org/qa/README.md':('是',':10 `npm run test:e2e`；:18 arena_e2e（預檢、乾淨副本、Node 鎖、systemd scope）；:23 Playwright 寫 test-results/；:26 暫存 /tmp/aos；:30-38 信件表；:42-44 e2e 基準 json'),
'wf/org/design/README.md':('是',':13、:50-55 以 aos 信件請 design 同步產品文件；:45 暫存 /tmp/aos/arena_cheater/design/'),
'wf/org/review/README.md':('是',':20 可寫 wf/aos/tools/review_*/；:23 暫存 /tmp/aos；:27-29 信件表'),
'wf/org/integration/README.md':('是',':20 aos 工具批次；:36 暫存 /tmp/aos；:16-17 授權由 main 轉達於信；:40-42 信件表'),
'wf/org/kb/README.md':('是',':13-16 管 wf/aos 與 wf/tools；:30 暫存 /tmp/aos；:34-37 信件表'),
'wf/aos/README.md':('是','整份描述 aos daemon 與部門定義；:17-18 arena_verify／arena_e2e 說明（Node 鎖、systemd scope）；:20 agent_def／aos-agent；:21 mem_mb 與 Node／Chromium'),
'wf/aos/defs/daemon/README.md':('是',':5 ws＝/mnt/c/code/mine/arena_cheater、~/aos-home/.stack；整份為 aos daemon 掛法'),
'wf/aos/tools/arena_verify/README.md':('是',':9、:13、:15 /tmp/aos/arena_cheater/ 與 node.lock；:15 依序 `npm test`、`npm run build`；:19 要求 package.json／vite.config.ts／src/main.ts 與專案逐 byte 相同'),
'wf/aos/tools/arena_e2e/README.md':('是',':3、:23 /tmp/aos/arena_cheater/ 與 node.lock；:7 Node 預檢；:23 npm/node、Playwright 依賴、Chromium ldd；:31 Vite config、npm scripts'),
'wf/aos/tools/review_move_check/README.md':('部分',':3 針對 TypeScript 搬移審查；:29 /tmp；工具本身為 python3 唯讀掃描，未依賴 Node 執行'),
'wf/SESSION-LOG.md':('否（敘述）','已把 AOS／Node 標成舊環境、適用性待確認（:16、:23、:24）；為 open 項'),
'wf/WAIT_USER.md':('否（敘述）',':15 舊環境 Node 鎖公平性待使用者選'),
'wf/INDEX.md':('部分',':3「目前有可試玩的網頁戰鬥原型」、:30 aos/README 列為入口、:33「核心與瀏覽器測試在 tests/」；現役為 Godot（dev-env.md:7）'),
'wf/import.md':('是（歷史導入記錄）',':5、:11、:17 /mnt/c WSL 路徑；:13 「尚無遊戲程式及 npm 指令」；:9 `.claude/commands/`（repo 無 .claude/ 目錄）'),
'wf/WORKFLOWS.md':('部分',':49「信件軸：multi-agent 包提供」；整份派發表以舊 kernel 流程為底，未逐列判讀'),
'PROJECT.md':('部分',':127 「新切片保留 TypeScript＋Vite…套件版本鎖定於 package 與 lockfile」仍寫舊技術；:17 使用者原文含 /mnt/c 路徑（原文）；:5 已改寫為 Godot 現役'),
'docs/combat-prototype.md':('部分',':105、:111 驗收紀錄寫 arena_verify／Node 測試／E2E（歷史驗收句）；:127 起為 Godot 驗證'),
'wf/workflows/decisions.md':('是（歷史決策列）',':21-24 決策列：kb 為 agent-fsm、Node 一次一件（arena_verify／arena_e2e／flock／systemd）、aos 多 agent 協作；表中無「已作廢」標記'),
'wf/workflows/common/data-files-fmt.md':('否',':54-71 與 aos `$env`／`$ref` 的設計對照（外部專案 ~/repo/simple_tools/aos），非執行前提'),
'wf/workflows/common/user.md':('否（敘述）',':38、:48 WSL git 設定（現役：commit 身分 fallback）；:74 Godot 與 Node 一律主 agent 串行；:82 2026-11-18 歷史輪次'),
'wf/workflows/common/conventions.md':('否',':12 「現有 npm lockfile 隨舊版保留」'),
'wf/workflows/common/code-map.md':('否',':25 舊版對照列：src/arena、src/game、tests/README、tools/parity-oracle.mjs'),
'wf/workflows/dev-env.md':('否',':7 無需 Node／npm；:20 舊 TS／Vite 保留供對照'),
'wf/workflows/testing.md':('否',':5、:20 舊 Node 工作與 Vitest／Playwright 案例保留供盤點'),
'wf/workflows/tidy/gotchas.md':('否',':39 CRLF 在 Linux／WSL 的 .sh 問題（工具提示，非流程前提）'),
}
for r in rows:
    fix(r)
    if r['file'] in spec:
        r['premise_legacy'],r['premise']=spec[r['file']]
        if r['file'].startswith(('wf/workflows/','PROJECT','docs/','wf/WORKFLOWS','wf/INDEX','wf/SESSION','wf/WAIT','wf/import')):
            r['active_counterpart']='dev-env.md:7、testing.md:5、tools/GODOT-TOOLS.md、.github/workflows/pages.yml（Godot headless 匯入＋runner）'
extra=[
 {'file':'wf/aos/defs/*（8 個子資料夾，非 md 檔）','role':'aos agent 定義檔','hit_lines':'每檔 1 行','by_tag':'AOS','premise_summary':'','premise_legacy':'是','premise':'_entry／body.json／fsm.json／interfaces.json／loop.json／system.txt 皆為 aos agent-fsm 定義（design、dev、dev-items、integration、kb、qa、qa-triage、review，另 daemon/_entry、daemon.json）；git grep 以 aos 關鍵字命中 45 檔','active_counterpart':CUR_ORG},
 {'file':'wf/aos/tools/arena_e2e/*.py、_tooldef.json、_entry.json','role':'aos 工具程式','hit_lines':'runner.py 12 行等','by_tag':'NODE,TMP,AOS','premise_summary':'','premise_legacy':'是','premise':'runner.py 啟動 Node／Playwright E2E；tool.py、test_*.py、_tooldef.json 命中共 8 檔','active_counterpart':'現役 E2E 不存在；Godot 場景測試見 testing.md、tests/GodotUI/'},
 {'file':'wf/aos/tools/arena_verify/*.py、_tooldef.json、_metainfo.json','role':'aos 工具程式','hit_lines':'tool.py 11 行、test_tool.py 7 行、_tooldef.json 4 行','by_tag':'NODE,TMP,AOS','premise_summary':'','premise_legacy':'是','premise':'tool.py 依序跑 npm test／npm run build，flock /tmp/aos/arena_cheater/locks/node.lock','active_counterpart':'tools/godot-env.ps1 Invoke-GodotHeadless（dev-env.md:11-14）'},
 {'file':'wf/aos/tools/review_move_check/scan.py、test_check.py','role':'aos 工具程式','hit_lines':'scan.py 3 行','by_tag':'NODE,AOS,TMP','premise_summary':'','premise_legacy':'部分','premise':'審查 TypeScript 純搬移（命中為說明字串）','active_counterpart':'—'},
 {'file':'wf/org/dev/assets、wf/org/qa/assets 的 json／log／patch 證據','role':'部門歷史證據（資料）','hit_lines':'73 檔共 380 行命中','by_tag':'NODE,AOS,TMP','premise_summary':'','premise_legacy':'記錄性質','premise':'verify／manifest／result／build.log／test.log 記錄當時 npm test／build、Playwright 的實跑輸出與 /tmp/aos 路徑（清單見 raw/t6-nonmd-hits.txt）','active_counterpart':'—'},
 {'file':'wf/org/kb/assets/big-lists-baseline.csv','role':'部門歷史證據（資料）','hit_lines':'2 行','by_tag':'AOS','premise_summary':'','premise_legacy':'記錄性質','premise':'大清單基準快照，內含 aos 相關路徑字串','active_counterpart':'—'},
]
rows+=extra
cols=['file','role','premise_legacy','premise','hit_lines','by_tag','active_counterpart']
out=[{c:r.get(c,'') for c in cols} for r in rows]
json.dump({'contract':'wf-table/1','source':'docs-inventory-legacy.md','extracted':'2026-12-08','columns':cols,'rows':out},open(O+'legacy-docs.json','w',encoding='utf8',newline='\n'),ensure_ascii=False,indent=0)
import collections
print(collections.Counter(r['premise_legacy'] for r in out))
