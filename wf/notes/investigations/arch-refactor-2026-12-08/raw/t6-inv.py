import json,sys,collections
O='wf/notes/investigations/arch-refactor-2026-12-08/'
f=json.load(open(O+'files.json',encoding='utf8'))['rows']
fo=json.load(open(O+'folders.json',encoding='utf8'))['rows']
sel=[r for r in fo if (r['path'] in('.','docs','wf') or r['path'].startswith(('wf/','docs'))) and int(r['depth'])<=3]
print('FOLDERS direct>=10 or small>=5 (wf/docs/root)')
for r in sorted(sel,key=lambda r:-int(r['direct'])):
    if int(r['direct'])>=10 or int(r['direct_small'])>=5: print(r['path'],'direct',r['direct'],'small',r['direct_small'],'total',r['total'],'bytes',r['direct_bytes'])
print('ROOT files')
for r in f:
    if '/' not in r['path']: print(r['path'],r['bytes'],r['lines'],r['kind'])
print('BIG md/doc in wf docs root >8192')
for r in sorted(f,key=lambda r:-int(r['bytes'])):
    p=r['path']
    if (p.startswith(('wf/','docs/')) or '/' not in p) and int(r['bytes'])>8192: print(p,r['bytes'],r['lines'],r['kind'])
print('SUM bytes by wf subdir')
c=collections.Counter();n=collections.Counter()
for r in f:
    p=r['path']
    if p.startswith('wf/'):
        k='/'.join(p.split('/')[:2]) if p.count('/')>1 else 'wf/(top)'
        c[k]+=int(r['bytes']);n[k]+=1
for k,v in c.most_common(): print(k,n[k],v)
