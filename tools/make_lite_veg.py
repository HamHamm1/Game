#!/usr/bin/env python3
"""Make phone-weight copies of the OWNER'S vegetation GLBs for dense scattering.

Nothing is modelled here: each output keeps a subset of the original model's own
vertices (meshoptimizer only picks which to keep), coloured from the original's own
base-colour photo. The source GLBs are untouched.

  pip install meshoptimizer numpy scipy pillow
  python3 tools/make_lite_veg.py
"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
import meshoptimizer as mo
from PIL import Image
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parent.parent
VEG = ROOT / "godot/assets/meshes/veg"
ORIGINALS = ROOT / "originals"   # the owner's full-size files
HOUSE_DIR = VEG.parent / "houses"
PRUNE = 1 << 3   # meshopt_SimplifyPrune: tiny loose bits may disappear
# name: (lite triangles, mid triangles, raw height of an always-buried base to drop)
#   lite = dense scattering + distance; mid = the hand-placed plants seen up close
TARGETS = {"grass_clump": (420, 0, 0.14), "flowers": (1300, 9000, 0.0), "pine": (6000, 20000, 0.0),
           "sakura_large": (8000, 28000, 0.0), "sakura_small": (5000, 14000, 0.0),
           "river_rocks": (2000, 8000, 0.0)}
# Houses: only an invisible stand-in that casts the shadow (the visible house stays
# the original). Without it every shadow pass redraws 300k-440k triangles a house.
HOUSES = ["house_a", "house_b", "village_house3", "village_house4", "village_house7"]
PROPS = ["prop03", "prop07", "prop08"]   # firewood rack, drying rack, shed: same
DT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read_glb(path):
    b = path.read_bytes()
    n = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20:20 + n]), b[20 + n + 8:]


def accessor(g, blob, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    dt, nc = DT[a["componentType"]], NC[a["type"]]
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = v.get("byteStride", 0)
    if stride and stride != nc * dt().nbytes:
        raise SystemExit("interleaved buffers not supported")
    return np.frombuffer(blob, dt, a["count"] * nc, off).reshape(-1, nc)


def simplify(idx, pos, target):
    out = np.zeros(len(idx), np.uint32)
    n = mo.simplify(out, idx, pos, target_index_count=target * 3, target_error=1.0,
                    options=PRUNE)
    return out[:n].copy()


def main():
    jobs = [(n, tier, t[k], t[2]) for n, t in TARGETS.items()
            for k, tier in enumerate(("lite", "mid")) if t[k]]
    jobs = [(VEG, *j) for j in jobs] + [(HOUSE_DIR, n, "shadow", 5000, 0.0) for n in HOUSES] + \
        [(VEG.parent / "props", n, "shadow", 3000, 0.0) for n in PROPS]
    for VDIR, name, tier, target, cut in jobs:
        (VDIR / tier).mkdir(exist_ok=True)
        g, blob = read_glb(ORIGINALS / VDIR.name / f"{name}.glb")
        assert len(g["meshes"]) == 1 and len(g["meshes"][0]["primitives"]) == 1, name
        prim = g["meshes"][0]["primitives"][0]
        at = prim["attributes"]
        pos = accessor(g, blob, at["POSITION"]).astype(np.float32)
        nrm = accessor(g, blob, at["NORMAL"]).astype(np.float32)
        uv = accessor(g, blob, at["TEXCOORD_0"]).astype(np.float32)
        idx = accessor(g, blob, prim["indices"]).ravel().astype(np.uint32)
        # Colour of every original vertex, read off the original photo (linear).
        mat = g["materials"][prim["material"]]
        img = g["images"][g["textures"][mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
        v = g["bufferViews"][img["bufferView"]]
        o = v.get("byteOffset", 0)
        im = np.asarray(Image.open(io.BytesIO(blob[o:o + v["byteLength"]])).convert("RGB")) / 255.0
        h, w = im.shape[:2]
        px = im[(uv[:, 1] % 1 * (h - 1)).astype(int), (uv[:, 0] % 1 * (w - 1)).astype(int)] ** 2.2
        # Weld the vertices the UV atlas split apart, so surfaces can be simplified.
        _, first, weld = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True)
        weld = weld.ravel()
        wp = pos[first].copy()
        tri = weld[idx].reshape(-1, 3).astype(np.uint32)
        tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
        if cut > 0.0:   # drop the part that is always buried (the grass soil disc)
            tri = tri[wp[tri][:, :, 1].max(1) > pos[:, 1].min() + cut]
        lite = simplify(tri.ravel().copy(), wp, target)
        used, new = np.unique(lite, return_inverse=True)
        p = wp[used]
        # Each kept vertex takes the mean colour + normal of the originals nearest it.
        vis = np.unique(tri)
        keep = np.isin(weld, vis)
        near = cKDTree(p).query(pos[keep])[1]
        cnt = np.bincount(near, minlength=len(p)).clip(1)[:, None]
        col = np.stack([np.bincount(near, px[keep][:, k], len(p)) for k in range(3)], 1) / cnt
        nn = np.stack([np.bincount(near, nrm[keep][:, k], len(p)) for k in range(3)], 1)
        ln = np.linalg.norm(nn, axis=1, keepdims=True)
        nn = np.where(ln > 1e-3, nn / ln.clip(1e-3), [0, 1, 0]).astype(np.float32)
        rgba = np.concatenate([col, np.ones((len(p), 1))], 1).astype(np.float32)
        chunks = [p.tobytes(), nn.tobytes(), rgba.tobytes(), new.astype(np.uint32).tobytes()]
        views, data = [], b""
        for c in chunks:
            views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(c)})
            data += c
        node = {k: v for k, v in next(n for n in g["nodes"] if "mesh" in n).items()
                if k in ("translation", "rotation", "scale", "matrix")}
        n = len(p)
        out = {"asset": {"version": "2.0", "generator": "tools/make_lite_veg.py"}, "scene": 0,
               "scenes": [{"nodes": [0]}], "nodes": [{**node, "mesh": 0, "name": f"{name}_{tier}"}],
               "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                                           "indices": 3, "material": 0}]}],
               "materials": [{"doubleSided": True, "pbrMetallicRoughness": {
                   "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
               "buffers": [{"byteLength": len(data)}], "bufferViews": views,
               "accessors": [
                   {"bufferView": 0, "componentType": 5126, "count": n, "type": "VEC3",
                    "min": p.min(0).tolist(), "max": p.max(0).tolist()},
                   {"bufferView": 1, "componentType": 5126, "count": n, "type": "VEC3"},
                   {"bufferView": 2, "componentType": 5126, "count": n, "type": "VEC4"},
                   {"bufferView": 3, "componentType": 5125, "count": len(new), "type": "SCALAR"}]}
        js = json.dumps(out).encode()
        js += b" " * (-len(js) % 4)
        glb = struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(data)) + \
            struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(data), 0x004E4942) + data
        (VDIR / tier / f"{name}.glb").write_bytes(glb)
        print(f"{tier}/{name}: {len(idx)//3} -> {len(new)//3} tris, {len(glb)//1024} KB")


if __name__ == "__main__":
    sys.exit(main())
