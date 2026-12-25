"""Small modelling kit on top of Blender (pip install bpy numpy pillow): parts with a
grain direction, painted by procedural materials, then baked (colour x occlusion) into
one texture and exported as a GLB. Units are metres, z is up, -y is the front."""
import math, random
import bpy, bmesh, numpy as np
from mathutils import Matrix, Vector

parts, _mats = [], {}


def reset(seed=1):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear(); _mats.clear(); random.seed(seed)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"
    s.render.bake.margin = 6
    s.world = bpy.data.worlds.new("w")


def _lin(c):
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c) + (1,)


def mat(name, a, b=None, kind="wood", scale=1.0, image=None):
    """kind: wood (streaks along the grain), cloth (weave), mat (rush lines), clay (soft
    blotches), stripe (a and b in bands across the grain), image (a picture by UV), back
    (b above a, for loft()), patch (big b spots on a, for loft())."""
    if name in _mats:
        return name
    b = b or tuple(min(x * 1.25, 1) for x in a)
    m = bpy.data.materials.new(name); m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    N = lambda k, **p: (lambda n: ([setattr(n, q, v) for q, v in p.items()], n)[1])(t.nodes.new(k))
    L = t.links.new
    out, em = N("ShaderNodeOutputMaterial"), N("ShaderNodeEmission")
    L(em.outputs[0], out.inputs[0])
    _mats[name] = m
    if kind == "image":
        im = N("ShaderNodeTexImage", image=bpy.data.images.load(image))
        uv = N("ShaderNodeUVMap", uv_map="pic")
        L(uv.outputs[0], im.inputs[0]); L(im.outputs[0], em.inputs[0])
        return name
    g = N("ShaderNodeAttribute", attribute_name="grain")

    def noise(sx, sy, sz, detail=4, rough=.6):
        mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (sx * scale, sy * scale, sz * scale)
        n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 1
        n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough
        L(g.outputs["Vector"], mp.inputs[0]); L(mp.outputs[0], n.inputs[0])
        return n.outputs[0]

    def math_(op, x, y):
        n = N("ShaderNodeMath", operation=op)
        for i, v in enumerate((x, y)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L(v, n.inputs[i])
        return n.outputs[0]

    def wave(axis, freq):
        sp = N("ShaderNodeSeparateXYZ"); L(g.outputs["Vector"], sp.inputs[0])
        return math_("ADD", math_("MULTIPLY", math_("SINE", math_("MULTIPLY", sp.outputs[axis], freq * math.tau), 0), .5), .5)
    if kind == "wood":
        f = math_("ADD", math_("MULTIPLY", noise(1.1, 26, 26), .75), math_("MULTIPLY", noise(5, 150, 150, 2), .25))
        lo, hi = .34, .68
    elif kind == "cloth":
        f = math_("ADD", math_("MULTIPLY", noise(3, 3, 3), .6), math_("MULTIPLY", noise(260, 260, 260, 1), .4)); lo, hi = .3, .7
    elif kind == "mat":
        f = math_("ADD", math_("MULTIPLY", wave(1, 90), .45), math_("MULTIPLY", noise(2.5, 60, 60), .55)); lo, hi = .15, .85
    elif kind == "stripe":
        f = math_("ADD", wave(1, 9), math_("MULTIPLY", noise(60, 60, 60, 1), .12)); lo, hi = .48, .62
    elif kind == "back":
        sp = N("ShaderNodeSeparateXYZ"); L(g.outputs["Vector"], sp.inputs[0])
        f = math_("ADD", math_("MULTIPLY", sp.outputs[2], 4), math_("MULTIPLY", noise(26, 40, 40, 3), .9)); lo, hi = .30, .66
    elif kind == "patch":
        f = noise(7, 9, 5, 2, .4); lo, hi = .485, .51
    else:
        f = noise(5, 5, 5, 7, .7); lo, hi = .3, .7
    r = N("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = lo; r.color_ramp.elements[1].position = hi
    r.color_ramp.elements[0].color = _lin(a); r.color_ramp.elements[1].color = _lin(b)
    L(f, r.inputs[0]); L(r.outputs[0], em.inputs[0])
    return name


def _add(me, m, at=(0, 0, 0), rot=(0, 0, 0), grain=None, smooth=False, pic=False, still=False):
    o = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(o)
    v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
    size = np.ptp(v, axis=0)
    axis = grain if grain is not None else int(np.argmax(size))
    order = [axis] + [i for i in range(3) if i != axis]
    g = v[:, order] + np.array([0 if still else random.uniform(-9, 9) for _ in range(3)])
    at_ = me.attributes.new("grain", "FLOAT_VECTOR", "POINT"); at_.data.foreach_set("vector", g.ravel())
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


def box(size, at, m, rot=(0, 0, 0), bevel=.006, grain=None, pic=False, seg=1):
    """`at` is the middle of the box."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * .4), segments=seg, affect="EDGES")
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


def sheet(fn, m, nu=20, nv=20, grain=None):
    """Cloth: fn(u, v) -> (x, y, z) for u, v in 0..1."""
    bm = bmesh.new(); V = [[bm.verts.new(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv): bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
    me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free()
    return _add(me, m, grain=grain, smooth=True)


def rod(a, b, r, m, n=8, r2=None):
    a, b = Vector(a), Vector(b); d = b - a
    o = lathe([(0, 0), (r, 0), (r2 or r, d.length), (0, d.length)], (0, 0, 0), m, n)
    o.matrix_world = Matrix.Translation(a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def tube(points, r, m, n=8):
    for a, b in zip(points, points[1:]): rod(a, b, r, m, n)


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
        _only(o)
        uv = o.data.uv_layers.new(name="UVMap"); o.data.uv_layers.active = uv; uv.active_render = True
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=2.0 / px_, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        img = {}
        for kind in ("EMIT", "AO"):
            im = bpy.data.images.new(name + kind, px_, px_, float_buffer=False)
            for m in o.data.materials:
                nt = m.node_tree; n = nt.nodes.get("bake") or nt.nodes.new("ShaderNodeTexImage")
                n.name = "bake"; n.image = im; nt.nodes.active = n
            bpy.context.scene.cycles.samples = 4 if kind == "EMIT" else samples
            bpy.ops.object.bake(type=kind)
            a = np.empty(px_ * px_ * 4, "f"); im.pixels.foreach_get(a); img[kind] = a.reshape(px_, px_, 4)
        c = img["EMIT"].copy()
        # Nearly closed gaps go warm-dark instead of black.
        shade = 1 - ao * (1 - img["AO"][..., :1])
        c[..., :3] *= shade ** np.array([.92, 1.0, 1.08])
        c[..., 3] = 1
        im = bpy.data.images.new(name, px_, px_); im.pixels.foreach_set(np.clip(c, 0, 1).ravel().astype("f"))
        im.file_format = "JPEG"; im.pack()
        final = bpy.data.materials.new(name); final.use_nodes = True
        bs = final.node_tree.nodes["Principled BSDF"]
        t = final.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im
        final.node_tree.links.new(t.outputs[0], bs.inputs["Base Color"])
        bs.inputs["Roughness"].default_value = rough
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
    if "grain" in o.data.attributes: o.data.attributes.remove(o.data.attributes["grain"])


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
