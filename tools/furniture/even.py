"""python3 even.py <room.glb>...   Corners of a wall or mat that lie buried under a beam or a
border saw no light when house.py baked it, and would pull a dark smear out into the open.
They take the light of the open corners around them instead. Safe to run twice."""
import json, struct, sys
import numpy as np

REACH = .55


def near(at, nr):
    """For every corner the corners within REACH facing the same way, found through a grid."""
    cell = np.floor(at / REACH).astype(int); face = np.round(nr * 2).astype(int); box = {}
    for i, k in enumerate(map(tuple, np.hstack([cell, face]))): box.setdefault(k, []).append(i)
    step = [(a, b, c) for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1)]
    for k, mine in box.items():
        others = np.array([j for s in step for j in box.get((k[0] + s[0], k[1] + s[1], k[2] + s[2]) + k[3:], ())]); mine = np.array(mine)
        for part in np.array_split(mine, len(mine) // 400 + 1):
            d = np.linalg.norm(at[part][:, None] - at[others][None], axis=2); yield part, others, d


def even(path):
    b = bytearray(open(path, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); base = 20 + n + 8; out = {}
    def view(i, kind):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; w = {"VEC3": 3, "VEC4": 4}[a["type"]]
        assert "byteStride" not in v
        return np.frombuffer(b, kind, a["count"] * w, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)
    for node in j["nodes"]:
        name = node.get("name", "")
        if "mesh" not in node or name == "glow": continue
        for p in j["meshes"][node["mesh"]]["primitives"]:
            A = p["attributes"]; at = view(A["POSITION"], "<f4"); nr = view(A["NORMAL"], "<f4"); col = view(A["COLOR_0"], "<u2")
            day = col[:, 3] / 65535; tone = col[:, :3].max(1) / 65535; new = day.copy(); lift = np.ones(len(at))
            for me, others, d in near(at, nr):
                for r, i in enumerate(me):
                    k = others[d[r] < REACH]; w = 1 / (.06 + d[r][d[r] < REACH]); v = day[k]; open_ = v > max(.55 * np.percentile(v, 75), .004)
                    if not open_.any(): continue
                    mean = float((v[open_] * w[open_]).sum() / w[open_].sum())
                    if day[i] < .62 * mean: new[i] = .8 * mean
                    if name in ("plaster", "tatami"): mid = np.percentile(tone[k], 70); lift[i] = max(1, .74 * mid / max(tone[i], 1e-4))
            out[name] = (int((new != day).sum()), len(at)); c = col.astype("f8"); c[:, :3] *= np.minimum(lift, 6)[:, None]; c[:, 3] = new * 65535
            a = j["accessors"][A["COLOR_0"]]; v = j["bufferViews"][a["bufferView"]]; o = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
            raw = np.clip(c, 0, 65535).astype("<u2").tobytes(); b[o:o + len(raw)] = raw
    open(path, "wb").write(b); print("EVEN", path.split("/")[-1], out)


for f in sys.argv[1:]: even(f)
