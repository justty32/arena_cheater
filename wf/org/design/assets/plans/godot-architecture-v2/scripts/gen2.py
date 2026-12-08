"""Classic table + deps, facade table, AI rewrite table. Run from repo root."""
import json, re, collections, importlib.util, sys
spec = importlib.util.spec_from_file_location("g", "wf/org/design/assets/plans/godot-architecture-v2/scripts/gen.py")
sys.argv = ["x"]
import io, contextlib
buf = io.StringIO()
with contextlib.redirect_stdout(buf):
    g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
OUT, DATE = g.OUT, g.DATE

def dump(name, source, columns, rows, **extra):
    d = {"contract": "wf-table/1", "source": source, "extracted": DATE, "columns": columns, "rows": rows}
    d.update(extra)
    json.dump(d, open(OUT + name, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)

# ---------------- classic ----------------
CM = {k: "src/sim/classic/%s.gd" % k for k in ["engine", "units", "brain", "combat", "grid"]}
CM["sim_base"] = "src/sim/common/sim_base.gd"
C = {}
def cput(names, mod, expo="internal", note="", rename=None):
    for n in names.split():
        C[n] = [mod, rename or n, expo, note]
cput("BOARD_SIZE", "grid", "ui", "engine 以 const BOARD_SIZE = Grid.BOARD_SIZE 轉發（classic_board、classic_view 讀）")
cput("BATTLE_SPEEDS", "sim_base", "ui", "sim_base.SPEEDS；engine 以 const BATTLE_SPEEDS = SimBase.SPEEDS 轉發", "SPEEDS")
cput("TEAM_NAMES ROLE_NAMES", "units", "ui", "engine 以同名 const 轉發")
cput("DEFAULT_SEED MAX_BATTLE_SECONDS MANA_REGEN STAMINA_REGEN INFLUENCE_REGEN", "engine")
cput("STEP", "sim_base", "internal", "engine 保留 const STEP = SimBase.STEP")
cput("CHEAT_COST CHEAT_HEAL CHEAT_STAMINA", "engine", "ui")
cput("MANA_COST STAMINA_COST", "brain")
cput("EPSILON", "units", note="engine 與 combat 都用；engine 以 const EPSILON = Units.EPSILON 轉發")
cput("STATS DUEL_POSITIONS MELEE_POSITIONS", "units")
cput("DIRECTIONS", "grid")
cput("create_battle toggle_battle advance_battle use_cheat", "engine", "ui", "實例方法，UI 與測試直接呼叫")
cput("_check_outcome _step_battle", "engine", note="實例私有，留 engine")
cput("idle_action random add_event create_units", "units")
cput("_find_unit", "units", rename="find_unit", note="私有改公開")
cput("_format_amount", "units", rename="format_amount", note="私有改公開（engine.use_cheat、combat.apply_damage 用）")
cput("choose_action finish_action", "brain")
cput("roll_damage apply_damage launch_projectile advance_projectiles", "combat")
cput("distance has_line_of_sight can_reach_target next_step", "grid")
C["random"][3] = "改用 SimBase.next_uint(state.rng)；鍵仍為 rng"

items = g.parse("src/Classic/battle_engine.gd")
crow, cedges = [], collections.defaultdict(set)
for it in items:
    n = it["name"]; mod, new, expo, note = C[n]
    body = g.strip(it["body"].split("\n", 1)[1]) if "func" in it["kind"] else g.strip(it["body"].split("=", 1)[1]) if "=" in it["body"] else ""
    calls = set(m.group(1) for m in re.finditer(r'(?<![.\w])([A-Za-z_]\w*)\b', body) if m.group(1) in C and m.group(1) != n)
    for c in calls:
        if C[c][0] != mod:
            cedges[(mod, C[c][0])].add(n + "→" + c)
    crow.append({"id": "C%03d" % (len(crow) + 1), "src": "src/Classic/battle_engine.gd", "line": str(it["line"]),
                 "kind": it["kind"], "name": n, "module": CM[mod], "new_name": new,
                 "renamed": "私有改公開" if n.startswith("_") and not new.startswith("_") else "",
                 "exposure": expo, "static": "否（engine 實例）" if mod == "engine" and "func" in it["kind"] else ("是" if "func" in it["kind"] else ""),
                 "calls": " ".join(sorted(calls)), "note": note})
for n, (mod, new, expo, note) in C.items():
    if expo == "ui" and mod != "engine":
        cedges[("engine", mod)].add("轉發 " + n)
cnodes = sorted(set(C[n][0] for n in C))
corder, ccyc = g.topo(cedges, cnodes)
dump("classic-functions.json", "classic.md", ["id", "src", "line", "kind", "name", "module", "new_name", "renamed", "exposure", "static", "calls", "note"], crow)
dump("classic-deps.json", "classic.md", ["id", "from", "to", "via"],
     [{"id": "K%02d" % (i + 1), "from": a, "to": b, "via": "；".join(sorted(v))} for i, ((a, b), v) in enumerate(sorted(cedges.items()))],
     topo_order=corder, cycle_nodes=ccyc)
print("classic rows", len(crow), "funcs", sum(1 for r in crow if "func" in r["kind"]), "const", sum(1 for r in crow if r["kind"] == "const"),
      "edges", len(cedges), "order", corder, "cycle", ccyc)

# ---------------- facade ----------------
UI = "advance_arena area_spell_targets balance can_use_cards cards choose_deliberation configure_match create_arena find_payment is_resolving_arena known_upcoming_cards payment_status play_card preview_throw_contact redraw_stones throw_origin throw_profiles toggle_arena validate_card_play".split()
TEST = "COLORS Policy STEP _card_fighter act advance_arrows advance_control advance_items advance_opponents advance_traps apply_dung_status apply_health_damage arena_radius attack_damage can_equip can_pay_cost damage_fighter distance draw_card draw_stones equip fire_arrow format_hp has_buff hit hypot2 is_area_spell_target is_throwable_target keep_deliberation_paused load_balance match_options place_trap separate_fighters spike_pit_radius swept_circle_time sync_stamina throw_target_radius trap_movement_start".split()
sigs = {}
for f in g.CHAIN:
    for it in g.parse("src/Core/%s.gd" % f):
        sigs[it["name"]] = it["body"].split("\n", 1)[0].strip()
need = {r["name"]: r["needs_ctx"] for r in json.load(open(OUT + "core-functions.json", encoding="utf-8"))["rows"]}
USED = {"advance_arena": "arena_view:261；packed.gd", "area_spell_targets": "arena_hand:185；field_aim:73", "balance": "arena_field:81；arena_text:71",
        "can_use_cards": "arena_hand:136,230", "cards": "arena_hand、hand_cards、arena_text", "choose_deliberation": "arena_hand:209",
        "configure_match": "arena_match_setup:75", "create_arena": "arena_view:110,135；arena_match_setup:70", "find_payment": "arena_hand:130,148；hand_cards:34",
        "is_resolving_arena": "arena_view:285；arena_hand:288", "known_upcoming_cards": "arena_hand:290", "payment_status": "arena_hand:260",
        "play_card": "arena_hand:187", "preview_throw_contact": "field_aim:77", "redraw_stones": "arena_hand:168", "throw_origin": "field_effects:46",
        "throw_profiles": "field_aim:81", "toggle_arena": "arena_view:198,212", "validate_card_play": "arena_hand:179；field_aim:53；integration_controls:86"}
frows = []
def target(n):
    mod, new, expo, note = g.P[n]
    return g.M[mod].split("/")[-1][:-3] + "." + new
for sec, names in (("公開 API", UI), ("測試相容轉發", TEST)):
    for n in names:
        mod = g.P[n][0]
        kind = "const" if n.isupper() or n == "Policy" else ("屬性" if n in g.FIELDS else "方法")
        if n == "Policy":
            impl = "const Policy = preload(\"res://src/sim/arena/opponents/policy.gd\")"
        elif kind == "const":
            impl = "const %s = %s" % (n, target(n).replace("sim_base", "SimBase").replace("stones", "Stones"))
        elif kind == "屬性":
            impl = "var %s: get: return ctx.%s" % (n, n)
        elif mod == "engine":
            impl = "engine 本身實作"
        else:
            sig = sigs[n]
            args = re.sub(r'^func \w+\((.*)\).*$', r'\1', sig)
            names_only = ", ".join(a.split(":")[0].split("=")[0].strip() for a in args.split(",") if a.strip())
            pre = "ctx, " if need.get(n) == "是" else ""
            ret = "" if "-> void" in sig else "return "
            impl = "%s → %s%s(%s%s)" % (sig.rstrip(":"), ret, target(n).replace(".gd", ""), pre, names_only)
        frows.append({"id": "F%02d" % (len(frows) + 1), "section": sec, "member": n, "kind": kind,
                      "target": target(n) if mod != "engine" else "engine", "impl": impl,
                      "used_by": USED.get(n, "tests/GodotCore（見 tmp 掃描）")})
frows.append({"id": "F%02d" % (len(frows) + 1), "section": "公開 API（新增）", "member": "ctx", "kind": "屬性", "target": "config.gd 實例",
              "impl": "var ctx（_init 內 Config.new(source)）", "used_by": "測試改呼 Policy 時傳 engine.ctx"})
for n in ["create_battle", "toggle_battle", "advance_battle", "use_cheat", "BATTLE_SPEEDS", "BOARD_SIZE", "CHEAT_COST", "CHEAT_HEAL", "CHEAT_STAMINA", "ROLE_NAMES", "TEAM_NAMES"]:
    frows.append({"id": "F%02d" % (len(frows) + 1), "section": "經典公開 API", "member": n, "kind": "const" if n.isupper() else "方法",
                  "target": C[n][0] + "." + C[n][1], "impl": C[n][3] or "engine 本身實作",
                  "used_by": "classic_view、classic_display、classic_board；tests/GodotCore/classic.gd、parity.gd"})
dump("facade.json", "ctx-facade.md", ["id", "section", "member", "kind", "target", "impl", "used_by"], frows)
print("facade", collections.Counter(r["section"] for r in frows))

# ---------------- AI rewrite ----------------
cnt = collections.Counter()
for f in g.AI:
    for m in re.finditer(r'\bengine\.(\w+)', g.show("src/Core/%s.gd" % f)):
        cnt[m.group(1)] += 1
AIMAP = {"balance": "ctx.balance", "throw_profiles": "ctx.throw_profiles", "cards": "ctx.cards", "throw_origin": "ctx.throw_origin",
         "spike_pit_radius": "ctx.spike_pit_radius", "STEP": "SimBase.STEP", "COLORS": "Stones.COLORS",
         "distance": "Geometry.distance(a, b)", "swept_circle_time": "Geometry.swept_circle_time(...)", "is_throwable_target": "Geometry.is_throwable_target(ctx, card, point)",
         "is_trap_target": "Geometry.is_trap_target(ctx, card, point)", "area_spell_targets": "Geometry.area_spell_targets(ctx, fighters, card, point)",
         "can_equip": "Equipment.can_equip(fighter, weapon)", "attack_damage": "Damage.attack_damage(ctx, fighter)", "has_buff": "Status.has_buff(fighter, kind)",
         "hundredths": "Feedback.hundredths(value)", "_position_at": "Throws.position_at(item, time)", "_card_fighter": "CardPlay.card_fighter(state, target)",
         "validate_card_play": "CardPlay.validate_card_play(ctx, state, hand_card_id, target, stone_ids)", "known_upcoming_cards": "Deck.known_upcoming_cards(state)"}
arows = []
for n, c in cnt.most_common():
    arows.append({"id": "R%02d" % (len(arows) + 1), "member": "engine." + n, "count": str(c), "rewrite": AIMAP[n],
                  "kind": "ctx 欄位" if AIMAP[n].startswith("ctx.") else ("常數" if n.isupper() else ("私有改公開" if n.startswith("_") else "規則函式"))})
arows.append({"id": "R%02d" % (len(arows) + 1), "member": "參數 engine（四檔全部 static func 的首參）", "count": "27 個函式",
              "rewrite": "改名 ctx；policy._options 原有的 ctx 參數改名 context", "kind": "簽名"})
dump("ai-rewrite.json", "ai-and-tests.md", ["id", "member", "count", "rewrite", "kind"], arows, total_engine_refs=sum(cnt.values()))
print("ai kinds", len(cnt), "refs", sum(cnt.values()))

# ---------------- size estimate ----------------
size = collections.Counter()
for f in g.CHAIN + ["arena_catalog"] + list(g.AI):
    for it in g.parse("src/Core/%s.gd" % f):
        mod = g.P[it["name"]][0] if f in g.CHAIN + ["arena_catalog"] else g.AIP[it["name"]]
        size[mod] += len(it["body"].rstrip(chr(10)).split(chr(10)))
size["engine"] += 2 * (len(UI) + len(TEST)) + 20
for it in items:
    size["classic/" + C[it["name"]][0]] += len(it["body"].rstrip(chr(10)).split(chr(10)))
print("size", sorted(size.items(), key=lambda x: -x[1]))
