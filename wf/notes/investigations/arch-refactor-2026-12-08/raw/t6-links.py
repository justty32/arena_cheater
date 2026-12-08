import re,subprocess,os,sys,json
files=subprocess.check_output(['git','ls-files','wf','docs','AGENTS.md','CLAUDE.md','PROJECT.md','README.md'],text=True,encoding='utf8').split('\n')
files=[f for f in files if f.endswith('.md') and not f.startswith(('wf/archive/','wf/notes/investigations/arch-refactor-2026-12-08'))]
L=re.compile(r'(?<!!)\[[^\]\n]*\]\(([^)\n]+)\)')
broken=[];toarch=[];n=0
for f in files:
    fence=False
    for i,line in enumerate(open(f,encoding='utf8').read().split('\n'),1):
        if line.lstrip().startswith(('```','~~~')): fence=not fence; continue
        if fence: continue
        line=re.sub(r'`[^`]*`','',line)
        for m in L.finditer(line):
            t=m.group(1).split()[0].strip('<>')
            if re.match(r'^(https?:|mailto:|#)',t): continue
            p=t.split('#')[0]
            if not p: continue
            n+=1
            from urllib.parse import unquote
            p=unquote(p)
            r=os.path.normpath(os.path.join(os.path.dirname(f),p)).replace(os.sep,'/')
            if not os.path.exists(r): broken.append((f,i,t))
            elif r.startswith('wf/archive/') and r!='wf/archive/README.md' and f!='wf/archive/README.md': toarch.append((f,i,t))
print('links checked',n,'files',len(files))
print('BROKEN-FILE',len(broken))
for b in broken: print(*b)
print('DIRECT-TO-ARCHIVED',len(toarch))
for b in toarch: print(*b)
