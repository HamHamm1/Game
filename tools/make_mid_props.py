#!/usr/bin/env python3
"""Phone-weight meshes of the OWNER'S props, for the pieces a player can place many of.

Nothing is modelled here: each output keeps a subset of the original's own vertices,
with their own normals and UVs, so the game shows it with the original's own material.
The source GLBs are untouched.

  pip install meshoptimizer numpy scipy pillow
  python3 tools/make_mid_props.py
"""
import json, struct
import numpy as np
from make_lite_veg import ORIGINALS, VEG, accessor, read_glb, simplify

PROPS = VEG.parent / "props"
TARGETS = {"prop02": 6000, "prop03": 14000, "prop04": 8000, "prop05": 6000, "prop06": 5000,
           "prop07": 12000, "prop08": 14000, "prop09": 6000, "prop10": 4000, "prop11": 5000,
           "prop13": 6000, "path_rocks": 5000}

for name, target in TARGETS.items():
    home = VEG if name == "path_rocks" else PROPS
    (home / "mid").mkdir(exist_ok=True)
    g, blob = read_glb(ORIGINALS / home.name / f"{name}.glb")
    prim = g["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    idx = accessor(g, blob, prim["indices"]).ravel().astype(np.uint32)
    pos = accessor(g, blob, at["POSITION"]).astype(np.float32).copy()
    lite = simplify(idx.copy(), pos, target)
    used, new = np.unique(lite, return_inverse=True)
    parts = [("POSITION", "VEC3"), ("NORMAL", "VEC3"), ("TANGENT", "VEC4"), ("TEXCOORD_0", "VEC2")]
    views, accs, data = [], [], b""
    for key, kind in parts:
        v = accessor(g, blob, at[key]).astype(np.float32)[used]
        accs.append({"bufferView": len(views), "componentType": 5126, "count": len(used), "type": kind})
        if key == "POSITION":
            accs[-1].update(min=v.min(0).tolist(), max=v.max(0).tolist())
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": v.nbytes})
        data += v.tobytes()
    ix = new.astype(np.uint32).tobytes()
    accs.append({"bufferView": len(views), "componentType": 5125, "count": len(new), "type": "SCALAR"})
    views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(ix)})
    data += ix
    out = {"asset": {"version": "2.0", "generator": "tools/make_mid_props.py"}, "scene": 0,
           "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": f"{name}_mid"}],
           "meshes": [{"primitives": [{"attributes": {k: i for i, (k, _) in enumerate(parts)},
                                       "indices": len(parts)}]}],
           "buffers": [{"byteLength": len(data)}], "bufferViews": views, "accessors": accs}
    js = json.dumps(out).encode()
    js += b" " * (-len(js) % 4)
    glb = struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(data)) + \
        struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(data), 0x004E4942) + data
    (home / "mid" / f"{name}.glb").write_bytes(glb)
    print(f"{name}: {len(idx)//3} -> {len(new)//3} tris, {len(glb)//1024} KB")
