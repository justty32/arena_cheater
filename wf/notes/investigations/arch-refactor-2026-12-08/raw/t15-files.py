import subprocess, json, os, sys, collections
REPO = r"C:\code\mine\arena_cheater"
OUT = os.path.join(REPO, "wf/notes/investigations/arch-refactor-2026-12-08")
paths = subprocess.run(["git","ls-files","-z"],cwd=REPO,capture_output=True,check=True).stdout.split(b"\0")
paths = [p.decode("utf-8") for p in paths if p]
p = subprocess.Popen(["git","cat-file","--batch"],cwd=REPO,stdin=subprocess.PIPE,stdout=subprocess.PIPE)
def blob(path):
    p.stdin.write(("HEAD:%s\n"%path).encode("utf-8")); p.stdin.flush()
    hdr = p.stdout.readline().split()
    if hdr[-1]==b"missing": raise SystemExit("missing "+path)
    n = int(hdr[2]); data = p.stdout.read(n); p.stdout.read(1)
    return data
def area(path):
    t = path.split("/")
    if t[0]=="addons": return "third-party:addons/godot_mcp"
    if t[0]==".agents": return "agent-skill:.agents"
    if t[0]=="wf":
        if len(t)>1 and t[1] in ("org","aos","tools","archive","notes","workflows"): return "wf/"+t[1]
        return "wf"
    if len(t)==1: return "root"
    if t[0]=="src": return "src/"+t[1] if len(t)>2 else "src"
    if t[0]=="tests": return "tests/"+t[1] if len(t)>2 else "tests"
    return t[0]
def kind(path, binary):
    t = path.split("/"); name=t[-1]; ext = name.rsplit(".",1)[-1].lower() if "." in name else ""
    if ext in ("png","jpg","jpeg","gif","webp","pdf","ttf","otf","woff","woff2","ico"): return "binary"
    if t[0]=="wf":
        if t[1:3]==["aos","defs"] or name=="_entry": pass
        if ext=="md": return "wf-doc"
        if ext in ("json","csv"): return "data"
        if ext in ("py","ps1","mjs","js","ts"): return "tool"
        return "other"
    if ext in ("tscn",): return "scene"
    if ext in ("tres","import","uid"): return "resource"
    if t[0]=="tests":
        if t[1] in ("simulation","e2e"): return "doc" if ext=="md" else "legacy-ts"
        return "doc" if ext=="md" else "test"
    if name in ("project.godot","export_presets.cfg",".gitignore",".gitattributes","package.json","package-lock.json","tsconfig.json") or t[0] in (".github",".codex"): return "config"
    if name in ("vite.config.ts","playwright.config.ts","index.html"): return "legacy-ts"
    if t[0]=="tools":
        return "doc" if ext=="md" else "tool"
    if t[0]==".agents":
        if ext in ("py","ps1","mjs","js"): return "tool"
        if ext=="gd": return "gdscript"
        if ext in ("yaml","yml","json","toml"): return "config"
        return "doc" if ext in ("md","txt") else "other"
    if t[0]=="addons":
        if ext=="gd": return "gdscript"
        if ext in ("json","csv"): return "data"
        if ext=="md": return "doc"
        if ext in ("cfg",): return "config"
        return "other"
    if t[0]=="src":
        if ext=="gd": return "gdscript"
        if ext in ("ts","js","mjs","css","html"): return "legacy-ts"
        if ext=="json": return "data"
        if ext in ("md","txt"): return "doc"
        return "other"
    if ext in ("md","txt"): return "doc"
    if ext in ("json","csv"): return "data"
    if ext in ("ts","js","mjs"): return "legacy-ts"
    return "other"
rows=[]
for path in paths:
    d = blob(path); b=len(d); binary = b"\0" in d
    rows.append({"path":path,"bytes":b,"lines":"" if binary else str(d.count(b"\n")),"kind":kind(path,binary),"area":area(path)})
rows.sort(key=lambda r:r["path"])
for r in rows: r["bytes"]=str(r["bytes"])
json.dump({"contract":"wf-table/1","source":"files-inventory.md","extracted":"2026-12-08","columns":["path","bytes","lines","kind","area"],"rows":rows},open(os.path.join(OUT,"files.json"),"w",encoding="utf-8",newline="\n"),ensure_ascii=False,indent=0)
# inventory
B=lambda r:int(r["bytes"]); L=lambda r:int(r["lines"]) if r["lines"]!="" else None
inv={}
inv["big_over_1MB"]=[(r["path"],B(r)) for r in rows if B(r)>1000000]
inv["near_500k_to_1M"]=[(r["path"],B(r)) for r in rows if 500000<B(r)<=1000000]
inv["code_over_300_lines"]=[(r["path"],B(r),L(r)) for r in rows if r["path"].rsplit(".",1)[-1] in ("gd","ts","js","mjs","py","ps1") and L(r) and L(r)>300]
inv["md_over_8192"]=[(r["path"],B(r)) for r in rows if r["path"].endswith(".md") and B(r)>8192]
inv["root_files"]=[(r["path"],B(r),r["kind"]) for r in rows if "/" not in r["path"]]
dirs=collections.defaultdict(lambda:{"direct":0,"total":0,"direct_small":0,"total_small":0,"direct_bytes":0,"total_bytes":0})
for r in rows:
    parts=r["path"].split("/")[:-1]; small = B(r)<1024
    dk="."
    ds=["."]+["/".join(parts[:i]) for i in range(1,len(parts)+1)]
    for i,dd in enumerate(ds):
        e=dirs[dd]; e["total"]+=1; e["total_bytes"]+=B(r); e["total_small"]+=small
        if i==len(ds)-1: e["direct"]+=1; e["direct_bytes"]+=B(r); e["direct_small"]+=small
frows=[{"path":k,"depth":str(0 if k=="." else k.count("/")+1),**{a:str(b) for a,b in v.items()}} for k,v in sorted(dirs.items())]
json.dump({"contract":"wf-table/1","source":"files-inventory.md","extracted":"2026-12-08","columns":["path","depth","direct","total","direct_small","total_small","direct_bytes","total_bytes"],"rows":frows},open(os.path.join(OUT,"folders.json"),"w",encoding="utf-8",newline="\n"),ensure_ascii=False,indent=0)
kd={r["path"]:r["kind"] for r in rows}
ir=[]
def add(lst,items):
    for it in items:
        ir.append({"list":lst,"path":it[0],"bytes":str(it[1]),"lines":str(dict((r["path"],r["lines"]) for r in rows)[it[0]]),"kind":kd[it[0]]})
add("over_1000000_bytes",inv["big_over_1MB"]); add("500001_to_1000000_bytes",inv["near_500k_to_1M"]); add("code_over_300_lines",inv["code_over_300_lines"]); add("md_over_8192_bytes",inv["md_over_8192"]); add("repo_root_files",inv["root_files"])
json.dump({"contract":"wf-table/1","source":"files-inventory.md","extracted":"2026-12-08","columns":["list","path","bytes","lines","kind"],"rows":ir},open(os.path.join(OUT,"files-inventory.json"),"w",encoding="utf-8",newline="\n"),ensure_ascii=False,indent=0)
kc=collections.Counter(r["kind"] for r in rows)
print(len(rows),len(set(paths)),dict(kc),len(frows))
