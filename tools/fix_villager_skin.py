#!/usr/bin/env python3
"""Copy the OWNER'S rigged villager with the skin weights repaired.

The auto-rig tied parts of the trousers and coat to the hands and forearms, so any arm
movement dragged the cloth along; and it tied the left hand with its sleeve, and half
of the right hand, to the thighs, so they stayed behind when an arm rose. Shape, texture and animation are untouched: only the
bone weights change: cloth that is NOT part of an arm goes to the bones of the body
nearest to it, hands and the left sleeve to their own arm. The original file is left alone.

  python3 tools/fix_villager_skin.py      (needs numpy, scipy, pillow)
"""
import io, json, struct
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix

NPC = Path(__file__).resolve().parent.parent / "godot/assets/npc"
b = bytearray((NPC.parents[2] / "originals/npc/villager_walk.glb").read_bytes())
n = struct.unpack_from("<I", b, 12)[0]
g = json.loads(b[20:20 + n])
base = 28 + n
DT = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def view(i):
    a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]
    dt, c = np.dtype(DT[a["componentType"]]), NC[a["type"]]
    off = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.ndarray((a["count"], c), dt, b, off, (v.get("byteStride", dt.itemsize * c), dt.itemsize))


skin = g["skins"][0]
names = [g["nodes"][j]["name"] for j in skin["joints"]]
ix = {k: i for i, k in enumerate(names)}
at = np.array([np.linalg.inv(m.reshape(4, 4).T)[:3, 3] for m in view(skin["inverseBindMatrices"])])   # metres
prim = g["meshes"][0]["primitives"][0]
pos = view(prim["attributes"]["POSITION"])
J, W = view(prim["attributes"]["JOINTS_0"]), view(prim["attributes"]["WEIGHTS_0"])
tri = view(prim["indices"]).reshape(-1, 3)
N = len(pos)


def dist(a, c):
    d = c - a
    t = np.clip(((pos - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(pos - a - t[:, None] * d, axis=1)


def ramp(x, a, c):
    t = np.clip((x - a) / (c - a), 0, 1)
    return t * t * (3 - 2 * t)


full = np.zeros((N, len(names)))
for k in range(4):
    np.add.at(full, (np.arange(N), J[:, k]), W[:, k].astype("f8"))
full /= full.sum(1, keepdims=True)
arms = [ix[s + k] for s in ("Left", "Right") for k in ("Arm", "ForeArm", "Hand")]

# How far each vertex is from the nearest forearm or hand.
near = np.full(N, 9.0)
for s in ("Left", "Right"):
    h, f = at[ix[s + "Hand"]], at[ix[s + "ForeArm"]]
    tip = h + (h - f) / np.linalg.norm(h - f) * 0.15
    near = np.minimum(near, np.minimum(dist(f, h), dist(h, tip)))
# The hands lie against the coat, so tell skin from cloth by the model's own texture.
tex = g["textures"][g["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
v = g["bufferViews"][g["images"][tex["source"]]["bufferView"]]
img = np.asarray(Image.open(io.BytesIO(bytes(b[base + v["byteOffset"]:base + v["byteOffset"] + v["byteLength"]]))).convert("RGB")) / 255.0
uv = view(prim["attributes"]["TEXCOORD_0"])
c = img[np.clip((uv[:, 1] % 1 * img.shape[0]).astype(int), 0, img.shape[0] - 1),
        np.clip((uv[:, 0] % 1 * img.shape[1]).astype(int), 0, img.shape[1] - 1)]
skinny = (c[:, 0] > 0.35) & (c[:, 0] > c[:, 1] * 1.17) & (c[:, 0] > c[:, 2] * 1.3) & (near < 0.075)
# 1 = cloth of the body: below the elbows and not the skin of a hand.
cloth = np.where(skinny, 0.0, 1.0) * (1 - ramp(pos[:, 1], 0.96, 1.04))

# Where the arms of the model really are below the elbow (its bones run a little beside them).
way = {"Left": [(.19, 1.06, .055), (.196, .98, .08), (.178, .93, .1), (.172, .87, .1), (.195, .75, .12), (.195, .65, .12)],
       "Right": [(-.194, 1.06, -.13), (-.193, .95, -.12), (-.193, .87, -.12), (-.21, .76, -.09), (-.21, .63, -.075)]}
WRIST = 0.84
limb = {}
for s, line in way.items():
    line = np.array(line)
    off = np.min([dist(line[i], line[i + 1]) for i in range(len(line) - 1)], axis=0)
    limb[s] = (c[:, 0] > 0.3) & (c[:, 0] > c[:, 1] * 1.25) & (c[:, 0] > c[:, 2] * 1.6) & (off < 0.07) & (pos[:, 1] < 1.0)
# The left sleeve hangs clear of the coat: everything outside this line is sleeve.
edge = np.interp(pos[:, 1], [.90, .93, .96, .99, 1.03, 1.08], [.158, .152, .143, .133, .133, .133])
limb["Left"] |= (pos[:, 0] > edge) & (pos[:, 1] > .895) & (pos[:, 1] < 1.08) & (pos[:, 2] > -.03)
real = limb["Left"] | limb["Right"]
low = pos[:, 1] < 0.96   # down here nothing else is arm (the ends of the belt are skin-coloured)
skinny = np.where(low, real, skinny | real)
cloth[low] = 1.0
cloth[real] = 0.0

# The body bones such cloth should follow, by distance.
bones = {"Hips": (at[ix["Hips"]], at[ix["Spine02"]])}
for s in ("Left", "Right"):
    bones[s + "UpLeg"] = (at[ix[s + "UpLeg"]] - [0, 0.05, 0], at[ix[s + "Leg"]])
    bones[s + "Leg"] = (at[ix[s + "Leg"]], at[ix[s + "Foot"]])
body = np.zeros_like(full)
for k, (a, c) in bones.items():
    body[:, ix[k]] = np.exp(-(dist(a, c) / 0.045) ** 2) + 1e-12
body /= body.sum(1, keepdims=True)
new = full.copy()
tied = full[:, arms].sum(1)
new[:, arms] *= (1 - cloth)[:, None]
new += (tied * cloth)[:, None] * body

for s, m in limb.items():
    whole = np.zeros_like(full)
    hand = 1 - ramp(pos[:, 1], WRIST - .02, WRIST + .02)
    whole[:, ix[s + "Hand"]], whole[:, ix[s + "ForeArm"]] = hand, 1 - hand
    k = (1 - ramp(pos[:, 1], 1.02, 1.08))[:, None]
    new[m] = (new * (1 - k) + whole * k)[m]

# Blend over neighbouring cloth so nothing creases (seam copies move as one vertex).
_, weld = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
weld = weld.reshape(-1)
M = weld.max() + 1
w = weld[tri]
e = np.concatenate([w[:, [0, 1]], w[:, [1, 2]], w[:, [2, 0]]])
A = coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(M, M)).tocsr()
deg = np.maximum(np.asarray(A.sum(1)).ravel(), 1)
q = np.zeros((M, len(names))); q[weld] = new
keep = np.zeros(M); keep[weld] = cloth
q0 = q.copy(); skin_m = np.zeros(M, bool); skin_m[weld] = skinny
for _ in range(12):
    q += (0.6 * keep)[:, None] * (A @ q / deg[:, None] - q)
    on = keep > 0.5            # ...but let no arm creep back in
    q[np.ix_(on, arms)] = 0
    q[skin_m] = q0[skin_m]
    q /= q.sum(1, keepdims=True)
new = q[weld]

# A hand is fused to the coat where they touch: cut those few triangles, or they
# stretch between the two when the hand lifts.
armful = new[:, arms].sum(1)
lo, hi = armful[tri].min(1), armful[tri].max(1)
cut = (lo < 0.3) & (hi > 0.7) & (pos[tri][:, :, 1].max(1) < 0.97)
tri[cut] = tri[cut][:, :1]
print("cut", cut.sum(), "of", len(tri), "triangles between hand and cloth")

top = np.argsort(-new, axis=1)[:, :4]
val = np.take_along_axis(new, top, 1)
val /= val.sum(1, keepdims=True)
J[:] = top.astype(J.dtype)
W[:] = val if W.dtype.kind == "f" else np.round(val * np.iinfo(W.dtype).max)
(NPC.parents[2] / "originals/npc/villager_walk_fixed.glb").write_bytes(b)
print("cloth freed from the arms: %d of %d vertices" % ((tied * cloth > 0.02).sum(), N))
