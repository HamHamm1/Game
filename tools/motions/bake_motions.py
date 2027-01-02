"""Bakes three Ajian Motion clips (motion data, MIT licence; no Ajian character is used)
onto the villagers' 24-bone skeleton -> godot/data/motions.json.

    python motion.py --example walk --seconds 6 --speed 1.15 --out local/w1.15.json
    python motion.py --scene wave.recipe.json --keys 21 --out local/wave.json
    python bake_motions.py <ajian-motion checkout> <walk json> <wave json>      (needs numpy, scipy)

Every value is a bone's turn in MODEL space away from its rest pose (quaternion xyzw), the
form NpcLife works in, and the hips' offset in model units (cm). In the clips' data the side
called right is +X, which is a villager's left: so the wave is made with the left arm, the
one no coat hangs from.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation as R, Slerp

GAME = Path(__file__).resolve().parents[2] / "godot"
SWING = 2.2
MAP = {"Hips": "hips", "Spine02": "spine", "Spine01": ("spine", "chest"), "Spine": "chest", "neck": "neck", "Head": "head"}
for a, b in (("Left", "right"), ("Right", "left")):
    MAP.update({a + "Shoulder": b + "Shoulder", a + "Arm": b + "UpperArm", a + "ForeArm": b + "LowerArm", a + "Hand": b + "Hand",
                a + "UpLeg": b + "UpperLeg", a + "Leg": b + "LowerLeg", a + "Foot": b + "Foot", a + "ToeBase": b + "Toes"})
CHILD = {"Arm": "ForeArm", "ForeArm": "Hand", "UpLeg": "Leg", "Leg": "Foot"}


def skeleton():
    raw = (GAME.parent / "originals/npc/villager_walk_fixed.glb").read_bytes()
    j = json.loads(raw[20:20 + struct.unpack("<I", raw[12:16])[0]])
    nodes, joints = j["nodes"], j["skins"][0]["joints"]
    up = {c: i for i in joints for c in nodes[i].get("children", [])}
    out = {}

    def rest(i):
        q, t = R.from_quat(nodes[i].get("rotation", [0, 0, 0, 1])), np.array(nodes[i].get("translation", [0, 0, 0.]))
        if i not in up:
            return q, t
        g, p = rest(up[i])
        return g * q, p + g.apply(t)
    for i in joints:
        out[nodes[i]["name"]] = (nodes[up[i]]["name"] if i in up else None, rest(i)[1])
    return out


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v = np.cross(a, b)
    return R.from_rotvec(v / max(np.linalg.norm(v), 1e-9) * np.arctan2(np.linalg.norm(v), a @ b))


class Clip:
    def __init__(self, src, path):
        rig = json.loads((src / "rig.json").read_text())
        data = json.loads(Path(path).read_text())
        p = np.array(data["poses"])
        self.fps = (len(p) - 1) / data["duration"]
        self.hips = p[:, :3]
        ids = dict(zip(rig["names"], rig["ids"]))
        rest, turns = np.array(rig["rest"]), {}
        for k, i in enumerate(rig["ids"]):
            q = R.from_quat(p[:, 3 + 4 * k:7 + 4 * k])
            up = rig["parent"][i]
            turns[i] = turns[up] * q if up in turns else q
        self.turns = {}
        for ours, theirs in MAP.items():
            if isinstance(theirs, tuple):
                a, b = (turns[ids[x]] for x in theirs)
                self.turns[ours] = a * R.from_rotvec((a.inv() * b).as_rotvec() * .5)
                continue
            part = ours.replace("Left", "").replace("Right", "")
            if part == "Hand":   # stiff wrists: the hand bones do not sit in the wrists
                self.turns[ours] = self.turns[ours.replace("Hand", "ForeArm")]
                continue
            fix = R.identity()
            if part in CHILD:   # the two rests hold their limbs differently
                side = ours[:len(ours) - len(part)]
                x, y = side + part, side + CHILD[part]
                fix = between(SK[y][1] - SK[x][1], rest[ids[MAP[y]]] - rest[ids[MAP[x]]])
            self.turns[ours] = turns[ids[theirs]] * fix

    def cut(self, a, b, n):
        """n evenly spaced frames from a to b seconds."""
        t = np.linspace(a, b, n) * self.fps
        at = np.arange(len(self.hips))
        c = object.__new__(Clip)
        c.fps = (n - 1) / (b - a)
        c.turns = {k: Slerp(at, v)(t) for k, v in self.turns.items()}
        c.hips = np.stack([np.interp(t, at, self.hips[:, i]) for i in range(3)], 1)
        return c


def soles(c):
    """Heel and toe of both feet with the hips at rest: frames x 4 x 3."""
    at = {None: None}
    n = len(c.hips)
    for name, (up, p) in SK.items():
        at[name] = np.tile(p, (n, 1)) if up is None else at[up] + (c.turns.get(up) or c.turns[SK[up][0]]).apply(p - SK[up][1])
    pts = []
    for s in ("Left", "Right"):
        ankle, toe = SK[s + "Foot"][1], SK[s + "ToeBase"][1]
        for q in (np.array([ankle[0], 0, ankle[2] - 5]), np.array([toe[0], 0, toe[2] + 5])):
            pts.append(at[s + "Foot"] + c.turns[s + "Foot"].apply(q - ankle))
    return np.stack(pts, 1)


SK = {}
def main():
    SK.update(skeleton())
    for s, wrist in (("Left", (17.2, 87, 10)), ("Right", (-19.3, 87, -12))):   # of the model, not of its bone
        SK[s + "Hand"] = (s + "ForeArm", np.array(wrist, float))
    src = Path(sys.argv[1])
    out = {"source": "Ajian Motion 6.3.1 motion data, MIT License, Copyright (c) 2026 Ajian Motion contributors"}

    def put(name, c, hips, only=None, **more):
        q = {}
        for b, r in c.turns.items():
            if only is None or b in only:
                v = r.as_quat()
                for i in range(1, len(v)):
                    if v[i] @ v[i - 1] < 0:
                        v[i] = -v[i]
                q[b] = [float(x) for x in v.round(4).ravel()]
        out[name] = dict(seconds=round((len(c.hips) - 1) / c.fps, 4), frames=len(c.hips), hips=[float(x) for x in hips.round(2).ravel()], turns=q, **more)

    # WALK: one cycle, closed over its end, on the spot.
    w = Clip(src, sys.argv[2])
    v = np.concatenate([r.as_matrix().reshape(len(w.hips), -1) for r in w.turns.values()], 1)
    a = int(2.0 * w.fps)
    lag = min(range(int(.8 * w.fps), int(1.4 * w.fps)), key=lambda k: np.linalg.norm(v[a + k] - v[a]))
    n = round(lag / w.fps * 30) + 1
    c, late = w.cut(a / w.fps, (a + lag) / w.fps, n), w.cut((a - lag) / w.fps, a / w.fps, n)
    k = np.clip((np.linspace(0, 1, n) - .75) / .25, 0, 1)
    for b in c.turns:   # the last quarter eases into the cycle before, which ends where this one began
        d = (c.turns[b].inv() * late.turns[b]).as_rotvec() * k[:, None]
        c.turns[b] = c.turns[b] * R.from_rotvec(d)
    s = soles(c)
    hips = np.zeros((n, 3))
    hips[:, 1] = -s[:, :, 1].min(1)
    x = c.hips[:, 0] - c.hips[:, 0].mean()
    x -= np.linspace(0, x[-1] - x[0], n)
    hips[:, 0] = x * 100
    hips[-1] = hips[0]
    low = s[:, :, 1].argmin(1)
    z = s[np.arange(n), low, 2]
    back = [(z[i] - s[i + 1, low[i], 2]) * c.fps for i in range(n - 1)]
    put("walk", c, hips, speed=round(float(np.median(back)) / 100, 3))
    print("walk", lag / w.fps, "s, on these legs", out["walk"]["speed"], "m/s; hips y", hips[:, 1].min(), hips[:, 1].max())

    # SIT: down onto an edge; the feet stay where they stood.
    c = Clip(src, src / "examples/sit.json").cut(.25, 1.95, 35)
    s, s0 = soles(c), np.array([[SK[a + "Foot"][1][0], 0, SK[a + "Foot"][1][2] - 5] for a in ("Left", "Right")])
    hips = -(s[:, [0, 2]] - s0).mean(1)
    hips -= hips[0] * np.linspace(1, 0, 35)[:, None]
    put("sit", c, hips)
    print("sit hips end", hips[-1])

    # WAVE: the upper body only, the forearm's swing made SWING times wider to be seen from afar.
    c = Clip(src, sys.argv[3]).cut(.15, 3.25, 63)
    size = 13   # frames in one swing there and back
    for b in ("LeftForeArm", "LeftHand"):
        q = c.turns[b]
        calm = [R.concatenate(q[max(0, i - size // 2):i + size // 2 + 1]).mean() if 14 < i < 48 else q[i] for i in range(63)]
        c.turns[b] = R.concatenate([m * R.from_rotvec((m.inv() * q[i]).as_rotvec() * SWING) for i, m in enumerate(calm)])
    put("wave", c, np.zeros((63, 3)), ("Spine02", "Spine01", "Spine", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"))
    (GAME / "data/motions.json").write_text(json.dumps(out, separators=(",", ":")) + "\n")


main()
