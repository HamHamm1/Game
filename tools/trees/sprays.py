#!/usr/bin/env python3
"""Pictures of a spray of blossom and a tuft of needles, for the crowns of the owner's
trees. Nothing is modelled: the blossom is the OWNER'S flower GLB seen from all sides,
the needles are blades of the OWNER'S grass GLB.

  python3 tools/trees/sprays.py blossom|needles out.png     (needs bpy)
"""
import bpy, bmesh, math, random, sys
from mathutils import Matrix, Vector, Euler

kind, out = sys.argv[1:3]
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
src = "originals/veg/" + ("flowers.glb" if kind == "blossom" else "grass_clump.glb")
bpy.ops.import_scene.gltf(filepath=src)
o = next(x for x in bpy.data.objects if x.type == "MESH")
me = o.data
me.transform(o.matrix_world)
mid = sum((Vector(v) for v in o.bound_box), Vector()) / 8
m = bpy.data.materials.new("m"); m.use_nodes = True
n, l = m.node_tree.nodes, m.node_tree.links
tex = n.new("ShaderNodeTexImage"); tex.image = next(i for i in bpy.data.images if i.size[0] > 0)
b = n["Principled BSDF"]; b.inputs["Roughness"].default_value = 1
l.new(tex.outputs[0], b.inputs[0])
me.materials.clear(); me.materials.append(m)
for x in list(bpy.data.objects): bpy.data.objects.remove(x)

def put(mat, mesh=me):
    c = bpy.data.objects.new("c", mesh); c.matrix_world = mat; s.collection.objects.link(c); return c

if kind == "blossom":
    me.transform(Matrix.Translation(-mid))
    wide = max(v.co.length for v in me.vertices)
    me.transform(Matrix.Scale(1 / wide, 4))
    def clump(x, y, z, size, lean):
        e = Euler((-lean.y * .9 + random.uniform(-.3, .3), lean.x * .9 + random.uniform(-.3, .3), random.random() * 6.3))
        put(Matrix.Translation((x, y, z)) @ e.to_matrix().to_4x4() @ Matrix.Scale(size, 4))
    for i in range(8):                                 # left: a loose ball of blossom
        a = i * 2.4; r = math.sqrt((i + .3) / 8) * .50
        clump(-1 + r * math.cos(a), r * math.sin(a), random.uniform(-.4, .2), random.uniform(.40, .56), Vector((math.cos(a), math.sin(a))) * r)
    for i in range(9):                                 # right: a sprig, from the lower edge up, thinner to its end
        t = i / 8; side = (-1) ** i * (.26 * (1 - t) + .05)
        clump(1 + side + .10 * math.sin(t * 3), -.62 + t * 1.36, random.uniform(-.2, .2), .46 - .24 * t, Vector((side * 1.6, .2 + t * .4)))
else:
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    lo = min(v.co.z for v in bm.verts); hi = max(v.co.z for v in bm.verts)     # its stone foot goes
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < lo + (hi - lo) * .22], context="VERTS")
    seen, blades = set(), []
    for v in bm.verts:
        if v in seen: continue
        isle, st = [], [v]; seen.add(v)
        while st:
            q = st.pop(); isle.append(q)
            for ed in q.link_edges:
                w = ed.other_vert(q)
                if w not in seen: seen.add(w); st.append(w)
        zs = [q.co.z for q in isle]
        if max(zs) - min(zs) > (hi - lo) * .25 and len(isle) > 8: blades.append(isle)
    print(len(blades), "blades")
    uv = bm.loops.layers.uv.active; kinds = []
    for isle in blades[:14]:
        keep = {q: i for i, q in enumerate(isle)}
        low = min(isle, key=lambda q: q.co.z).co; high = max(isle, key=lambda q: q.co.z).co
        turn = (high - low).rotation_difference(Vector((0, 1, 0))).to_matrix(); k = 1 / (high - low).length
        fs = {f for q in isle for f in q.link_faces}
        nm = bpy.data.meshes.new("b")
        nm.from_pydata([(turn @ (q.co - low)) * k for q in isle], [], [[keep[q] for q in f.verts] for f in fs])
        u = nm.uv_layers.new(); i = 0
        for f in fs:
            for lp in f.loops: u.data[i].uv = lp[uv].uv; i += 1
        nm.materials.append(m); kinds.append(nm)
    for half in (0, 1):
        # tufts along a twig: each a star of needles leaning the way the twig grows
        spots = [(0, -.55, 0), (-.30, -.42, .55), (.32, -.36, -.5), (-.05, -.12, .1), (-.42, -.02, .6), (.40, .06, -.55), (.03, .22, 0)]
        if half: spots = [(0, -.55, 0), (.28, -.44, -.6), (-.26, -.24, .45), (.16, -.04, -.2), (-.40, .10, .5), (.40, .18, -.5), (-.04, .26, .1)]
        for j, (x, y, lean) in enumerate(spots):
            root = Vector((half * 2 - 1 + x, y - .12, (j % 3) * .15))
            for i in range(44):
                a = lean + random.gauss(0, .62); a = max(-1.7, min(1.7, a))
                size = random.uniform(.44, .66) * math.cos(min(abs(a - lean), 1.2) * .7)
                mat = Matrix.Translation(root + Vector((0, 0, random.uniform(-.1, .1)))) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(random.uniform(-.5, .5), 4, "X") @ Matrix.Rotation(random.random() * 6.3, 4, "Y")
                put(mat @ Matrix.Diagonal((size * .55, size, size * .55, 1)), random.choice(kinds))

w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .75
ld = bpy.data.lights.new("k", "SUN"); ld.energy = 1.4; ld.angle = .5; lo = bpy.data.objects.new("k", ld); s.collection.objects.link(lo); lo.rotation_euler = (-.75, 0, 0)
c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = 4; co = bpy.data.objects.new("c", c); s.collection.objects.link(co); co.location = (0, 0, 5); s.camera = co
s.render.engine = "CYCLES"; s.cycles.samples = 24; s.cycles.use_denoising = True; s.render.film_transparent = True
s.view_settings.view_transform = "Standard"; s.render.resolution_x = 1024; s.render.resolution_y = 512
s.render.filepath = out; bpy.ops.render.render(write_still=True)
