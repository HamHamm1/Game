#!/usr/bin/env python3
"""Make the phone-weight models the game ships from the OWNER'S full-size GLBs.

Reads  originals/{houses,props,veg}/*.glb   (the owner's files, never changed)
Writes godot/assets/meshes/{houses,props,veg}/*.glb (same names, so no code changes)

Nothing is modelled here: meshoptimizer only picks which of the original's own vertices
to keep (the mesh outline is locked, so sizes, doors and colliders stay put) and the
original photos are resized. Fine relief still comes from the original normal map.

  pip install meshoptimizer numpy pillow
  python3 tools/make_phone_models.py [name ...]
"""
import ctypes, io, json, struct, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
import meshoptimizer as mo
from PIL import Image
from make_lite_veg import accessor, read_glb

# The Python wrapper forgets to declare this one call's C types.
_Z, _P = ctypes.c_size_t, ctypes.c_void_p
_fn = mo.simplifier.lib.meshopt_simplifyWithAttributes
_fn.argtypes = [_P, _P, _Z, _P, _Z, _Z, _P, _Z, _P, _Z, _P, _Z, ctypes.c_float, ctypes.c_uint, _P]
_fn.restype = _Z

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "originals", ROOT / "godot/assets/meshes"
# name: (triangles, colour px, normal px, roughness px)
HOUSE, BIG, SMALL = (70000, 2048, 1024, 1024), (40000, 2048, 1024, 512), (14000, 1024, 1024, 512)
JOBS = {f"houses/{n}": HOUSE for n in ("house_a", "house_b", "village_house3", "village_house4", "village_house7")}
JOBS |= {f"props/prop{n}": BIG for n in ("01", "02", "04", "07")}
JOBS |= {f"props/prop{n}": (70000, 2048, 1024, 512) for n in ("03", "08")}   # firewood ends and door lattice show nicks below this
JOBS |= {f"props/prop{n}": SMALL for n in ("05", "06", "09", "10", "11", "13")}
JOBS["veg/path_rocks"] = SMALL


def make(name):
    target, *sizes = JOBS[name]
    g, blob = read_glb(SRC / f"{name}.glb")
    prim = g["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos, nrm, uv = (accessor(g, blob, at[k]).astype(np.float32).copy() for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    idx = accessor(g, blob, prim["indices"]).ravel().astype(np.uint32)
    lock = np.zeros(len(pos), np.uint8)
    lock[np.concatenate([pos.argmin(0), pos.argmax(0)])] = 1
    out, err = np.zeros(len(idx), np.uint32), np.zeros(1, np.float32)
    attrs = np.ascontiguousarray(np.hstack([nrm, uv]))
    n = mo.simplify_with_attributes(out, idx, pos, attrs, np.array([.3, .3, .3, 1, 1], np.float32),
                                    vertex_lock=lock, target_index_count=target * 3,
                                    target_error=0.02, result_error=err)
    used, new = np.unique(out[:n], return_inverse=True)
    pos, nrm, uv = pos[used], nrm[used], uv[used]
    images = []
    for img, px in zip(g["images"], (sizes[0], sizes[2], sizes[1])):   # colour, roughness, normal
        v = g["bufferViews"][img["bufferView"]]
        o = v.get("byteOffset", 0)
        im = Image.open(io.BytesIO(blob[o:o + v["byteLength"]])).convert("RGB")
        if im.width > px:
            im = im.resize((px, px), Image.LANCZOS)
        buf = io.BytesIO()
        im.save(buf, "JPEG", quality=92, subsampling=0)
        images.append(buf.getvalue())
    views, data = [], b""
    for c in (pos.tobytes(), nrm.tobytes(), uv.tobytes(), new.astype(np.uint32).tobytes(), *images):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(c)})
        data += c + b"\0" * (-len(c) % 4)
    acc = lambda i, ty, n, ct=5126: {"bufferView": i, "componentType": ct, "count": n, "type": ty}
    g["accessors"] = [{**acc(0, "VEC3", len(pos)), "min": pos.min(0).tolist(), "max": pos.max(0).tolist()},
                      acc(1, "VEC3", len(pos)), acc(2, "VEC2", len(pos)), acc(3, "SCALAR", len(new), 5125)]
    prim["attributes"], prim["indices"] = {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, 3
    for i, img in enumerate(g["images"]):
        img["bufferView"] = 4 + i
    g["bufferViews"], g["buffers"] = views, [{"byteLength": len(data)}]
    g["asset"] = {"version": "2.0", "generator": "tools/make_phone_models.py"}
    js = json.dumps(g).encode()
    js += b" " * (-len(js) % 4)
    (OUT / f"{name}.glb").write_bytes(
        struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(data)) + struct.pack("<II", len(js), 0x4E4F534A)
        + js + struct.pack("<II", len(data), 0x004E4942) + data)
    return f"{name}: {len(idx) // 3} -> {n // 3} tris, error {err[0]:.4f}, {len(data) / 1e6:.1f} MB"


if __name__ == "__main__":
    with ProcessPoolExecutor(3) as ex:
        for line in ex.map(make, sys.argv[1:] or JOBS):
            print(line, flush=True)
