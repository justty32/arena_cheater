import re,os,subprocess,json,collections
cm='wf/workflows/common/code-map.md'
base=os.path.dirname(cm)
lines=open(cm,encoding='utf8').read().split('\n')
refs=[]  # (line, target_path, text)
for i,l in enumerate(lines,1):
    for m in re.finditer(r'\[([^\]]*)\]\(([^)]+)\)',l):
        t=m.group(2)
        if t.startswith(('http','#')): continue
        p=os.path.normpath(os.path.join(base,t.split('#')[0])).replace(os.sep,'/')
        refs.append((i,p,m.group(1)))
tracked=subprocess.check_output(['git','ls-files'],text=True,encoding='utf8').split('\n')
tracked=set(t for t in tracked if t)
alltr=tracked
missing=[(i,p,t) for i,p,t in refs if not os.path.exists(p)]
print('refs',len(refs),'missing',missing)
direct=set(p for i,p,t in refs)
dirs=[p for p in direct if os.path.isdir(p)]
print('dirs linked',dirs)
# covered by README in same dir
rd=set(os.path.dirname(p) for p in direct if p.endswith('README.md'))
scope=[f for f in alltr if f.startswith(('src/','tests/','tools/','scenes/'))]
res=[]
for f in sorted(scope):
    d=os.path.dirname(f)
    st='listed' if f in direct else ('under-linked-dir' if any(f.startswith(x+'/') for x in dirs) else 'not-listed')
    res.append((f,st,'dir-has-README-link' if d in rd else ''))
cnt=collections.Counter(s for _,s,_ in res); print(cnt)
rows=[]
for f,s,r in res:
    if s=='not-listed':
        # kind/area from files.json
        rows.append(f)
json.dump({'missing':missing,'direct':sorted(direct),'res':res},open('wf/notes/investigations/arch-refactor-2026-12-08/raw/t6-codemap.json','w',encoding='utf8'),ensure_ascii=False)
bydir=collections.Counter(os.path.dirname(f) for f in rows)
for d,c in sorted(bydir.items()): print(d,c)
