import json,re,os,subprocess,collections
O='wf/notes/investigations/arch-refactor-2026-12-08/'
def dump(name,src,cols,rows):
    json.dump({'contract':'wf-table/1','source':src,'extracted':'2026-12-08','columns':cols,'rows':rows},open(O+name,'w',encoding='utf8',newline='\n'),ensure_ascii=False,indent=0)
last=json.load(open(O+'raw/t6-lastdate.json',encoding='utf8'))['last']
# biglists
rows=[]
for l in open(O+'raw/t6-biglists.txt',encoding='utf8'):
    if l.startswith('#') or l.startswith('exit'): continue
    p=l.rstrip('\n').split('\t')
    if len(p)<6: continue
    loc=p[1].replace(chr(92),'/')
    f,rng=loc.rsplit(':',1)
    rows.append({'bytes':p[0],'file':f,'range':rng,'kind':p[2],'rows':p[3],'links':p[4].replace('links=',''),'linked':p[5].replace('linked=',''),'last_commit':last.get(f,'')})
dump('docs-biglists.json','raw/t6-biglists.txt',['bytes','file','range','kind','rows','links','linked','last_commit'],rows)
print(len(rows))
# codemap
res=json.load(open(O+'raw/t6-codemap.json',encoding='utf8'))['res']
fj={r['path']:r for r in json.load(open(O+'files.json',encoding='utf8'))['rows']}
direct=set(json.load(open(O+'raw/t6-codemap.json',encoding='utf8'))['direct'])
rd=[p for p in direct if p.endswith('README.md')]
rdd=[os.path.dirname(p) for p in rd]
out=[]
for f,s,_ in res:
    r=fj.get(f,{})
    anc=[d for d in rdd if f.startswith(d+'/')]
    out.append({'path':f,'status':s,'bytes':r.get('bytes',''),'lines':r.get('lines',''),'kind':r.get('kind',''),'ancestor_readme_listed':max(anc,key=len)+'/README.md' if anc else ''})
dump('docs-codemap-gap.json','docs-inventory-codemap.md',['path','status','bytes','lines','kind','ancestor_readme_listed'],out)
c=collections.Counter((o['status'],o['kind']) for o in out); print(c)
