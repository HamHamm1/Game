"""Works out how much open sky each part of a model sees (ambient occlusion). The models are
only read. Needs Blender as a module (pip install bpy).

Houses and things: one grey value for every vertex, in the order the game has them:
  godot --headless --path godot -s $PWD/tools/dump_meshes.gd -- /tmp/meshes res://assets/...glb
  python3 tools/bake_shade.py /tmp/meshes/house_a.bin ...
Villagers: a picture laid out like their own texture:
  python3 tools/bake_shade.py godot/assets/npc/villager_boy.glb ...
-> godot/assets/textures/shade/<name>.png
"""
import os
import sys

import bpy
import numpy as np
from PIL import Image
from scipy import ndimage, sparse

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "textures", "shade")
ROW = 256                # values in a row of the picture (weathered.gdshader)
REACH = 0.17             # how far a thing shades, as a share of the model's size
REACH_BODY = 0.09


def ready(size, reach, samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 1
    sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = size * reach


def things(path, name):
    d = open(path, "rb").read()
    nv, ni = np.frombuffer(d, np.uint32, 2)
    pos = np.frombuffer(d, np.float32, nv * 3, 8).reshape(-1, 3)
    nor = np.frombuffer(d, np.float32, nv * 3, 8 + nv * 12).reshape(-1, 3)
    tri = np.frombuffer(d, np.int32, ni, 8 + nv * 24).reshape(-1, 3)[:, ::-1]
    turn = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], np.float32)     # y up -> z up
    p, n = pos @ turn, nor @ turn
    size = float(np.ptp(p, 0).max())
    me = bpy.data.meshes.new("m")
    me.from_pydata(p.tolist(), [], tri.tolist())
    me.normals_split_custom_set_from_vertices(n.tolist())
    me.color_attributes.new("shade", "FLOAT_COLOR", "CORNER")
    ob = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(ob)
    if "prop09" not in name:                                             # lanterns hang
        mid = (p.max(0) + p.min(0)) / 2
        bpy.ops.mesh.primitive_plane_add(size=size * 4, location=(mid[0], mid[1], p[:, 2].min() + size * 0.004))
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    ready(size, REACH, 48)
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    c = np.zeros(len(me.loops) * 4, np.float32)
    me.color_attributes["shade"].data.foreach_get("color", c)
    at = np.zeros(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", at)
    v = np.bincount(at, c[::4], nv) / np.maximum(np.bincount(at, minlength=nv), 1)
    # Corners touching another part come out black: even each out with its neighbours.
    a, b = np.r_[tri[:, 0], tri[:, 1], tri[:, 2]], np.r_[tri[:, 1], tri[:, 2], tri[:, 0]]
    near = sparse.coo_matrix((np.ones(len(a) * 2), (np.r_[a, b], np.r_[b, a])), (nv, nv)).tocsr()
    many = np.maximum(np.asarray(near.sum(1)).ravel(), 1)
    for _ in range(2):
        v = v * 0.5 + (near @ v) / many * 0.5
    out = np.full(-(-nv // ROW) * ROW, 255, np.uint8)
    out[:nv] = (np.clip(v, 0, 1) * 255).round()
    return out.reshape(-1, ROW), v.mean()


def body(path, edge=512):
    bpy.ops.import_scene.gltf(filepath=path)
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.data.uv_layers and not o.name.startswith("Icosphere")]
    at = np.array([(o.matrix_world @ v.co)[:] for o in obs for v in o.data.vertices])
    ready(float(np.ptp(at, 0).max()), REACH_BODY, 24)
    img = bpy.data.images.new("shade", edge * 2, edge * 2, float_buffer=True, alpha=True)
    img.generated_color = (0, 0, 0, 0)
    img.colorspace_settings.name = "Non-Color"
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        for slot in o.material_slots:
            slot.material.use_nodes = True
            n = slot.material.node_tree.nodes.new("ShaderNodeTexImage")
            n.image = img
            slot.material.node_tree.nodes.active = n
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.bake(type="AO", margin=0, use_clear=True)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(edge * 2, edge * 2, 4)[::-1]
    v, full = a[:, :, 0], a[:, :, 3] > 0.5
    near = ndimage.distance_transform_edt(~full, return_distances=False, return_indices=True)
    v = ndimage.gaussian_filter(v[tuple(near)], 1.5)                     # no black between the patches
    v = v.reshape(edge, 2, edge, 2).mean((1, 3))
    return (np.clip(v, 0, 1) * 255).astype(np.uint8), v.mean()


os.makedirs(OUT, exist_ok=True)
for f in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    name = os.path.splitext(os.path.basename(f))[0]
    pic, mean = things(f, name) if f.endswith(".bin") else body(f)
    Image.fromarray(pic).save(os.path.join(OUT, name + ".png"), optimize=True)
    print("SHADE", name, pic.shape, "mean %.2f" % mean)
