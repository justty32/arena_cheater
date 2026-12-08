import re,subprocess,collections,json,sys
chain=["arena_shared","arena_damage","arena_combat","arena_items","arena_throws","arena_opponents","arena_engine"]
mem={}
for f in chain:
    for i,l in enumerate(open(f"src/Core/{f}.gd",encoding="utf-8"),1):
        m=re.match(r'^(?:static )?func (\w+)|^const (\w+)|^var (\w+)',l)
        if m:
            n=next(x for x in m.groups() if x); mem.setdefault(n,(f,i))
cls={}
for i,l in enumerate(open("src/Classic/battle_engine.gd",encoding="utf-8"),1):
    m=re.match(r'^(?:static )?func (\w+)|^const (\w+)|^var (\w+)',l)
    if m: cls[next(x for x in m.groups() if x)]=i
files=subprocess.run(["git","ls-files","src/Godot","tests/GodotCore","tests/GodotUI","tests/parity"],capture_output=True,text=True).stdout.split()
files=[f for f in files if f.endswith(".gd")]
hits=collections.defaultdict(lambda: collections.Counter())
names=set(mem)|set(cls)
for f in files:
    for i,l in enumerate(open(f,encoding="utf-8"),1):
        for m in re.finditer(r'(\w+)\.(?=(\w+)\b)',l):
            recv,n=m.group(1),m.group(2)
            if n in names and recv not in ("self",):
                hits[n][(f.split('/')[-1], recv)]+=1
out=[]
for n in sorted(hits):
    out.append((n, "A:"+mem[n][0]+":"+str(mem[n][1]) if n in mem else "", "C:"+str(cls[n]) if n in cls else "", dict((f"{k[0]}|{k[1]}",v) for k,v in hits[n].items())))
for o in out: print(json.dumps(o,ensure_ascii=False))
