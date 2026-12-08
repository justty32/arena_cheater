import subprocess,json,collections,re
O='wf/notes/investigations/arch-refactor-2026-12-08/'
out=subprocess.check_output(['git','log','--name-only','--pretty=format:@@%ad','--date=short','--','wf','docs'],text=True,encoding='utf8')
last={};cur=None;first={}
for l in out.split('\n'):
    if l.startswith('@@'): cur=l[2:]; continue
    if l.strip():
        l=l.strip()
        last.setdefault(l,cur)
recent=subprocess.check_output(['git','log','--since=2026-11-24','--name-only','--pretty=format:','--','wf','docs'],text=True,encoding='utf8').split('\n')
recent=set(x.strip() for x in recent if x.strip())
tracked=[x for x in subprocess.check_output(['git','ls-files','wf','docs'],text=True,encoding='utf8').split('\n') if x]
fj={r['path']:r for r in json.load(open(O+'files.json',encoding='utf8'))['rows']}
rows=[];untouched=[]
for f in tracked:
    if f.startswith('wf/notes/investigations/arch-refactor'): continue
    if f not in recent: untouched.append(f)
print('tracked',len(tracked),'recent',len(recent&set(tracked)),'untouched',len(untouched))
dc=collections.Counter(last.get(f) for f in untouched); print(sorted(dc.items()))
dc2=collections.Counter(last.get(f) for f in tracked if f in recent); print(sorted(dc2.items()))
nolog=[f for f in tracked if f not in last]; print('nolog',nolog)
# group by area
def area(f):
    p=f.split('/')
    return '/'.join(p[:3]) if p[0]=='wf' and len(p)>3 else '/'.join(p[:2])
ac=collections.Counter(area(f) for f in untouched); 
for a,c in ac.most_common(): print(a,c)
for f in untouched:
    r=fj.get(f,{})
    rows.append({'path':f,'last_commit':last.get(f,''),'bytes':r.get('bytes',''),'kind':r.get('kind',''),'area':area(f)})
rows.sort(key=lambda r:(r['last_commit'],r['path']))
json.dump({'contract':'wf-table/1','source':'docs-inventory-specs.md','extracted':'2026-12-08','columns':['path','last_commit','bytes','kind','area'],'rows':rows},open(O+'docs-stale.json','w',encoding='utf8',newline='\n'),ensure_ascii=False,indent=0)
json.dump({'last':last},open(O+'raw/t6-lastdate.json','w',encoding='utf8'),ensure_ascii=False)
