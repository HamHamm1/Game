#!/usr/bin/env python3
"""Dresses the crowns of the OWNER'S trees. Trunk, branches and the shape of the crown stay
those of the owner's models (the phone copies of make_lite_veg.py); over the smooth crown
lie small pictures of blossom or needles (sprays.py), which the shader turns to the eye.
Every corner also learns how much sky it sees (colour alpha).

  python3 tools/trees/dress.py          (numpy, meshoptimizer; run make_lite_veg.py first)
"""
import json, struct, sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from make_lite_veg import read_glb, accessor, simplify, VEG

# name: size: (triangles left in the crown under the sprays, sprays, half size of one)
TREES = {"sakura_large": {"mid": (2200, 2300, .088), "lite": (800, 520, .14)},
         "sakura_small": {"mid": (1400, 900, .095), "lite": (600, 280, .145)},
         "pine": {"mid": (2400, 2700, .082), "lite": (900, 600, .135)}}
SINK = {"pine": .022}
GAP = {"pine": 0.0, "sakura_large": .48, "sakura_small": .46}                                   # where the noise is lower the crown is open
N = 56


def load(path):
    g, blob = read_glb(path)
    p = g["meshes"][0]["primitives"][0]; a = p["attributes"]
    c = accessor(g, blob, a["COLOR_0"]); c = c / (1.0 if c.dtype == np.float32 else np.iinfo(c.dtype).max)
    return (accessor(g, blob, a["POSITION"]).astype("f4"), accessor(g, blob, a["NORMAL"]).astype("f4"),
            c[:, :3].astype("f4"), accessor(g, blob, p["indices"]).reshape(-1, 3).astype(np.uint32))


def sky(pos, tri, at, nrm):
    """How much sky each place sees through the crown, 0..1."""
    lo = pos.min(0) - .05; cell = (pos.max(0) + .05 - lo).max() / N
    full = np.zeros((N, N, N), bool)
    r = np.random.default_rng(1); t = tri[r.integers(0, len(tri), 400000)]; w = r.dirichlet((1, 1, 1), len(t))
    q = ((pos[t] * w[:, :, None]).sum(1) - lo) / cell; q = q.astype(int); full[q[:, 0], q[:, 1], q[:, 2]] = True
    k = np.arange(40) + .5; y = 1 - k / 40 * 1.15; a = k * 2.39996; s = np.sqrt(1 - y * y)
    dirs = np.stack([s * np.cos(a), y, s * np.sin(a)], 1)
    out = np.zeros(len(at))
    for d in dirs:
        clear = np.ones(len(at))
        for step in np.arange(2.5, 22, 1.0):
            p = ((at + nrm * cell - lo) / cell + d * step).astype(int)
            ok = ((p >= 0) & (p < N)).all(1); p = p.clip(0, N - 1)
            clear *= np.where(ok & full[p[:, 0], p[:, 1], p[:, 2]], .72, 1)
        out += clear
    return (out / len(dirs)).astype("f4")


def clumps(p, seed=3):
    """Soft lumps 0..1 through the crown: boughs where high, air where low."""
    g = np.random.default_rng(seed).random((32, 32, 32)); out = 0
    for wave, amp in ((.30, .68), (.14, .32)):
        q = p / wave + 100; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); v = 0
        for c in range(8):
            d = np.array([c & 1, c >> 1 & 1, c >> 2]); w = np.where(d, f, 1 - f).prod(1); k = (i + d) % 32
            v = v + w * g[k[:, 0], k[:, 1], k[:, 2]]
        out = out + v * amp
    return np.clip((out - .5) * 1.7 + .5, 0, 1)


def main():
    for name, sizes in TREES.items():
        for size, (left, count, half) in sizes.items():
            path = VEG / size / f"{name}.glb"
            keep = VEG.parents[3] / "originals/veg_bare" / size / f"{name}.glb"     # before it was dressed
            if not keep.exists(): keep.parent.mkdir(parents=True, exist_ok=True); keep.write_bytes(path.read_bytes())
            pos, nrm, col, tri = load(keep)
            pine = name == "pine"
            leaf_v = (col[:, 1] > col[:, 0]) if pine else ((col[:, 0] > .62) & (col[:, 2] > col[:, 0] * .55))
            leaf = leaf_v[tri].sum(1) >= 2
            bark, crown = tri[~leaf], tri[leaf]
            a, b, c = (pos[crown[:, i]] for i in range(3))
            area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
            r = np.random.default_rng(7)
            # many candidates, then the ones farthest from each other
            f = r.choice(len(crown), count * 6, p=area / area.sum()); w = r.dirichlet((1, 1, 1), len(f)).astype("f4")
            at = (pos[crown[f]] * w[:, :, None]).sum(1); n = (nrm[crown[f]] * w[:, :, None]).sum(1)
            n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-6
            if pine:                                  # needles stand up from the pads
                good = n[:, 1] > r.uniform(.0, .45, len(n)); at, n, f, w = at[good], n[good], f[good], w[good]
            gap = GAP[name]; good = clumps(at) > gap; at, n, f, w = at[good], n[good], f[good], w[good]
            pick = [0]; far = np.linalg.norm(at - at[0], axis=1)
            for _ in range(count - 1):
                i = int(far.argmax()); pick.append(i); far = np.minimum(far, np.linalg.norm(at - at[i], axis=1))
            at, n = at[pick], n[pick]
            lump = clumps(at); at = at + n * ((0 if pine else (lump - gap) * .13) + r.uniform(-.045, .02, len(at)))[:, None].astype("f4")   # boughs stand out
            crown = crown[clumps(pos[crown].mean(1)) > gap + (0 if pine else .07)]
            inner = simplify(crown.reshape(-1).copy(), pos, min(left, len(crown))).reshape(-1, 3)
            body = np.concatenate([bark, inner]); used, idx = np.unique(body, return_inverse=True)
            bp = pos[used] - nrm[used] * SINK.get(name, .050) * leaf_v[used][:, None]
            bc = np.c_[col[used], sky(pos, tri, pos[used], nrm[used])]
            m = len(at); corner = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], "f4")
            sz = half * r.uniform(.75, 1.25, m)
            # the right-hand picture is a sprig: it grows from its place along the crown's outward way
            # (the shader turns it); every needle picture does. The left one is a ball, turned anyhow.
            sprig = np.ones(m, bool) if pine else r.random(m) < np.where(n[:, 1] < .05, .62, .34)
            turn = np.where(sprig, r.uniform(-.5, .5, m), r.uniform(0, 6.283, m))
            co, si = np.cos(turn), np.sin(turn)
            cx, cy = np.broadcast_to(corner[:, 0], (m, 4)), corner[None, :, 1] + np.where(sprig, .62, 0)[:, None]
            off = np.stack([cx * co[:, None] - cy * si[:, None], cx * si[:, None] + cy * co[:, None]], 2) * sz[:, None, None]
            pic = r.integers(0, 2, m) if pine else sprig.astype(int)
            # colour: r = one tint for a whole bough, g = own shade, b = sprig, a = open sky
            tint = np.stack([clumps(at, 9), r.random(m), sprig * 1.0], 1)
            uv = np.stack([(pic[:, None] + (corner[None, :, 0] * .5 + .5)) * .5, np.broadcast_to(.5 - corner[None, :, 1] * .5, (m, 4))], 2)
            # light on a spray: half its own place on the crown, half the whole crown's roundness
            mid = at.mean(0); ball = (at - mid) / (np.ptp(at, axis=0) * .5); ball /= np.linalg.norm(ball, axis=1, keepdims=True) + 1e-6
            ln = n * .55 + ball * .45 + [0, .15, 0]; ln /= np.linalg.norm(ln, axis=1, keepdims=True)
            seen = sky(pos, tri, at, n)
            four = lambda x: np.repeat(x, 4, 0)
            ti = (np.arange(m)[:, None] * 4 + np.array([0, 1, 2, 0, 2, 3])).astype("<u4").reshape(-1)
            save(path, [("body", bp, nrm[used], bc, idx.astype("<u4").reshape(-1), None, None),
                        ("sprays", four(at), four(ln), np.c_[four(tint), four(seen)], ti, uv.reshape(-1, 2), off.reshape(-1, 2))])
            print(f"{name:13s} {size}: {len(body)} + {2 * m} triangles (was {len(tri)}), {path.stat().st_size // 1024} KB")


def save(path, parts):
    views, accs, nodes, meshes, blob = [], [], [], [], b""
    def put(x, kind, ct, box=False, norm=False):
        nonlocal blob
        raw = x.tobytes(); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)}); blob += raw + b"\0" * (-len(raw) % 4)
        d = {"bufferView": len(views) - 1, "componentType": ct, "count": len(x), "type": kind}
        if norm: d["normalized"] = True
        if box: d["min"], d["max"] = x.min(0).tolist(), x.max(0).tolist()
        accs.append(d); return len(accs) - 1
    for name, p, n, c, i, uv, off in parts:
        at = {"POSITION": put(p.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126),
              "COLOR_0": put((c.clip(0, 1) * 65535).astype("<u2"), "VEC4", 5123, norm=True)}
        if uv is not None:
            at["TEXCOORD_0"] = put(uv.astype("<f4"), "VEC2", 5126); at["TEXCOORD_1"] = put(off.astype("<f4"), "VEC2", 5126)
        meshes.append({"name": name, "primitives": [{"attributes": at, "indices": put(i, "SCALAR", 5125), "material": 0}]})
        nodes.append({"mesh": len(meshes) - 1, "name": name})
    j = json.dumps({"asset": {"version": "2.0", "generator": "tools/trees/dress.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                    "nodes": nodes, "meshes": meshes, "materials": [{"doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}}],
                    "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accs}).encode(); j += b" " * (-len(j) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    main()
