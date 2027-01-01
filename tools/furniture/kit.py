"""Small modelling kit on top of Blender (pip install bpy numpy pillow): parts with a
grain direction, painted by procedural materials, then baked (colour x occlusion) into
one texture and exported as a GLB. Units are metres, z is up, -y is the front."""
import math, os, random
import bpy, bmesh, numpy as np
from mathutils import Matrix, Vector

parts, _mats = [], {}
detail = [1.0]            # fewer corners for what is small and many


def reset(seed=1):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear(); _mats.clear(); detail[0] = 1.0; random.seed(seed)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"
    s.render.bake.margin = 6
    s.world = bpy.data.worlds.new("w")


def _lin(c):
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c) + (1,)


def mat(name, a, b=None, kind="wood", scale=1.0, image=None, rough=None, metal=0.0):
    """kind: wood (rings and fibres along the grain), cloth (weave), print (a pattern picture in
    a and b), mat (rush lines), weave (basket, from a sheet's own u and v), clay (blotches),
    glaze (b runs down over bare clay a), iron (cast, with small nubs), stripe, image (a picture
    by UV), back (b above a, for loft()), patch (big b spots on a, for loft()).
    Every kind also gets a height for the normal picture, worn edges and a roughness."""
    if name in _mats:
        return name
    b = b or tuple(min(x * 1.25, 1) for x in a)
    m = bpy.data.materials.new(name); m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    N = lambda k, **p: (lambda n: ([setattr(n, q, v) for q, v in p.items()], n)[1])(t.nodes.new(k))
    L = t.links.new
    out, em, add, dif = N("ShaderNodeOutputMaterial"), N("ShaderNodeEmission", name="look"), N("ShaderNodeAddShader"), N("ShaderNodeBsdfDiffuse")
    L(em.outputs[0], add.inputs[0]); L(dif.outputs[0], add.inputs[1]); L(add.outputs[0], out.inputs[0])
    _mats[name] = m
    R = {"wood": .62, "cloth": .95, "print": .95, "mat": .85, "weave": .75, "clay": .85, "glaze": .22, "iron": .48, "image": .9}.get(kind, .8)
    m["rough"] = R if rough is None else rough; m["metal"] = metal
    bev = N("ShaderNodeBevel", samples=4); bev.inputs["Radius"].default_value = .0045
    L(bev.outputs[0], dif.inputs["Normal"])
    if kind == "image":
        im = N("ShaderNodeTexImage", image=bpy.data.images.load(image))
        uv = N("ShaderNodeUVMap", uv_map="pic")
        L(uv.outputs[0], im.inputs[0]); L(im.outputs[0], em.inputs[0])
        return name
    g = N("ShaderNodeAttribute", attribute_name="grain"); tall = N("ShaderNodeAttribute", attribute_name="h01").outputs["Fac"]

    def noise(sx, sy, sz, detail=4, rough=.6):
        mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (sx * scale, sy * scale, sz * scale)
        n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 1
        n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough
        L(g.outputs["Vector"], mp.inputs[0]); L(mp.outputs[0], n.inputs[0])
        return n.outputs[0]

    def math_(op, x, y=0):
        n = N("ShaderNodeMath", operation=op)
        for i, v in enumerate((x, y)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L(v, n.inputs[i])
        return n.outputs[0]
    mul = lambda x, y: math_("MULTIPLY", x, y); plus = lambda *v: v[0] if len(v) == 1 else math_("ADD", v[0], plus(*v[1:]))

    def step(x, lo, hi):
        n = N("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP"); L(x, n.inputs[0])
        n.inputs[1].default_value = lo; n.inputs[2].default_value = hi
        return n.outputs[0]
    sp = N("ShaderNodeSeparateXYZ"); L(g.outputs["Vector"], sp.inputs[0])
    sine = lambda x: plus(mul(math_("SINE", mul(x, math.tau)), .5), .5)
    wave = lambda axis, freq: sine(mul(sp.outputs[axis], freq))
    deep, edge = .0012, .30                                # height of the relief (m); how much edges are worn
    if kind == "wood":
        wander = mul(noise(.9, 3.2, 3.2, 2, .5), 3.4)
        rings = sine(plus(mul(sp.outputs[1], 15 * scale), mul(sp.outputs[2], 9 * scale), wander))
        fibre, pore = noise(1.6, 48, 48), noise(7, 210, 210, 2)
        f = plus(mul(rings, .26), mul(fibre, .52), mul(pore, .22)); h = plus(mul(rings, .35), mul(fibre, .5), mul(pore, .6)); lo, hi = .30, .70
        deep, edge = .0016, .55
    elif kind in ("cloth", "print"):
        weave = mul(wave(0, 210), wave(1, 210)); soft_ = noise(3, 3, 3)
        if kind == "print":
            im = N("ShaderNodeTexImage", image=bpy.data.images.load(image)); im.image.colorspace_settings.name = "Non-Color"
            mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (scale,) * 3; L(g.outputs["Vector"], mp.inputs[0]); L(mp.outputs[0], im.inputs[0])
            f = plus(im.outputs[0], mul(plus(soft_, -.5), .35)); lo, hi = .1, .9
        else: f = plus(mul(soft_, .6), mul(noise(260, 260, 260, 1), .4)); lo, hi = .3, .7
        h = plus(mul(weave, .5), mul(noise(22, 22, 22, 3), .9)); deep, edge = .0016, .12
    elif kind == "mat":
        rush = wave(1, 90); f = plus(mul(rush, .45), mul(noise(2.5, 60, 60), .55)); h = rush; lo, hi = .15, .85; deep = .0015
    elif kind == "weave":                                 # over and under, u round, v up
        u, v = sp.outputs[0], sp.outputs[1]
        odd = math_("FLOOR", v); strand = math_("PINGPONG", v, .5); over = sine(plus(mul(u, .5), mul(odd, .5)))
        h = plus(mul(strand, 1.1), mul(over, .55)); f = plus(mul(h, .75), mul(noise(.7, 9, 1), .45)); lo, hi = .25, 1.05; deep = .004
    elif kind == "stripe":
        f = plus(wave(1, 9), mul(noise(60, 60, 60, 1), .12)); h = noise(60, 60, 60, 2); lo, hi = .48, .62
    elif kind == "back":
        f = plus(mul(sp.outputs[2], 4), mul(noise(26, 40, 40, 3), .9)); h = noise(40, 60, 60, 2); lo, hi = .30, .66; deep = .0006
    elif kind == "patch":
        f = noise(7, 9, 5, 2, .4); h = noise(40, 60, 60, 2); lo, hi = .485, .51; deep = .0006
    elif kind == "glaze":
        f = plus(tall, mul(noise(16, 16, 16, 3), .22)); h = noise(9, 9, 9, 3); lo, hi = .29, .33; deep, edge = .0012, .25
    elif kind == "iron":
        vo = N("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 75 * scale; L(g.outputs["Vector"], vo.inputs["Vector"])
        f = plus(mul(noise(9, 9, 9, 6, .7), .8), .1); h = plus(mul(math_("SUBTRACT", 1, vo.outputs["Distance"]), .8), mul(noise(60, 60, 60), .5)); lo, hi = .3, .75; deep = .0018; edge = .6
    else:
        f = noise(5, 5, 5, 7, .7); h = plus(mul(noise(14, 14, 14, 5, .6), .8), mul(noise(90, 90, 90, 2), .25)); lo, hi = .3, .7; deep = .0022; edge = .35
    r = N("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = lo; r.color_ramp.elements[1].position = hi
    r.color_ramp.elements[0].color = _lin(a); r.color_ramp.elements[1].color = _lin(b)
    L(f, r.inputs[0]); c = r.outputs[0]

    def mix(mode, fac, x, y):
        n = N("ShaderNodeMix", data_type="RGBA", blend_type=mode)
        for s_, v in ((n.inputs[0], fac), (n.inputs[6], x), (n.inputs[7], y)):
            if isinstance(v, (float, int)): s_.default_value = v
            elif isinstance(v, tuple): s_.default_value = v
            else: L(v, s_)
        return n.outputs[2]
    # no thing is one even colour: broad darker and lighter places, grime low down
    tone = step(noise(1.3, 2.2, 2.2, 3, .5), .25, .75)
    c = mix("MULTIPLY", 1.0, c, mix("MIX", tone, (.78, .74, .72, 1), (1.14, 1.12, 1.08, 1)))
    # hands and years take the colour off the edges
    geo = N("ShaderNodeNewGeometry"); dot = N("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L(bev.outputs[0], dot.inputs[0]); L(geo.outputs["Normal"], dot.inputs[1])
    worn = mul(mul(step(math_("SUBTRACT", 1, dot.outputs["Value"]), .015, .14), step(noise(11, 11, 11, 4, .7), .34, .60)), edge)
    pale = tuple(min(x * 1.75 + .05, 1) for x in _lin(b)[:3]) + (1,)
    c = mix("MIX", worn, c, pale)
    L(c, em.inputs[0])
    bump = N("ShaderNodeBump"); bump.inputs["Strength"].default_value = 1.0; bump.inputs["Distance"].default_value = deep
    L(h, bump.inputs["Height"]); L(bev.outputs[0], bump.inputs["Normal"]); L(bump.outputs[0], dif.inputs["Normal"])
    return name


def _add(me, m, at=(0, 0, 0), rot=(0, 0, 0), grain=None, smooth=False, pic=False, still=False, uvs=None):
    o = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(o)
    v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
    size = np.ptp(v, axis=0)
    axis = grain if grain is not None else int(np.argmax(size))
    order = [axis] + [i for i in range(3) if i != axis]
    g = v[:, order] + np.array([0 if still else random.uniform(-9, 9) for _ in range(3)])
    at_ = me.attributes.new("grain", "FLOAT_VECTOR", "POINT"); at_.data.foreach_set("vector", g.ravel())
    hi = me.attributes.new("h01", "FLOAT", "POINT"); hi.data.foreach_set("value", (v[:, 2] - v[:, 2].min()) / max(size[2], 1e-6))
    if uvs is not None: at_.data.foreach_set("vector", np.asarray(uvs, "f").ravel())
    if pic:
        uv = me.uv_layers.new(name="pic"); lo = v.min(0)
        for lp in me.loops:
            c = v[lp.vertex_index]; uv.data[lp.index].uv = ((c[0] - lo[0]) / size[0], (c[2] - lo[2]) / size[2])
    me.materials.append(_mats[m])
    if smooth:
        for p in me.polygons: p.use_smooth = True
    o.matrix_world = Matrix.Translation(at) @ Matrix.LocRotScale(None, __import__("mathutils").Euler([math.radians(a) for a in rot]), None)
    parts.append(o)
    return o


def box(size, at, m, rot=(0, 0, 0), bevel=.006, grain=None, pic=False, seg=1, hewn=1):
    """`at` is the middle of the box."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * .4), segments=seg, affect="EDGES")
    k = int(np.argmax(size)); thin = sorted(size)[1]
    if hewn and size[k] > .30 and bevel and not pic:       # cut by hand: never quite straight
        n = min(int(size[k] / .16), 7); ph = [random.uniform(0, 6) for _ in range(4)]; amp = min(thin * .022, .0022) * hewn
        for i in range(1, n):
            p = [0, 0, 0]; p[k] = size[k] * (i / n - .5); q = [0, 0, 0]; q[k] = 1
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=p, plane_no=q)
        o1, o2 = [i for i in range(3) if i != k]
        for v in bm.verts:
            x = v.co[k]
            v.co[o1] += amp * math.sin(x * 7.3 + ph[0] + (v.co[o2] > 0) * ph[2]); v.co[o2] += amp * math.sin(x * 9.1 + ph[1] + (v.co[o1] > 0) * ph[3])
    me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    return _add(me, m, at, rot, grain, seg > 1, pic)


def soft(size, at, m, rot=(0, 0, 0), round_=.45, sag=0.0, grain=None, cuts=8):
    """A stuffed thing: a box puffed up in the middle, thin at the rim."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    for v in bm.verts:
        x, y, z = v.co
        rim = (1 - abs(x) ** 5) * (1 - abs(y) ** 5)
        v.co.z = z * (1 - round_ + round_ * max(rim, 0) ** .5)
        k = 1 - .05 * abs(z) ** 2
        v.co.x, v.co.y = x * k, y * k
        v.co.z += sag * (math.sin(x * 5 + y * 3) + math.sin(y * 7 - x * 2)) * .5 * (z > -.9)
    bmesh.ops.scale(bm, vec=[s / 2 for s in size], verts=bm.verts)
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free()
    return _add(me, m, at, rot, grain, True)


def lathe(profile, at, m, n=24, rot=(0, 0, 0), smooth=True):
    """Turned on a wheel: [(radius, height)...] from the bottom up."""
    n = max(int(n * detail[0]), 6) if n > 6 else n
    bm = bmesh.new(); rings = []
    for r, z in profile:
        rings.append([bm.verts.new((r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), z)) for i in range(n)] if r > 1e-4 else [bm.verts.new((0, 0, z))])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            f = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            f = list(dict.fromkeys(f))
            if len(f) > 2: bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("l"); bm.to_mesh(me); bm.free()
    return _add(me, m, at, rot, 2, smooth)


def loft(rings, m, n=14, still=True, open_=False):
    """A body along y through ellipses: [(y, half width, half height, middle z)...]."""
    bm = bmesh.new(); R = []
    for y, w, h, z in rings:
        R.append([bm.verts.new((w * math.cos(i * math.tau / n), y, z + h * math.sin(i * math.tau / n))) for i in range(n)])
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    if not open_:
        for r in (R[0], R[-1]): bm.faces.new(r)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("f"); bm.to_mesh(me); bm.free()
    return _add(me, m, grain=1, smooth=True, still=still)


def plate(points, thick, m, at=(0, 0, 0), rot=(0, 0, 0)):
    """A flat shape cut out of a board: outline points in 3D, `thick` a vector."""
    t = Vector(thick) * .5; bm = bmesh.new()
    a = [bm.verts.new(Vector(p) - t) for p in points]; b = [bm.verts.new(Vector(p) + t) for p in points]
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(len(a)): j = (i + 1) % len(a); bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free()
    return _add(me, m, at, rot)


def sheet(fn, m, nu=20, nv=20, grain=None, strands=None):
    """Cloth: fn(u, v) -> (x, y, z) for u, v in 0..1. `strands` (round, up) for a basket."""
    if detail[0] < 1: nu, nv = max(int(nu * detail[0]), 2), max(int(nv * detail[0]), 2)
    bm = bmesh.new(); V = [[bm.verts.new(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv): bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
    me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free()
    uvs = [(i / nu * strands[0], j / nv * strands[1], 0) for i in range(nu + 1) for j in range(nv + 1)] if strands else None
    return _add(me, m, grain=grain, smooth=True, still=grain is not None, uvs=uvs)


def hull(points, m, grain=None, bevel=.004):
    """The solid stretched over some points."""
    bm = bmesh.new(); [bm.verts.new(p) for p in points]; bmesh.ops.convex_hull(bm, input=bm.verts[:])
    bmesh.ops.dissolve_limit(bm, angle_limit=.03, verts=bm.verts[:], edges=bm.edges[:])
    if bevel: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .6], offset=bevel, segments=1, affect="EDGES")
    me = bpy.data.meshes.new("h"); bm.to_mesh(me); bm.free()
    return _add(me, m, grain=grain)


def post(rings, m, n=4):
    """A cut post through squares [(x, y, z, half width)...], corners taken off."""
    bm = bmesh.new(); R = []; q = .80
    for x, y, z, w in rings: R.append([bm.verts.new((x + a * w, y + b * w, z)) for a, b in ((-q, -1), (q, -1), (1, -q), (1, q), (q, 1), (-q, 1), (-1, q), (-1, -q))])
    for A, B in zip(R, R[1:]):
        for i in range(8): bm.faces.new((A[i], A[(i + 1) % 8], B[(i + 1) % 8], B[i]))
    bm.faces.new(R[0][::-1]); bm.faces.new(R[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("o"); bm.to_mesh(me); bm.free()
    return _add(me, m, grain=2)


def rod(a, b, r, m, n=8, r2=None):
    a, b = Vector(a), Vector(b); d = b - a
    o = lathe([(0, 0), (r, 0), (r2 or r, d.length), (0, d.length)], (0, 0, 0), m, n)
    o.matrix_world = Matrix.Translation(a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def tube(points, r, m, n=8, r2=None, smooth=3):
    """One bent pipe through the points, thinning to r2."""
    P = [Vector(p) for p in points]; n = max(int(n * detail[0]), 4)
    if len(P) > 2 and smooth > 1:                         # Catmull-Rom between them
        Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; P = []
        for i in range(1, len(Q) - 2):
            for k in range(smooth):
                t = k / smooth; p0, p1, p2, p3 = Q[i - 1:i + 3]
                P.append(.5 * (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t ** 3))
        P.append(Q[-2])
    bm = bmesh.new(); rings = []; side = None; closed = (P[0] - P[-1]).length < 1e-6; run = 0.0; uvs = []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        side = d.orthogonal() if side is None else side - d * side.dot(d); side.normalize(); up = d.cross(side)
        q = r + ((r2 if r2 is not None else r) - r) * i / (len(P) - 1); run += (p - P[i - 1]).length if i else 0
        rings.append([bm.verts.new(p + (side * math.cos(a) + up * math.sin(a)) * q) for a in (math.tau * k / n for k in range(n))])
        uvs += [(run, math.cos(math.tau * k / n) * q, math.sin(math.tau * k / n) * q) for k in range(n)]
    for A, B in zip(rings, rings[1:]):
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if not closed: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("u"); bm.to_mesh(me); bm.free(); w = random.uniform(-9, 9)
    return _add(me, m, smooth=True, uvs=[(a + w, b + w, c) for a, b, c in uvs])


def bake(path, px=512, samples=24, ao=.75, ao_dist=.35, groups=None, rough=.85, keep=()):
    """Join, unwrap, bake and export. `groups`: {name: (parts, px)} for several textures;
    `keep`: {name: parts} exported with a plain material of that name (for the game)."""
    groups = groups or {"main": (parts[:], px)}
    objs = []
    bpy.context.scene.cycles.samples = samples
    bpy.context.scene.world.light_settings.distance = ao_dist
    for name, (ps, _) in groups.items():
        objs.append((name, _join(ps, name)))
    held = [(k, _join(v, k)) for k, v in dict(keep).items()]
    for name, o in objs:
        px_ = groups[name][1]
        if os.environ.get("DRAFT"): px_, samples = px_ // 2, 8        # a quick look
        _only(o)
        uv = o.data.uv_layers.new(name="UVMap"); o.data.uv_layers.active = uv; uv.active_render = True
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=2.0 / px_, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        def take(kind, size, n):
            im = bpy.data.images.new(name + kind, size, size, float_buffer=True); im.colorspace_settings.name = "Non-Color"
            for m in o.data.materials:
                nt = m.node_tree; q = nt.nodes.get("bake") or nt.nodes.new("ShaderNodeTexImage")
                q.name = "bake"; q.image = im; nt.nodes.active = q
            bpy.context.scene.cycles.samples = n
            bpy.ops.object.bake(type=kind)
            a = np.empty(size * size * 4, "f"); im.pixels.foreach_get(a); return a.reshape(size, size, 4)
        rel = px_ // 2
        ao_, colour, normal = take("AO", px_, samples), take("EMIT", px_, 4), take("NORMAL", rel if px_ > 512 else px_, 4)
        for m in o.data.materials:                        # roughness and metal through the same door
            e = m.node_tree.nodes["look"]; [m.node_tree.links.remove(l) for l in list(e.inputs[0].links)]
            e.inputs[0].default_value = (1, m["rough"], m["metal"], 1)
        orm = take("EMIT", rel // 2, 1)
        c = np.clip(colour, 0, 1); c[..., :3] = np.where(c[..., :3] <= .0031308, c[..., :3] * 12.92, 1.055 * c[..., :3] ** (1 / 2.4) - .055)
        # Nearly closed gaps go warm-dark instead of black.
        shade = 1 - ao * (1 - ao_[..., :1])
        c[..., :3] *= shade ** np.array([.92, 1.0, 1.08])
        # rubbed places shine, closed ones are dull
        orm[..., 1] = np.clip(orm[..., 1] + .10 * (.5 - c[::4 if px_ > 512 else 4, ::4, 1][:rel // 2, :rel // 2]), .05, 1)
        final = bpy.data.materials.new(name); final.use_nodes = True
        nt = final.node_tree; bs = nt.nodes["Principled BSDF"]

        def pic_(tag, a, data):
            size = a.shape[0]; a = np.clip(a, 0, 1).astype("f"); a[..., 3] = 1
            im = bpy.data.images.new(name + tag, size, size); im.colorspace_settings.name = "Non-Color" if data else "sRGB"
            im.pixels.foreach_set(a.ravel()); im.file_format = "JPEG"; im.pack()
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; return t.outputs[0]
        nt.links.new(pic_("", c, False), bs.inputs["Base Color"])
        nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(pic_("_n", normal, True), nm.inputs["Color"]); nt.links.new(nm.outputs[0], bs.inputs["Normal"])
        sep = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(pic_("_r", orm, True), sep.inputs[0])
        nt.links.new(sep.outputs[1], bs.inputs["Roughness"]); nt.links.new(sep.outputs[2], bs.inputs["Metallic"])
        o["final"] = final.name
    for name, o in objs:
        o.data.materials.clear(); o.data.materials.append(bpy.data.materials[o["final"]])
        _clean(o)
    for name, o in held:
        o.data.materials.clear(); o.data.materials.append(bpy.data.materials.new(name)); _clean(o)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88,
                              export_attributes=False, export_extras=False)
    tris = sum(len(p.vertices) - 2 for _, o in objs + held for p in o.data.polygons)
    print("MADE", path.split("/")[-1], tris, "tris")


def _clean(o):
    for u in [u.name for u in o.data.uv_layers if u.name != "UVMap"]: o.data.uv_layers.remove(o.data.uv_layers[u])
    for a in ("grain", "h01"):
        if a in o.data.attributes: o.data.attributes.remove(o.data.attributes[a])


def _only(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o


def _join(ps, name):
    bpy.ops.object.select_all(action="DESELECT")
    for p in ps: p.select_set(True)
    bpy.context.view_layer.objects.active = ps[0]
    if len(ps) > 1: bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o = bpy.context.view_layer.objects.active; o.name = name
    return o
