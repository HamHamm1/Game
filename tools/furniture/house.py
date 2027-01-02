"""python3 house.py <rooms.json> <name> <out.glb>   A house from inside, after its plan in
godot/data/village/rooms.json (the game reads the same plan for walls and light).

Nothing is painted into a picture of its own: every face gets a shared surface
(surfaces.py) by material name, and its colour with the shade of corners and gaps as vertex
colours. In the plan z points to the front door; here y = -z."""
import json, sys
from kit import *
from kit import _add, _clean, _join, _mats, _only
PLAN = json.load(open(sys.argv[1]))[sys.argv[2]]
W, D = PLAN["size"]; H = PLAN["height"]; CEIL = PLAN["ceiling"]; PL = PLAN["plaster"]; WD = PLAN["wood"]
LINTEL = 1.94
reset(sum(map(ord, sys.argv[2])))
for m in ("wood", "plaster", "tatami", "earth", "stone", "cloth", "fusuma", "glow"): mat(m, (.5, .5, .5))
TILE = {"wood": .9, "plaster": 1.3, "tatami": .9, "earth": 1.6, "stone": 1.1, "cloth": .5, "fusuma": 1, "glow": 1}
shade = lambda c, k: tuple(min(x * k, 1) for x in c)
LIGHT = shade(WD, 1.75); MID = shade(WD, 1.35)


def paint(o, col, vary=.10):
    k = 1 + random.uniform(-vary, vary); o["col"] = [x * k for x in col]; return o


def b(size, at, m, col, vary=.10, bevel=.005, grain=None, rot=(0, 0, 0), hewn=0):
    return paint(box([max(s, .002) for s in size], at, m, rot, bevel, grain, hewn=hewn), col, vary)


def nail(x, y, z, f):
    """An iron cover where a rail is nailed to a post."""
    lathe([(0, 0), (.026, 0), (.024, .004), (.012, .007), (0, .009)], (x, y, z), "wood", 6, (90 if f < 0 else -90, 0, 0), False); paint(parts[-1], (.10, .09, .085), 0)


# --- floors -------------------------------------------------------------------------------
def floor(r):
    x0, z0, x1, z1 = r["rect"]; y0, y1 = -z1, -z0; w, d = x1 - x0, y1 - y0; cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    kind = r["floor"]
    if kind == "earth":
        bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=max(int(w / .4), 2), y_segments=max(int(d / .4), 2), size=.5)
        for v in bm.verts: v.co = (v.co.x * w, v.co.y * d, -.012 + .010 * math.sin(v.co.x * 23) * math.sin(v.co.y * 19 + 1))
        me = bpy.data.meshes.new("e"); bm.to_mesh(me); bm.free(); paint(_add(me, "earth", (cx, cy, 0), smooth=True), (.43, .35, .27), 0)
    elif kind == "stone":
        b((w, d, .02), (cx, cy, -.05), "earth", (.25, .22, .19), bevel=0)
        y = y0; row = 0
        while y < y1 - .01:
            h = min(random.uniform(.42, .58), y1 - y); h = y1 - y if y1 - y - h < .25 else h; x = x0
            while x < x1 - .01:
                l = min(random.uniform(.5, .95), x1 - x); l = x1 - x if x1 - x - l < .3 else l
                b((l - .018, h - .018, .06), (x + l / 2, y + h / 2, -.03 - random.uniform(0, .006)), "stone", (.46, .44, .41), .14, .012); x += l
            y += h
    elif kind == "board":
        along = w >= d; n = max(round((d if along else w) / .21), 1); s = (d if along else w) / n
        for i in range(n):
            a = (y0 if along else x0) + s * (i + .5); lo, hi = (x0, x1) if along else (y0, y1); cut = random.uniform(.3, .7) * (hi - lo) + lo
            for p, q in ((lo, cut), (cut, hi)):
                at = ((p + q) / 2, a, -.02) if along else (a, (p + q) / 2, -.02)
                b((q - p - .003, s - .004, .04) if along else (s - .004, q - p - .003, .04), at, "wood", LIGHT, .13, .003)
    else:   # mats laid in a broken pattern, in a boarded rim
        rim = .12
        for s in (-1, 1):
            b((rim - .004, d, .04), (cx + s * (w / 2 - rim / 2), cy, -.02), "wood", MID, bevel=.003); b((w - rim * 2, rim - .004, .04), (cx, cy + s * (d / 2 - rim / 2), -.02), "wood", MID, bevel=.003)
        mw, md = w - rim * 2, d - rim * 2; gx, gy = max(round(mw / .9), 1), max(round(md / .9), 1); cw, cd = mw / gx, md / gy; used = set()
        for j in range(gy):
            for i in range(gx):
                if (i, j) in used: continue
                across = (i // 2 + j) % 2 == 0
                if across and i + 1 < gx and (i + 1, j) not in used: u, v = 2, 1
                elif j + 1 < gy: u, v = 1, 2
                elif i + 1 < gx and (i + 1, j) not in used: u, v = 2, 1
                else: u, v = 1, 1
                used |= {(i + a, j + c) for a in range(u) for c in range(v)}
                X, Y = cx - mw / 2 + cw * (i + u / 2), cy - md / 2 + cd * (j + v / 2); sx, sy = cw * u - .006, cd * v - .006
                b((sx, sy, .04), (X, Y, -.02), "tatami", (.63, .585, .41), .07, .004, grain=0 if u >= v else 1)
                for s in (-1, 1):
                    if u >= v: b((sx, .034, .042), (X, Y + s * (sy / 2 - .018), -.0195), "cloth", (.10, .13, .15), bevel=.002)
                    else: b((.034, sy, .042), (X + s * (sx / 2 - .018), Y, -.0195), "cloth", (.10, .13, .15), bevel=.002)


# --- walls --------------------------------------------------------------------------------
def panels(a, z0, z1, n, y, low=.0, front=-1):
    """Papered sliding panels between a[0] and a[1]."""
    w = (a[1] - a[0]) / n
    for i in range(n):
        cx = a[0] + w * (i + .5); yy = y + front * (.012 if i % 2 else .034)
        if low: b((w - .05, .018, low), (cx, yy, z0 + low / 2), "wood", MID)
        for s in (-1, 1): b((.035, .03, z1 - z0), (cx + s * (w / 2 - .018), yy, (z0 + z1) / 2), "wood", MID, bevel=.004)
        for z in (z0 + .02, z0 + low + .02, z1 - .02): b((w, .03, .04), (cx, yy, z), "wood", MID, bevel=.004)
        for q in range(1, 4): b((.012, .016, z1 - z0 - low), (cx - w / 2 + w * q / 4, yy, (z0 + low + z1) / 2), "wood", MID, bevel=0)
        for q in range(1, 6): b((w, .015, .012), (cx, yy, z0 + low + (z1 - z0 - low) * q / 6), "wood", MID, bevel=0)
        b((w - .03, .004, z1 - z0 - low), (cx, yy - front * .012, (z0 + low + z1) / 2), "glow", (1, 1, 1), 0, 0)


def wall(a, c, normal_rot, gaps=(), windows=(), door=None, inner=False):
    """From a to c in plan; built along x facing -y and turned. An inner wall has two faces."""
    n0 = len(parts); L = math.dist(a, c); T = .05; h = L / 2
    cuts = sorted([(g[0] - g[1] / 2, g[0] + g[1] / 2, 0, LINTEL, g[2]) for g in gaps] + [(w[0] - w[1] / 2, w[0] + w[1] / 2, {"high": 2.1}.get(w[2], .92 if w[2] == "bars" else .62), 2.7 if w[2] == "high" else 1.88, w[2]) for w in windows if w[2] != "round"]
                  + ([(door - .8, door + .8, 0, 1.88, "door")] if door is not None else []))
    faces = (-1, 1) if inner else (-1,)
    off = .045 if inner else 0                            # half the thickness of an inner wall
    solid = []; x = -h
    for g in cuts: solid.append((x, g[0])); x = g[1]
    solid.append((x, h)); solid = [s for s in solid if s[1] - s[0] > .01]
    def slab(x0, x1, z0, z1):
        b((x1 - x0, off * 2 or T, z1 - z0), ((x0 + x1) / 2, 0 if inner else T / 2, (z0 + z1) / 2), "plaster", PL, .02, 0)
    for s in solid: slab(*s, 0, H)
    for g in cuts:
        if g[2] > 0: slab(g[0], g[1], 0, g[2])
        if inner and g[4] in ("slide", "open") and H - g[3] > .45:
            z0, z1 = LINTEL + .03, H - .12; w = g[1] - g[0]; mid = (g[0] + g[1]) / 2
            for z in (z0 + .015, z1 - .015): b((w, .05, .03), (mid, 0, z), "wood", MID)
            n = int(w / .042)
            for i in range(1, n): b((.011, .022, z1 - z0), (g[0] + w * i / n, 0, (z0 + z1) / 2), "wood", MID, bevel=0)
            for t in (.28, .5, .72): b((w, .014, .010), (mid, .006, z0 + (z1 - z0) * t), "wood", MID, bevel=0)
            b((w, off * 2, .13), (mid, 0, H - .06), "plaster", PL, .02, 0)
        else: slab(g[0], g[1], g[3], H)
    for f in faces:
        y = f * off
        skirt = [s for s in solid] + [(g[0], g[1]) for g in cuts if g[2] > 0]
        for s in skirt:                                   # upright boards below
            n = max(int((s[1] - s[0]) / .22), 1); w = (s[1] - s[0]) / n
            if CEIL != "bamboo":
                for i in range(n): b((w - .001, .018, .47), (s[0] + w * (i + .5), y + f * .009, .3375), "wood", LIGHT, .12, .003)
                b((s[1] - s[0], .04, .05), ((s[0] + s[1]) / 2, y + f * .02, .60), "wood", WD)
            b((s[1] - s[0], .035, .10), ((s[0] + s[1]) / 2, y + f * .0175, .05), "wood", WD)
        b((L, .05, .09), (0, y + f * .025, LINTEL - .02), "wood", WD, bevel=.008, hewn=1.5); b((L, .07, .12), (0, y + f * .035, H - .06), "wood", WD)
        posts = {-h + .055, h - .055}
        for g in cuts:
            if g[4] != "high": posts |= {g[0] - .05, g[1] + .05}
        for p in np.linspace(-h, h, max(round(L / 1.6), 2) + 1)[1:-1]:
            if all(p < g[0] - .4 or p > g[1] + .4 for g in cuts) and all(abs(p - w[0]) > w[1] / 2 + .2 for w in windows if w[2] == "round"): posts.add(p)
        for p in posts:
            if abs(p) < h: b((.11, .085, H), (p, y + f * .0425, H / 2), "wood", WD, .08, .012, hewn=2); nail(p, y + f * .085, LINTEL - .02, f)
    for g in cuts:
        w = g[1] - g[0]; mid = (g[0] + g[1]) / 2; k = g[4]
        if k == "door": panels(g, 0, 1.86, 2, 0, .42)
        elif k == "paper": panels(g, g[2], 1.86, max(round(w / .8), 2), 0)
        elif k in ("bars", "high"):                       # upright bars, light behind
            z0, z1 = g[2], g[3]
            for i in range(int(w / .11) + 1): b((.035, .05, z1 - z0), (g[0] + w * i / int(w / .11), .0, (z0 + z1) / 2), "wood", WD)
            for z in (z0, z1): b((w + .1, .09, .06), (mid, -.02, z), "wood", WD)
            b((w, .004, z1 - z0), (mid, T - .005, (z0 + z1) / 2), "glow", (1, 1, 1), 0, 0)
        elif k == "curtain":                              # noren: cloth in strips, above the head
            n = 3; cw = w / n; rod((g[0], 0, 1.86), (g[1], 0, 1.86), .014, "wood"); paint(parts[-1], MID)
            for i in range(n):
                X = g[0] + cw * i; ph = random.uniform(0, 6)
                o = sheet(lambda u, v: (X + .006 + (cw - .012) * u + .006 * math.sin(v * 5 + ph) * v, (.016 * math.sin(u * 9 + ph) + .010 * math.sin(u * 21 + ph * 2)) * (.25 + .75 * v), 1.872 - (.50 + .006 * math.sin(u * 9 + ph)) * v), "cloth", 18, 9); paint(o, PLAN.get("cloth", (.12, .17, .30)), .03)
        elif k == "slide":                                # two painted panels, pushed aside
            b((w, .10, .03), (mid, 0, -.012), "wood", MID)
            for s, e in ((-1, g[0]), (1, g[1])):
                pw = min(w * .5, .85); cx = e + s * (pw / 2 - .16)
                if abs(cx) + pw / 2 > h: pw = (h - abs(e)) + .14; cx = e + s * (pw / 2 - .14)
                if pw < .3: continue
                y = -(off + .105)
                o = b((pw - .02, .022, 1.86), (cx, y, .94), "fusuma", (1, 1, 1), 0, .003)
                o["span"] = (.02, .49) if s < 0 else (.51, .98)
                for q in (-1, 1): b((.03, .030, 1.88), (cx + q * (pw / 2 - .015), y, .94), "wood", WD)
                for z in (.02, 1.86): b((pw, .030, .03), (cx, y, z), "wood", WD)
                lathe([(0, .002), (.026, .002), (.030, .007), (.036, .007), (.038, 0)], (cx - s * (pw / 2 - .10), y - .011, .92), "wood", 16, (90, 0, 0)); paint(parts[-1], (.12, .10, .08), 0)
    for w in windows:
        if w[2] != "round": continue
        r = w[1] / 2; z = 1.30; x = w[0]
        o = lathe([(0, 0), (r, 0)], (x, -.004, z), "glow", 40, (90, 0, 0)); paint(o, (1, 1, 1), 0)
        n = 40
        for i in range(n):
            t, u = math.tau * i / n, math.tau * (i + 1) / n; rod((x + r * math.cos(t), -.02, z + r * math.sin(t)), (x + r * math.cos(u), -.02, z + r * math.sin(u)), .032, "wood", 6); paint(parts[-1], WD, .04)
        for k in (-.55, -.18, .18, .55):
            e = r * math.sqrt(1 - k * k)
            b((.016, .02, e * 2), (x + k * r, -.018, z), "wood", MID, bevel=0); b((e * 2, .018, .016), (x, -.018, z + k * r), "wood", MID, bevel=0)
    e = Matrix.Translation(((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, 0)) @ Matrix.Rotation(math.radians(normal_rot), 4, "Z")
    for p in parts[n0:]: p.matrix_world = e @ p.matrix_world


for r in PLAN["rooms"]: floor(r)
win = lambda side, s: [(w[1] * s, w[2], w[3]) for w in PLAN["windows"] if w[0] == side]
wall((-W / 2, D / 2), (W / 2, D / 2), 0, windows=win("back", 1))
wall((-W / 2, -D / 2), (W / 2, -D / 2), 180, windows=win("front", -1), door=-PLAN["door"])
wall((-W / 2, -D / 2), (-W / 2, D / 2), 90, windows=win("left", -1))
wall((W / 2, -D / 2), (W / 2, D / 2), -90, windows=win("right", 1))
for w in PLAN.get("walls", []):
    (x0, z0), (x1, z1) = w["from"], w["to"]
    if z0 == z1: wall((x0, -z0), (x1, -z0), 0, [(g[0] - (x0 + x1) / 2, g[1], g[2]) for g in w.get("gaps", [])], inner=True)
    else: wall((x0, -z0), (x0, -z1), 90, [(-(g[0] - (z0 + z1) / 2), g[1], g[2]) for g in w.get("gaps", [])], inner=True)
# where the floor changes without a wall: a sill
R = PLAN["rooms"]
for i, p in enumerate(R):
    for q in R[i + 1:]:
        if p["floor"] == q["floor"]: continue
        P, Q = p["rect"], q["rect"]
        for ax in (0, 1):
            for s, t in ((P[ax], Q[ax + 2]), (P[ax + 2], Q[ax])):
                lo, hi = max(P[1 - ax], Q[1 - ax]), min(P[3 - ax], Q[3 - ax])
                if abs(s - t) < 1e-6 and hi - lo > .05:
                    m = (lo + hi) / 2
                    if ax == 0: b((.13, hi - lo, .06), (s, -m, -.018), "wood", WD, bevel=.01)
                    else: b((hi - lo, .13, .06), (m, -s, -.018), "wood", WD, bevel=.01)
for x, z in PLAN.get("posts", []):
    b((.17, .17, H), (x, -z, H / 2), "wood", WD, .05, .020, hewn=3); b((.26, .26, .06), (x, -z, .01), "stone", (.42, .41, .38), bevel=.015)
# --- overhead
if CEIL == "boards":
    n = int(D / .36)
    for i in range(n): b((W, D / n - .008, .02), (0, -D / 2 + D / n * (i + .5), H + .01), "wood", LIGHT, .12, .004, 0)
    for x in np.linspace(-W / 2, W / 2, max(round(W / 1.0), 2) + 1)[1:-1]: b((.045, D, .05), (x, 0, H - .025), "wood", WD)
elif CEIL == "bamboo":
    n = int(D / .085)
    for i in range(n): rod((-W / 2, -D / 2 + D / n * (i + .5), H + .035), (W / 2, -D / 2 + D / n * (i + .5), H + .035), .041, "wood", 7); paint(parts[-1], (.58, .52, .31), .14)
    for x in np.linspace(-W / 2, W / 2, max(round(W / 1.2), 2) + 1)[1:-1]: rod((x, -D / 2, H - .05), (x, D / 2, H - .05), .06, "wood", 9); paint(parts[-1], WD)
else:                                                     # open to the roof: beams, rafters, thatch
    top = H + W * .20
    for s in (-1, 1):
        L = math.hypot(W / 2, top - H) + .1; a = math.degrees(math.atan2(top - H, W / 2))
        b((L, D, .05), (s * W / 4, 0, (H + top) / 2 + .09), "wood", shade(LIGHT, .8), .02, 0, 1, (0, s * a, 0))
        for y in np.linspace(-D / 2 + .1, D / 2 - .1, max(round(D / .55), 2) + 1): b((L, .07, .09), (s * W / 4, y, (H + top) / 2 + .03), "wood", WD, .12, .012, 0, (0, s * a, 0), hewn=4)
        n = 7
        for i in range(1, n): rod((s * W / 2 * i / n, -D / 2, top - (top - H) * i / n + .055), (s * W / 2 * i / n, D / 2, top - (top - H) * i / n + .055), .018, "wood", 5); paint(parts[-1], (.50, .44, .27))
    for y in (-D / 2, D / 2):                             # the gables
        paint(plate([(-W / 2, y, H - .02), (W / 2, y, H - .02), (W / 2, y, H + .14), (0, y, top + .16), (-W / 2, y, H + .14)], (0, .05, 0), "plaster"), PL, 0)
    for s in (-1, 1): b((.06, D, .22), (s * (W / 2 + .03), 0, H + .09), "wood", WD, bevel=0)
    b((.16, D, .20), (0, 0, top - .04), "wood", WD, bevel=.02)
    for y in np.linspace(-D / 2, D / 2, max(round(D / 2.2), 2) + 1)[1:-1]:
        b((W, .19, .23), (0, y, H - .02), "wood", WD, .06, .035, hewn=6); b((.14, .14, top - H), (0, y, (H + top) / 2), "wood", WD)


def daylight(objs):
    """How much of the day reaches every corner of the mesh: through the paper, off the walls and
    floors, into the next room. Kept in the corner colours' alpha."""
    sc = bpy.context.scene; sc.cycles.samples = 140; sc.cycles.diffuse_bounces = 5
    for name, o in objs:
        m = bpy.data.materials.new("lit"); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial")
        if name == "glow": e = t.nodes.new("ShaderNodeEmission"); e.inputs[1].default_value = 3.0
        else: e = t.nodes.new("ShaderNodeBsdfDiffuse"); e.inputs[0].default_value = {"plaster": (.6, .6, .6, 1), "wood": (.22, .22, .22, 1)}.get(name, (.35, .35, .35, 1))
        t.links.new(e.outputs[0], out.inputs[0]); o.data.materials.clear(); o.data.materials.append(m)
    for name, o in objs:
        if name == "glow": continue
        me = o.data; n = len(me.loops); d = me.color_attributes.new("Day", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = d
        _only(o); bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
        a = np.empty(n * 4, "f"); me.color_attributes["Day"].data.foreach_get("color", a); v = a.reshape(-1, 4)[:, 0]
        # corners that meet in one flat place share their light: no speckles
        at = np.empty(n, "i"); me.loops.foreach_get("vertex_index", at); w = np.empty(len(me.vertices) * 3, "f"); me.vertices.foreach_get("co", w); w = w.reshape(-1, 3)[at]
        nr = np.zeros((n, 3)); [nr.__setitem__(slice(p.loop_start, p.loop_start + p.loop_total), p.normal) for p in me.polygons]
        key = np.round(np.hstack([w / .05, nr * 2])).astype("i"); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel()
        v = (np.bincount(inv, v) / np.bincount(inv))[inv]
        o["day"] = 1; DAY[name] = np.sqrt(np.clip(v / 1.6, 0, 1)); me.color_attributes.remove(me.color_attributes["Day"]); me.color_attributes.active_color = me.color_attributes["Col"]
    print("DAY", {k: (round(float(np.mean(v)), 2), round(float(v.max()), 2)) for k, v in DAY.items()})


DAY = {}


# --- one mesh per surface, colours and shade on the corners --------------------------------
def finish(path):
    groups = {}
    for o in parts: groups.setdefault(o.data.materials[0].name, []).append(o)
    objs = []
    for name, ps in groups.items():
        t = TILE[name]
        for o in ps:
            me = o.data; g = np.empty(len(me.vertices) * 3); me.attributes["grain"].data.foreach_get("vector", g); g = g.reshape(-1, 3)
            size = np.ptp(np.array([v.co for v in me.vertices]), axis=0)
            if name not in ("glow", "fusuma") and size.max() > .7 or name == "fusuma":        # enough corners for the shade to end
                bm = bmesh.new(); bm.from_mesh(me)
                for _ in range(5):
                    long = [e for e in bm.edges if e.calc_length() > (.30 if name == "plaster" or name == "tatami" else .45)]
                    if not long: break
                    bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
                bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(me); bm.free()
                g = np.empty(len(me.vertices) * 3); me.attributes["grain"].data.foreach_get("vector", g); g = g.reshape(-1, 3)
            uv = me.uv_layers.new(name="UVMap"); co = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); c = list(o["col"]) + [1]
            if "span" in o:                               # one picture across both doors
                v = np.array([w.co for w in me.vertices]); u0, u1 = o["span"]
                for l in me.loops: q = v[l.vertex_index]; uv.data[l.index].uv = (u0 + (u1 - u0) * (q[0] / size[0] + .5), q[2] / size[2] + .5)
                for d in co.data: d.color = c
                me.color_attributes.active_color = co; continue
            for p in me.polygons:
                q = g[list(p.vertices)]; q = q - np.floor(q.min(0) / t) * t
                n = np.cross(q[1] - q[0], q[2] - q[0]); k = int(np.argmax(np.abs(n))) ; ax = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[k]
                for li, v in zip(p.loop_indices, q): uv.data[li].uv = (v[ax[0]] / t, v[ax[1]] / t); co.data[li].color = c
            me.color_attributes.active_color = co
        o = _join(ps, name); objs.append((name, o))
    daylight(objs)
    sc = bpy.context.scene; sc.cycles.samples = 40; sc.world.light_settings.distance = .55
    for name, o in objs:
        me = o.data; n = len(me.loops)
        if name != "glow":
            base = np.empty(n * 4, "f"); me.color_attributes["Col"].data.foreach_get("color", base); base = base.reshape(-1, 4)
            ao = me.color_attributes.new("AO", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = ao
            _only(o); bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
            a = np.empty(n * 4, "f"); me.color_attributes["AO"].data.foreach_get("color", a); a = a.reshape(-1, 4)[:, :1]
            s = .42 + .58 * np.clip(a, 0, 1) ** .8
            lin = np.where(base[:, :3] <= .04045, base[:, :3] / 12.92, ((base[:, :3] + .055) / 1.055) ** 2.4)
            base[:, :3] = lin * s ** np.array([1.5, 1.65, 1.8])
            base[:, 3] = DAY[name]
            me.color_attributes["Col"].data.foreach_set("color", base.ravel()); me.color_attributes.remove(me.color_attributes["AO"])
            me.color_attributes.active_color = me.color_attributes["Col"]; me.color_attributes.render_color_index = 0
            bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
            shut = lambda c, q: sc.ray_cast(dg, c + q * 1e-4, q, distance=.04)[0]
            hidden = []                                   # what nobody can ever see weighs as much as the rest
            for p in me.polygons:
                c, q = p.center, p.normal
                if a[list(p.loop_indices)].max() < .015 and shut(c, q) or (q.z > .5 and c.z > 2.2) or (q.z < -.5 and c.z < .12) \
                        or abs(c.x) > W / 2 + .03 and q.x * c.x > 0 and abs(q.x) > .5 or abs(c.y) > D / 2 + .03 and q.y * c.y > 0 and abs(q.y) > .5: hidden.append(p.index)
            bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
            bmesh.ops.delete(bm, geom=[bm.faces[i] for i in hidden], context="FACES"); bm.to_mesh(me); bm.free()
        me.materials.clear(); me.materials.append(bpy.data.materials.new("surface_" + name)); _clean(o)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_extras=False, export_attributes=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("MADE", path.split("/")[-1], {n: sum(len(p.vertices) - 2 for p in o.data.polygons) for n, o in objs})


finish(sys.argv[3])
