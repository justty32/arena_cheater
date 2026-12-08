import subprocess,json,re
O='wf/notes/investigations/arch-refactor-2026-12-08/'
files=['README.md','PROJECT.md','AGENTS.md','CLAUDE.md','docs/classic-prototype.md','docs/combat-prototype.md']
ds=[f for f in subprocess.check_output(['git','ls-files','docs/design-sources'],text=True).split('\n') if f]
sumrows=[];hrows=[]
for f in files+ds:
    b=subprocess.check_output(['git','show','HEAD:'+f])
    lines=b.count(b'\n')
    sumrows.append({'file':f,'bytes':str(len(b)),'lines':str(lines)})
    if f.endswith('.md'):
        fence=False
        for i,l in enumerate(b.decode('utf8').replace('\r','').split('\n'),1):
            if l.lstrip().startswith('```'): fence=not fence; continue
            if fence: continue
            m=re.match(r'^(#{1,6})\s+(.*)',l)
            if m:
                hrows.append({'file':f,'line':str(i),'level':str(len(m.group(1))),'heading':m.group(2)})
for r in sumrows: print(r)
for r in hrows: print(r['file'],r['line'],'#'*int(r['level']),r['heading'])
json.dump({'contract':'wf-table/1','source':'docs-inventory-top.md','extracted':'2026-12-08','columns':['file','line','level','heading'],'rows':hrows},open(O+'docs-headings.json','w',encoding='utf8',newline='\n'),ensure_ascii=False,indent=0)
json.dump({'sum':sumrows},open(O+'raw/t6-sum.json','w'))
