import subprocess,re,json,os,collections
O='wf/notes/investigations/arch-refactor-2026-12-08/'
tracked=[f for f in subprocess.check_output(['git','ls-files','wf','docs','AGENTS.md','CLAUDE.md','PROJECT.md','README.md'],text=True,encoding='utf8').split('\n') if f]
tracked=[f for f in tracked if not f.startswith(('wf/archive/','wf/notes/investigations/arch-refactor-2026-12-08'))]
TAGS=[
 ('NODE',re.compile(r'npm|npx|\bnode\b|Node\.js|Node (?:鎖|工作|指令|程序|discovery|環境)|\bNode\b|vite|Vite|vitest|Vitest|playwright|Playwright|\btsc\b')),
 ('TMP',re.compile(r'/tmp/aos')),
 ('AOS',re.compile(r'\baos\b|\bAOS\b|aos-|agent-fsm|agent_def|arena_verify|arena_e2e|systemd|flock|mailbox|\beca\b|eca-aos|new_mail|clock_register|tools_def|self_tools')),
 ('MAIL',re.compile(r'寄信|信件|信裡|回信|開工信|收到誰的什麼信|\bREQUEST\b|\bBLOCKED\b|NEEDS-USER|\bPROGRESS\b|DONE 給')),
 ('WSL',re.compile(r'WSL|wsl|/mnt/c')),
]
DESC={
 'NODE':'舊 Node／npm／Vite／Vitest／Playwright 工具鏈',
 'TMP':'/tmp/aos/arena_cheater/ 暫存位置',
 'AOS':'aos 常駐 daemon／agent 定義／arena_verify／arena_e2e／systemd／flock 鎖',
 'MAIL':'aos 部門信件協作（REQUEST／DONE／BLOCKED／FAILED）',
 'WSL':'WSL／Linux 路徑（/mnt/c）',
}
def role(f):
    if f.startswith('wf/aos/tools/'): return 'aos 工具說明'
    if f.startswith('wf/aos/'): return 'aos 設定／定義說明'
    if re.match(r'wf/org/[^/]+/README\.md$',f) or f in('wf/org/README.md','wf/org/letters.md'): return '部門角色卡／規矩（規範文）'
    if '/assets/' in f or f.startswith('wf/org/review/'): return '部門歷史證據／審查紀錄'
    if f.startswith('wf/notes/'): return '調查筆記（歷史）'
    if f.startswith('wf/workflows/'): return '現役工作流文件'
    if f.startswith('wf/'): return 'wf 頂層文件'
    return '產品文件'
rows=[];nonmd=collections.Counter()
for f in tracked:
    if not f.endswith('.md'):
        continue
    txt=open(f,encoding='utf8').read().split('\n')
    hits=collections.defaultdict(list)
    for i,l in enumerate(txt,1):
        for t,rx in TAGS:
            if rx.search(l): hits[t].append(i)
    if not hits: continue
    allines=sorted(set(x for v in hits.values() for x in v))
    prem='；'.join(f"{DESC[t]}（{len(v)} 行）" for t,v in hits.items())
    rows.append({'file':f,'role':role(f),'hit_lines':','.join(map(str,allines)),'by_tag':'; '.join(f"{t}:{','.join(map(str,v))}" for t,v in hits.items()),'premise_summary':prem})
json.dump(rows,open(O+'raw/t6-legacy-auto.json','w',encoding='utf8'),ensure_ascii=False,indent=0)
print(len(rows))
for r in rows: print(r['file'],'|',r['role'],'|',r['by_tag'][:150])
