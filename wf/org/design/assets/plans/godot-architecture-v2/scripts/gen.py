"""Generate wf-table/1 json for the v2 refinement and verify dependency acyclicity.

Run from repo root: py -B wf/org/design/assets/plans/godot-architecture-v2/scripts/gen.py
Reads HEAD sources only; writes json files next to the plan README.
"""
import json, re, subprocess, sys, collections

OUT = "wf/org/design/assets/plans/godot-architecture-v2/"
DATE = "2026-12-08"
SRC = "plan README"

def show(path):
    return subprocess.run(["git", "show", "HEAD:" + path], capture_output=True, text=True, encoding="utf-8").stdout

DECL = re.compile(r'^(static )?func (\w+)|^const (\w+)|^var (\w+)')

def parse(path):
    lines = show(path).split("\n")
    items = []
    for i, l in enumerate(lines, 1):
        m = DECL.match(l)
        if m:
            if m.group(2):
                items.append({"kind": "static func" if m.group(1) else "func", "name": m.group(2), "line": i})
            elif m.group(3):
                items.append({"kind": "const", "name": m.group(3), "line": i})
            else:
                items.append({"kind": "var", "name": m.group(4), "line": i})
    for k, it in enumerate(items):
        end = items[k + 1]["line"] - 1 if k + 1 < len(items) else len(lines)
        it["body"] = "\n".join(lines[it["line"] - 1:end])
    return items

M = {  # module key -> path
    "sim_base": "src/sim/common/sim_base.gd", "catalog": "src/sim/arena/catalog.gd",
    "config": "src/sim/arena/config.gd", "setup": "src/sim/arena/setup.gd", "engine": "src/sim/arena/engine.gd",
}
for r in ["feedback", "geometry", "stones", "status", "equipment", "outcome", "damage", "combat",
          "deck", "traps", "throws", "card_play"]:
    M[r] = "src/sim/arena/rules/%s.gd" % r
for o in ["roster", "turn", "policy", "tactics", "candidates", "resources"]:
    M[o] = "src/sim/arena/opponents/%s.gd" % o

FIELDS = ["balance", "cards", "arena_radius", "spike_pit_radius", "throw_target_radius",
          "throw_origin", "throw_profiles", "redraw_cooldown"]

# name -> (module, new_name, exposure, note)   exposure: ui / test / internal
P = {}
def put(names, mod, expo="internal", note="", rename=None):
    for n in names.split():
        P[n] = [mod, rename or n, expo, note]

# arena_shared
put("Catalog", "config", note="preload 常數")
put("DEFAULT_PATH", "config", note="值沿用 S1 之後 arena_shared.gd:4 的路徑")
put("COLORS", "stones", "test", "engine 以 const COLORS = Stones.COLORS 轉發")
put("DUNG_TICK_EPSILON", "status")
put("JS_EPSILON", "feedback")
for f in FIELDS:
    P[f] = ["config", f, "internal", "ctx 欄位；engine 以唯讀屬性轉發"]
P["balance"][2] = P["cards"][2] = P["throw_origin"][2] = P["throw_profiles"][2] = "ui"
for f in ["arena_radius", "spike_pit_radius", "throw_target_radius"]:
    P[f][2] = "test"
put("_init", "config", note="Config._init(source)；engine._init(source) 內建 ctx = Config.new(source)")
put("load_balance", "config", "test", "改 static")
put("next_uint", "sim_base", note="與經典 LCG 共用")
put("random", "stones", note="arena 專用鍵 randomState；放在最低的使用者 stones")
put("draw_stones", "stones", "test")
put("distance hypot2 swept_circle_time", "geometry", "test")
put("_within", "geometry", rename="within", note="私有改公開（combat 也用）")
put("is_throwable_target is_area_spell_target", "geometry", "test")
put("is_trap_target", "geometry", note="validate 與 AI 用")
put("area_spell_targets", "geometry", "ui")
put("has_pending_dung_tick", "status", note="原以 Callable 傳給 any()，改 lambda")
put("has_pending_dung_damage", "status", note="engine._step 用")
put("is_resolving_arena", "outcome", "ui")
put("hundredths", "feedback", note="AI 用")
put("format_hp", "feedback", "test")
# arena_damage
put("arena_log effect", "feedback")
put("has_buff sync_stamina apply_dung_status advance_control", "status", "test")
put("clamp_fighter", "geometry", note="status、damage、combat 共用，放幾何")
put("advance_dung_damage", "damage", note="不能放 status：會呼叫 apply_health_damage，否則 status↔damage 成環")
put("attack_damage damage_fighter apply_health_damage", "damage", "test")
put("launch_fighter", "damage")
# arena_combat
put("fire_arrow advance_arrows hit act separate_fighters", "combat", "test")
# arena_items
put("TRAP_CLOCK_EPSILON", "traps")
put("is_two_handed", "equipment")
put("can_equip equip", "equipment", "test")
put("_shuffle_cards", "deck", rename="shuffle_cards", note="私有改公開（roster 用）")
put("_take_top_card", "deck", rename="take_top_card", note="私有改公開（card_play 用）")
put("_add_hand_card", "deck", rename="add_hand_card", note="私有改公開（card_play 用）")
put("_hand_card_index", "deck", rename="hand_card_index", note="私有改公開（card_play 用）")
put("_spend_card", "deck", rename="spend_card", note="私有改公開（card_play 用）")
put("draw_card", "deck", "test")
put("reveal_upcoming_cards initialize_cards consume_card", "deck")
put("known_upcoming_cards", "deck", "ui")
put("can_use_cards", "card_play", "ui")
put("find_payment payment_status", "stones", "ui")
put("can_pay_cost", "stones", "test")
put("begin_deliberation _card_rejection", "card_play")
put("choose_deliberation redraw_stones validate_card_play play_card", "card_play", "ui")
put("keep_deliberation_paused", "card_play", "test")
put("_card_fighter", "card_play", "test", "私有改公開 card_fighter；engine 保留 _card_fighter 測試相容轉發", rename="card_fighter")
put("_launch_item", "throws", rename="launch_item", note="私有改公開（card_play 用）")
put("place_trap trap_movement_start advance_traps", "traps", "test")
put("_trap_step_point _trigger_trap", "traps")
# arena_throws
put("_throw_hit_time _previous_time _throw_record _land_item _contact_before _flight_contacts _hit_with_item _try_pickup", "throws")
put("preview_throw_contact", "throws", "ui")
put("_position_at", "throws", rename="position_at", note="私有改公開（candidates 用）")
put("advance_items", "throws", "test")
P["_contact_before"][3] = "原以 Callable 傳給 sort_custom，改 lambda"
# arena_opponents
put("Policy", "turn", "test", "turn 內 preload；engine 另留 const Policy 測試相容")
put("INTERVAL", "roster")
put("RESOURCES WORLD", "turn")
put("match_options", "roster", "test")
put("configure_match", "roster", "ui")
put("advance_opponents", "turn", "test")
put("_opponent_turn", "turn", note="同檔私有，改 static")
# arena_engine
put("STEP", "sim_base", "test", "engine 以 const STEP = SimBase.STEP 轉發")
put("SPECIES", "setup")
put("create_arena", "setup", "ui", "engine 轉發，預設 seed 73021 保留")
put("toggle_arena advance_arena", "engine", "ui")
put("_step", "engine")
put("_compare_hp", "outcome", rename="compare_hp")
put("_finish", "outcome", rename="finish")
# catalog
put("SCHEMA build_cards", "catalog", note="metadata.gd 讀 SCHEMA")

AI = {"arena_opponent_policy": "policy", "arena_opponent_tactics": "tactics",
      "arena_opponent_geometry": "candidates", "arena_opponent_resources": "resources"}
AIP = {}
for f, mod in AI.items():
    for it in parse("src/Core/%s.gd" % f):
        AIP[it["name"]] = mod
AIP["Resources"] = AIP["Geometry"] = AIP["Tactics"] = "policy"
AIEXPO = {"choose_offer": "test", "choose": "test"}
AIREN = {}

CHAIN = ["arena_shared", "arena_damage", "arena_combat", "arena_items", "arena_throws", "arena_opponents", "arena_engine"]
ALLNAMES = set(P)

def strip(body):
    body = re.sub(r'"(?:[^"\\]|\\.)*"', '""', body)
    return re.sub(r'#[^\n]*', '', body)

def needs_scan(body, own):
    calls = set()
    body = strip(body)
    for m in re.finditer(r'(?<![.\w])([A-Za-z_]\w*)\b', body):
        n = m.group(1)
        if n in P and n != own:
            calls.add(n)
    for m in re.finditer(r'\b(Catalog|Policy)\.(\w+)', body):
        calls.discard(m.group(1))
        calls.add(("@" if m.group(1) == "Policy" else "") + m.group(2))
    return calls

rows, edges = [], collections.defaultdict(set)
func_mod, func_calls = {}, {}
for f in CHAIN + ["arena_catalog"]:
    for it in parse("src/Core/%s.gd" % f):
        n = it["name"]
        mod, new, expo, note = P[n]
        body = it["body"].split("\n", 1)[1] if it["kind"] in ("func", "static func") else ""
        calls = needs_scan(body, n) if body else set()
        if 'call("can_equip"' in body:
            calls.add("can_equip")  # string call at arena_combat.gd:103
        if f == "arena_catalog":
            calls = set()  # balance/cards there are a parameter and a local
        if n == "Policy":
            calls = set()
        func_mod[n] = mod; func_calls[n] = calls
        rows.append({"id": "", "src": "src/Core/%s.gd" % f, "line": str(it["line"]), "kind": it["kind"],
                     "name": n, "module": M[mod], "new_name": new,
                     "renamed": "私有改公開" if n.startswith("_") and not new.startswith("_") else "",
                     "exposure": expo, "needs_ctx": "", "calls": " ".join(sorted(calls)), "note": note})

# AI files: engine.X refs and Module.X refs
ENGMAP = lambda n: n
for f, mod in AI.items():
    for it in parse("src/Core/%s.gd" % f):
        n = it["name"]
        body = strip(it["body"].split("\n", 1)[1]) if "func" in it["kind"] else ""
        calls = set()
        for m in re.finditer(r'\bengine\.(\w+)', body):
            calls.add(m.group(1))
        for m in re.finditer(r'\b(Resources|Geometry|Tactics)\.(\w+)', body):
            calls.add("@" + m.group(2))
        for m in re.finditer(r'(?<![.\w])([A-Za-z_]\w*)\s*\(', body):
            if m.group(1) in AIP and AIP[m.group(1)] == mod and m.group(1) != n:
                calls.add("@" + m.group(1))
        func_mod["@" + n] = mod; func_calls["@" + n] = calls
        newmod = mod
        note = ""
        if n == "Geometry":
            note = "改名 const Candidates；另 preload rules/geometry 為 Geometry"
        if n == "_options":
            note = "參數 ctx（tactics 評估字典）須改名 context，避免與新 ctx 撞名"
        rows.append({"id": "", "src": "src/Core/%s.gd" % f, "line": str(it["line"]), "kind": it["kind"],
                     "name": n, "module": M[newmod], "new_name": "Candidates" if n == "Geometry" else n,
                     "renamed": "", "exposure": AIEXPO.get(n, "internal") if mod == "policy" else "internal",
                     "needs_ctx": "", "calls": " ".join(sorted(calls)), "note": note})

def mod_of(c):
    if c.startswith("@"):
        return AIP[c[1:]]
    if c in func_mod:
        return func_mod[c]
    return P[c][0]

# needs_ctx fixpoint
direct = {k: bool(set(v) & set(FIELDS)) for k, v in func_calls.items()}
changed = True
while changed:
    changed = False
    for k, v in func_calls.items():
        if not direct[k] and any(direct.get(c, False) for c in v if c in direct):
            direct[k] = changed = True
for r in rows:
    key = r["name"] if r["src"].split("/")[-1][:-3] in CHAIN + ["arena_catalog"] else "@" + r["name"]
    if "func" in r["kind"]:
        if r["name"] in ("_init",):
            r["needs_ctx"] = "本身即 ctx"
        elif r["module"].endswith("catalog.gd") or r["name"] == "load_balance":
            r["needs_ctx"] = "否"
        elif r["module"].endswith("engine.gd"):
            r["needs_ctx"] = "用 self.ctx"
        else:
            r["needs_ctx"] = "是" if direct.get(key) else "否"
    for c in r["calls"].split():
        src_mod = mod_of(key)
        dst = mod_of(c)
        if dst != src_mod:
            edges[(src_mod, dst)].add(r["name"] + "→" + c.lstrip("@"))
for i, r in enumerate(rows):
    r["id"] = "A%03d" % (i + 1)

def topo(edges, nodes):
    indeg = {n: 0 for n in nodes}
    adj = collections.defaultdict(set)
    for (a, b) in edges:
        adj[b].add(a); indeg[a] += 1  # b must come before a
    order, q = [], sorted([n for n in nodes if indeg[n] == 0])
    while q:
        n = q.pop(0); order.append(n)
        for a in sorted(adj[n]):
            indeg[a] -= 1
            if indeg[a] == 0:
                q.append(a)
    return order, [n for n in nodes if n not in order]

nodes = sorted(set(M) - {"engine"} | {"engine"})
# engine/setup edges come from rows already (engine funcs mapped to modules); add facade edges
for n, (mod, new, expo, note) in P.items():
    if expo in ("ui", "test") and mod != "engine":
        edges[("engine", mod)].add("轉發 " + n)
edges[("engine", "config")].add("ctx = Config.new(source)")
edges[("config", "catalog")].add("Catalog.build_cards、SCHEMA")
for k in [k for k in edges if k[0] == k[1]]:
    del edges[k]
order, cyc = topo(edges, nodes)

json.dump({"contract": "wf-table/1", "source": "README.md", "extracted": DATE,
           "columns": ["id", "src", "line", "kind", "name", "module", "new_name", "renamed", "exposure", "needs_ctx", "calls", "note"],
           "rows": rows}, open(OUT + "core-functions.json", "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)
dep_rows = [{"id": "E%02d" % (i + 1), "from": a, "to": b, "via": "；".join(sorted(v))} for i, ((a, b), v) in enumerate(sorted(edges.items()))]
json.dump({"contract": "wf-table/1", "source": "deps.md", "extracted": DATE,
           "columns": ["id", "from", "to", "via"], "rows": dep_rows,
           "topo_order": order, "cycle_nodes": cyc},
          open(OUT + "core-deps.json", "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)
print("rows", len(rows), "funcs", sum(1 for r in rows if "func" in r["kind"]),
      "const", sum(1 for r in rows if r["kind"] == "const"), "var", sum(1 for r in rows if r["kind"] == "var"))
print("edges", len(dep_rows), "order", order, "cycle", cyc)

# counter-check: spec-literal placement (advance_dung_damage in status)
alt = collections.defaultdict(set)
for (a, b), v in edges.items():
    alt[(a, b)] |= v
alt[("status", "damage")].add("advance_dung_damage→apply_health_damage")
o2, c2 = topo(alt, nodes)
print("alt(spec-literal status) cycle:", c2)
