"""Writes the map files. Rooms are carved from rectangles and walls grow around them."""
import json, math, random, os
OUT = os.path.join(os.path.dirname(__file__), "../game/content/base/maps/")

def carve(w, h, rects):
    g = [[" "] * w for _ in range(h)]
    for x, y, rw, rh, c in rects:
        for j in range(y, y + rh):
            for i in range(x, x + rw):
                g[j][i] = c
    out = [r[:] for r in g]
    for y in range(h):
        for x in range(w):
            if g[y][x] == " " and any(0 <= y + b < h and 0 <= x + a < w and g[y + b][x + a] != " " for a in (-1, 0, 1) for b in (-1, 0, 1, 2)):
                out[y][x] = "#"
    return out

def save(file, grid, **kw):
    kw["rows"] = ["".join(r) for r in grid]
    with open(OUT + file + ".json", "w") as f:
        json.dump(kw, f, indent=1)

E = lambda t, x, y, **k: dict(type=t, x=x, y=y, **k)
prop = lambda s, x, y, **k: E("prop", x, y, sprite=s, **k)

# ---- The Understudy
g = carve(37, 36, [(13, 3, 11, 6, "."), (17, 9, 3, 17, ","), (4, 11, 11, 6, "l"), (22, 11, 11, 6, "_"), (4, 20, 11, 5, "b"), (22, 20, 11, 5, "_"),
                   (10, 27, 17, 7, "="), (15, 13, 2, 2, ","), (20, 13, 2, 2, ","), (15, 22, 2, 2, ","), (20, 22, 2, 2, ","), (17, 25, 3, 2, ",")])
ents = [
    prop("helm", 18, 3, talk=[["", "helm"]], light="7fe0ff", w=3, label="Helm"),
    prop("console", 14, 3, light="7fe0ff"), prop("console", 22, 3, light="ffb060"), prop("chair", 18, 5), prop("chair", 15, 5), prop("chair", 21, 5),
    prop("plaque", 16, 2, talk=[["", "plaque"]], solid=False, wall=True, label="Plaque"),
    E("npc", 16, 6, sprite="thackeray", id="thackeray", **{"if": "!captain_gone"}, talk=[["", "intro_2"]], face=0),
    E("npc", 20, 6, sprite="ottoline", id="ottoline", talk=[["", "ottoline_1"]], light="ffe2a8", label="Ottoline"),
    prop("bench", 5, 11, light="d08bff", w=2), prop("bench", 8, 11, light="b0ff6a", w=2), prop("tank", 12, 11, light="8fd8ff"), prop("tank", 13, 11, light="8fd8ff"), prop("shelf", 4, 15), prop("crate", 13, 16),
    E("npc", 8, 13, sprite="wren", id="wren", label="Dr. Kowalczyk", talk=[["won", "wren_3"], ["studied", "wren_2"], ["has_alloy", "wren_study"], ["quest:survey:3", "wren_wait"], ["", "wren_1"]]),
    prop("oven", 23, 11, light="ff9a4a", talk=[["", "oven"]], w=2, label="Oven"), prop("counter", 26, 11, w=2), prop("counter", 28, 11, w=2), prop("table", 27, 14, w=2), prop("stool", 26, 15), prop("stool", 30, 14), prop("plant", 32, 11), prop("plant", 32, 16),
    E("npc", 25, 13, sprite="bao", id="bao", label="Sergeant Adeyemi", talk=[["won", "bao_3"], ["has_alloy", "bao_2"], ["", "bao_1"]]),
    E("npc", 30, 22, sprite="idris", id="idris", label="Idris Vane", talk=[["won", "idris_3"], ["", "idris_1"]]),
    prop("bunk", 24, 20, talk=[["", "bunk"]], label="Your bunk", w=2), prop("bunk", 27, 20, w=2), prop("bunk", 30, 20, w=2), prop("locker", 32, 20), prop("locker_glow", 22, 20, talk=[["", "locker"]], label="Locker", **{"if": "!locker_open"}), prop("locker", 22, 20, **{"if": "locker_open"}), prop("lamp", 32, 24, light="ffc890"),
    prop("chalk", 9, 19, solid=False, wall=True, **{"if": "!rooms_built"}), E("zone", 8, 22, id="bay", talk=[["", "bay"]], label="Empty bay", **{"if": "!rooms_built"}), prop("crate", 4, 24, **{"if": "!rooms_built"}), prop("crate", 14, 20, **{"if": "!rooms_built"}),
    prop("anvil", 9, 22, light="ff9a4a", talk=[["", "room_workshop"]], label="Workshop", **{"if": "room:workshop"}), prop("forge", 6, 20, light="ff7a3a", w=2, **{"if": "room:workshop"}), prop("rack", 12, 20, w=2, **{"if": "room:workshop"}), prop("bench", 9, 20, light="ffb060", w=2, **{"if": "room:workshop"}),
    prop("bed", 6, 21, talk=[["", "room_infirmary"]], label="Infirmary", light="8fe0d8", w=2, **{"if": "room:infirmary"}), prop("bed", 9, 21, w=2, **{"if": "room:infirmary"}), prop("tank", 13, 20, light="8fe0d8", **{"if": "room:infirmary"}), prop("shelf", 4, 20, **{"if": "room:infirmary"}), prop("plant", 14, 24, **{"if": "room:infirmary"}),
    prop("lamp", 11, 27, light="ffb070"), prop("lamp", 25, 27, light="ffb070"), prop("crate", 11, 32), prop("crate", 12, 33), prop("crate", 11, 33), prop("crate", 25, 32), prop("crate", 25, 33), prop("barrel", 24, 33), prop("barrel", 26, 30),
    prop("console", 23, 27, light="ffc65a", talk=[["", "rehearsal"]], label="Rehearsal console", **{"if": "!boarded"}), prop("console", 23, 27, light="ffc65a", talk=[["", "rehearsal"]], label="Rehearsal console", **{"if": "won"}),
    prop("airlock", 18, 26, solid=False, wall=True) if False else prop("lamp", 13, 8, light="7fb0ff"), prop("lamp", 23, 8, light="7fb0ff"),
    E("enemy", 15, 29, id="cargo_drones", encounter="cargo_drones", sprite="drone", path=[[15, 29], [13, 31], [21, 31], [21, 29]], **{"if": ["boarded", "!won"]}),
    E("boss", 18, 31, sprite="adjudicator", id="boss", talk=[["", "boss_before"]], label="Adjudicator", light="d08bff", **{"if": ["boarded", "!won"]}),
]
save("understudy", g, name="The Understudy", theme="ship", music="ship", ambient="5c6a94", entities=ents,
     spawns={"start": [18, 7], "airlock": [18, 24], "helm": [18, 5], "bay": [13, 23]}, on_enter=[["!captain_gone", "intro"]])

# ---- Lull: the moor
random.seed(11)
W, H = 46, 40
g = [["R"] * W for _ in range(H)]
path = [(23, 36), (22, 30), (14, 26), (12, 19), (20, 16), (31, 18), (35, 11), (24, 8), (23, 4)]
side = [(31, 18), (39, 22), (38, 30)], [(12, 19), (6, 14), (6, 9)], [(22, 30), (32, 31)]
def blob(x, y, r):
    for j in range(H):
        for i in range(W):
            d = math.hypot(i - x, (j - y) * 1.15) + math.sin(i * 1.7 + j) * 0.5
            if d < r and 1 < i < W - 2 and 2 < j < H - 2:
                g[j][i] = "g"
def walk(p, r):
    for (a, b), (c, d) in zip(p, p[1:]):
        n = int(math.hypot(c - a, d - b)) + 1
        for k in range(n + 1):
            blob(a + (c - a) * k / n, b + (d - b) * k / n, r)
walk(path, 2.7)
for s in side: walk(s, 2.2)
for x, y, r in [(23, 35, 4.2), (13, 22, 4.6), (33, 14, 5), (24, 8, 4.4), (39, 27, 4), (6, 11, 3.4)]: blob(x, y, r)
base = [r[:] for r in g]
for x, y, r in [(11, 24, 1.9), (34, 15, 2.1), (40, 29, 1.7), (25, 33, 1.4), (17, 18, 1.2), (28, 9, 1.5)]:
    for j in range(H):
        for i in range(W):
            if base[j][i] == "g" and math.hypot(i - x, j - y) < r: g[j][i] = "w"
taken = {(18, 27), (23, 36), (22, 34), (23, 4), (23, 3)}
trees = []
for j in range(3, H - 2):
    for i in range(2, W - 2):
        if g[j][i] == "g" and any(g[j + b][i + a] == "R" for a, b in ((1, 0), (-1, 0), (0, -1))) and random.random() < 0.34 and all(abs(i - a) + abs(j - b) > 2 for a, b in taken | {(6, 8), (38, 31), (32, 31), (6, 10)}):
            trees.append(prop(random.choice(["stalk", "stalk2", "rock", "fern", "fern"]), i, j)); 
for t in trees:
    if t["sprite"] in ("stalk", "stalk2") and random.random() < 0.6: t["light"] = random.choice(["7ff0c0", "8fd0ff"])
    if t["sprite"] == "fern": t["solid"] = False
for x in (21, 25): trees.append(prop("pillar", x, 5, light="d08bff"))
ents = trees + [
    prop("pod", 25, 36, talk=[["", "pod"]], light="ffd890", w=2, label="Landing pod"),
    prop("stone", 18, 27, talk=[["", "moor_stone"]], light="d08bff", label="Standing stone"),
    prop("cache", 6, 9, talk=[["", "moor_cache"]], light="b0ff8a", label="Velmoor cache", **{"if": "!cache_done"}),
    E("chest", 38, 31, id="moor_chest", items=[["patch_kit", 1], ["ferrite", 3]], label="Supply crate"),
    E("chest", 32, 31, id="moor_chest2", items=[["coolant_can", 1]], label="Supply crate"),
    E("enemy", 14, 23, id="moor_drones", encounter="moor_drones", sprite="drone", path=[[15, 22], [11, 20], [15, 20]]),
    E("enemy", 32, 17, id="moor_bailiff", encounter="moor_bailiff", sprite="bailiff", path=[[31, 17], [35, 11], [30, 12]]),
    E("enemy", 24, 9, id="moor_squall", encounter="vault_squall", sprite="squall", path=[[21, 9], [26, 7], [23, 11]]),
    E("exit", 23, 4, map="lull_vault", spawn="start", label="Vault", sprite="gate"),
]
save("lull_moor", g, name="Lull, the Eleven-Minute Moor", theme="moor", music="moor", ambient="6b8f94", fog=0.55, entities=ents,
     spawns={"start": [23, 35], "vault": [23, 6]}, on_enter=[["!seen_moor", "moor_arrive"]], seen="seen_moor")

# ---- The Tide Vault
g = carve(40, 34, [(15, 25, 9, 6, "v"), (18, 20, 3, 5, "v"), (13, 12, 13, 8, "v"), (4, 14, 9, 4, "v"), (3, 8, 7, 7, "v"), (26, 14, 6, 3, "v"), (31, 11, 6, 7, "v"), (18, 10, 3, 2, "v"), (12, 3, 15, 7, "v")])
ents = [
    prop("pillar", 15, 26, light="d08bff"), prop("pillar", 23, 26, light="d08bff"), prop("pillar", 14, 13, light="8fd0ff"), prop("pillar", 24, 13, light="8fd0ff"), prop("pillar", 14, 18), prop("pillar", 24, 18),
    E("chime", 16, 14, id="low", sprite="chime_low", label="Low chime", light="6f8fff"), E("chime", 19, 15, id="mid", sprite="chime_mid", label="Middle chime", light="a08bff"), E("chime", 22, 14, id="high", sprite="chime_high", label="High chime", light="ff9ae0"),
    E("gate", 18, 11, w=3, sprite="tone_door", talk=[["", "tune_door"]], label="Listening door", light="d08bff", **{"if": "!tune_open"}),
    E("gate", 30, 14, w=1, h=3, sprite="wood_door", talk=[["", "box_door"]], label="Door number 7", light="ffc65a", **{"if": "!box_open"}),
    prop("opera_seat", 34, 12, talk=[["", "box_seat"]], label="Velvet seat", light="ffc65a"), prop("rail", 32, 16, w=2), prop("rail", 34, 16, w=2), prop("lamp", 36, 11, light="ffc890"),
    E("chest", 4, 9, id="vault_chest", items=[["jolt", 1], ["emberglass", 1], ["coldsalt", 1]], label="Hask strongbox"),
    E("chest", 13, 4, id="core_chest", items=[["patch_kit", 2]], label="Hask strongbox"),
    prop("pillar", 3, 13, light="8fd0ff"), prop("rubble", 9, 9), prop("rubble", 12, 16), prop("rubble", 25, 9),
    E("enemy", 6, 12, id="vault_patrol", encounter="vault_patrol", sprite="drone", path=[[6, 12], [8, 15], [5, 15]]),
    E("enemy", 19, 7, id="vault_guard", encounter="vault_guard", sprite="bailiff", path=[[16, 7], [22, 7]]),
    prop("tide", 19, 4, talk=[["", "core"]], light="5fc8ff", label="The held tide", w=2, big=True), prop("pillar", 15, 4, light="5fc8ff"), prop("pillar", 24, 4, light="5fc8ff"),
    E("exit", 19, 30, map="lull_moor", spawn="vault", label="Way out", sprite="exit"),
]
save("lull_vault", g, name="The Tide Vault", theme="vault", music="vault", ambient="6a5f94", entities=ents,
     spawns={"start": [19, 28]}, on_enter=[["!seen_vault", "vault_enter"]], seen="seen_vault")
for n in ("understudy", "lull_moor", "lull_vault"):
    print(n); print("\n".join(json.load(open(OUT + n + ".json"))["rows"]))
