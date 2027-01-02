#!/usr/bin/env python3
"""Cut ONE loose petal out of the OWNER'S flower GLB, for the petals that fall from the
cherry trees. Nothing is modelled: the petal is a connected piece of the original.

  python3 tools/make_petal.py        (needs numpy, scipy)
"""
import json, struct
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

VEG = Path(__file__).resolve().parent.parent / "godot/assets/meshes/veg"
b = (VEG / "mid/flowers.glb").read_bytes()
n = struct.unpack_from("<I", b, 12)[0]
g, blob = json.loads(b[20:20 + n]), b[28 + n:]


def acc(i, comps, dt):
    a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]
    return np.frombuffer(blob, dt, a["count"] * comps, v.get("byteOffset", 0)).reshape(-1, comps)


p = g["meshes"][0]["primitives"][0]
pos, nrm = acc(p["attributes"]["POSITION"], 3, "<f4"), acc(p["attributes"]["NORMAL"], 3, "<f4")
ca = g["accessors"][p["attributes"]["COLOR_0"]]["componentType"]
col = acc(p["attributes"]["COLOR_0"], 4, {5126: "<f4", 5121: "u1", 5123: "<u2"}[ca]).astype("f4")
col = col / {5126: 1, 5121: 255, 5123: 65535}[ca]
tri = acc(p["indices"], 1, "<u4").reshape(-1, 3)
# weld equal positions so a petal is one piece
_, weld = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
w = weld.reshape(-1)[tri]
e = np.concatenate([w[:, [0, 1]], w[:, [1, 2]]])
_, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1]))), directed=False)
piece = lab[w[:, 0]]
best = None
for k, count in zip(*np.unique(piece, return_counts=True)):
    if not 6 <= count <= 40:
        continue
    t = tri[piece == k]; v = np.unique(t)
    q = pos[v] - pos[v].mean(0)
    s = np.linalg.svd(q, compute_uv=False)
    c = col[v, :3].mean(0)
    pink = (c[0] - c[1]) + (c[2] - c[1])
    if c.min() < 0.25 or pink < 0:   # petals are light; leaves and stems are not
        continue
    score = s[1] / s[0] - 1.5 * s[2] / s[0] + 6 * pink - 0.01 * count   # broad, flat, pink, light
    if best is None or score > best[0]:
        best = (score, t, v, c, count)
score, t, v, c, count = best
q = pos[v] - pos[v].mean(0)
_, _, axes = np.linalg.svd(q, full_matrices=False)
if np.linalg.det(axes) < 0:
    axes[2] *= -1
rot = axes[[0, 2, 1]] * np.array([[1], [1], [-1]])   # flat side up
q = q @ rot.T
q = (q / np.ptp(q, axis=0).max()).astype("<f4")   # 1 unit long
m = (nrm[v] @ rot.T).astype("<f4")
idx = np.searchsorted(v, t).astype("<u4").reshape(-1)
parts = [q.tobytes(), m.tobytes(), col[v].astype("<f4").tobytes(), idx.tobytes()]
views, off = [], 0
for x in parts:
    views.append({"buffer": 0, "byteOffset": off, "byteLength": len(x)}); off += len(x)
out = {"asset": {"version": "2.0", "generator": "tools/make_petal.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
       "nodes": [{"mesh": 0, "name": "petal"}],
       "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
       "materials": [{"doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}}],
       "buffers": [{"byteLength": off}], "bufferViews": views,
       "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(v), "type": "VEC3", "min": q.min(0).tolist(), "max": q.max(0).tolist()},
                     {"bufferView": 1, "componentType": 5126, "count": len(v), "type": "VEC3"},
                     {"bufferView": 2, "componentType": 5126, "count": len(v), "type": "VEC4"},
                     {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"}]}
j = json.dumps(out).encode(); j += b" " * (-len(j) % 4)
data = b"".join(parts)
(VEG / "lite/petal.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(data)) +
    struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(data), b"BIN\0") + data)
print(f"petal: {count} triangles, colour {c.round(2)}, size {np.ptp(q, axis=0).round(2)}")
