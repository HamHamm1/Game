#!/usr/bin/env python3
"""The mountains around the village: scenery only, nobody can walk there. The ground the
player walks on stays as small as it is (hero_village.gd); this begins at its edge.

  python3 tools/trees/mountains.py        (numpy, scipy, pillow)

Writes backdrop/mountains.glb (land + woods: one picture of a tree each, turned to the eye
by backdrop_woods.gdshader) and backdrop/land.png (slope x, slope z, open sky, river).
"""
import json, re, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
sys.path.insert(0, str(Path(__file__).resolve().parent))
from dress import save

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/assets/meshes/backdrop"
MID = np.array([0.0, -14.0]); SPAN = 1240.0; N = 1024; STEP = SPAN / N
T0, T1 = (-42.0, -54.0), (44.0, 26.0)              # the village's own ground
WATER = -0.55
rng = np.random.default_rng(12)


def noise(x, z, wave, seed):
    """Smooth noise 0..1 and its slope."""
    r = np.random.default_rng(seed).random((256, 256))
    fx, fz = x / wave + 1000.5, z / wave + 1000.5
    i, j = np.floor(fx).astype(int), np.floor(fz).astype(int); u, v = fx - i, fz - j
    a, b, c, d = r[j % 256, i % 256], r[j % 256, (i + 1) % 256], r[(j + 1) % 256, i % 256], r[(j + 1) % 256, (i + 1) % 256]
    su, sv = u * u * u * (u * (u * 6 - 15) + 10), v * v * v * (v * (v * 6 - 15) + 10)
    du, dv = 30 * u * u * (u - 1) ** 2, 30 * v * v * (v - 1) ** 2
    return a + (b - a) * su + (c - a) * sv + (a - b - c + d) * su * sv, du * ((b - a) + (a - b - c + d) * sv), dv * ((c - a) + (a - b - c + d) * su)


def ridged(x, z, wave, octaves, seed):
    """Sharp crests, smooth feet: small shapes fade where the big ones are steep."""
    out, gx, gz, amp, tot = 0, 0, 0, 1.0, 0
    for o in range(octaves):
        c, s = np.cos(o * 1.1), np.sin(o * 1.1)
        n, dx, dz = noise(x * c - z * s, x * s + z * c, wave, seed + o)
        r = 1 - np.abs(n * 2 - 1); sg = -np.sign(n * 2 - 1) * 2
        gx, gz = gx + dx * sg * amp, gz + dz * sg * amp
        out = out + amp * r * r / (1 + (gx * gx + gz * gz) * .22); tot += amp; amp *= .48; wave *= .47
    return out / tot


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def roll(x, z):                                     # TerrainField._base
    d = np.hypot(x - MID[0], z - MID[1])
    r = np.sin(x * .055) * np.cos(z * .048) * .5 + np.sin((x - z) * .032) * .34 + np.sin(x * .09 + z * .061) * .18
    return np.maximum(r * (.4 + .2 * smooth(6, 30, d)), -.25)


# the stream goes on beyond the village, both ways, down its valley
RIVER = [[(44, 9.5), (52, 7.6), (64, 9), (82, 17), (104, 20), (132, 12), (170, 20), (225, 52), (300, 60), (420, 110), (620, 120)],
         [(-42, 22.4), (-52, 22.8), (-64, 27), (-80, 38), (-100, 42), (-130, 34), (-170, 42), (-230, 80), (-310, 92), (-430, 150), (-620, 170)]]


def river(x, z):
    best = np.full(x.shape, 1e9)
    for line in RIVER:
        p = np.array(line, float)
        t = np.linspace(0, len(p) - 1, len(p) * 8); q = np.stack([np.interp(t, range(len(p)), p[:, k]) for k in (0, 1)], 1)
        for _ in range(3): q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
        for a, b in zip(q[:-1], q[1:]):
            ab = b - a; u = (((x - a[0]) * ab[0] + (z - a[1]) * ab[1]) / (ab @ ab)).clip(0, 1)
            best = np.minimum(best, np.hypot(x - a[0] - u * ab[0], z - a[1] - u * ab[1]))
    return best


def outside(x, z):
    """Metres beyond the edge of the village ground."""
    return np.hypot(np.maximum(np.maximum(T0[0] - x, x - T1[0]), 0), np.maximum(np.maximum(T0[1] - z, z - T1[1]), 0))


def build():
    k = (np.arange(N) + .5) * STEP - SPAN / 2
    x, z = np.meshgrid(k + MID[0], k + MID[1])
    r = np.hypot(x - MID[0], z - MID[1]); far = outside(x, z); riv = river(x, z)
    wob = noise(x, z, 120, 90)[0] - .5
    rr = r + wob * 46
    near = smooth(58, 128, rr) * (6 + 30 * ridged(x, z, 95, 4, 20) ** .9)               # wooded foothills
    middle = smooth(115, 255, rr) * (16 + 92 * ridged(x + 300, z, 230, 5, 40))
    high = smooth(230, 420, rr) * (25 + 200 * ridged(x, z + 700, 330, 5, 61))
    h = near + middle + high
    h *= .06 + .94 * smooth(8, 95, riv - r * .02)                                      # the valley of the stream
    h += roll(x, z)
    half = 2.6 + smooth(44, 200, r) * 5
    bank = smooth(half * .75, half * 1.5, riv)
    h = np.where(far > 0, WATER + (h - WATER) * bank, h)
    water = np.where(far > 0, 1 - smooth(half * .75, half * 1.05, riv), 0)
    gz, gx = np.gradient(h, STEP)
    # open sky: how far each place lies below its wider surroundings
    ao = sum(np.clip((h - gaussian_filter(h, s)) / (s * STEP * .55), -1, .8) for s in (4, 9, 22)) / 3
    ao = np.clip(.60 + ao * .42, 0, 1)
    enc = lambda g: np.clip(np.sign(g) * np.sqrt(np.abs(g) / 3) * .5 + .5, 0, 1)
    OUT.mkdir(exist_ok=True)
    Image.fromarray((np.stack([enc(gx), enc(gz), ao, water], 2) * 255).astype("u1")).save(OUT / "land.png", optimize=True)
    at = lambda px, pz, f=h: map_coordinates(f, [(pz - MID[1] + SPAN / 2) / STEP - .5, (px - MID[0] + SPAN / 2) / STEP - .5], order=1, mode="nearest")

    # land: rings, close together near the village
    A = 300; rad = np.concatenate([np.linspace(38, 70, 15)[:-1], 70 * (560 / 70) ** (np.linspace(0, 1, 50))]); R = len(rad)
    th = np.arange(A) / A * 2 * np.pi
    px = MID[0] + rad[:, None] * np.cos(th); pz = MID[1] + rad[:, None] * np.sin(th)
    py = at(px, pz); o = outside(px, pz)
    py = np.where(o <= 0, np.minimum(roll(px, pz) - .9, -1.6), py - .04)               # under the village's ground
    i = np.arange(R - 1)[:, None] * A + np.arange(A); j = np.arange(R - 1)[:, None] * A + (np.arange(A) + 1) % A
    tri = np.stack([i, i + A, j, j, i + A, j + A], -1).reshape(-1, 3)
    inside = (o.reshape(-1)[tri] <= 0).all(1); tri = tri[~inside]
    used, idx = np.unique(tri, return_inverse=True)
    p = np.stack([px, py, pz], -1).reshape(-1, 3)[used]
    a, b, c = (p[idx.reshape(-1, 3)[:, q]] for q in range(3)); up = np.cross(b - a, c - a)[:, 1].mean()
    f = idx.reshape(-1, 3); f = f if up < 0 else f[:, ::-1]                             # front sides up (clockwise in Godot via glTF)
    f = f[:, ::-1]
    nn = np.stack([-at(p[:, 0], p[:, 2], gx), np.ones(len(p)), -at(p[:, 0], p[:, 2], gz)], 1); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
    land = ("land", p, nn, np.ones((len(p), 4)), f.reshape(-1).astype("<u4"), None, None)

    # woods: thick on the near slopes, thinner up high; none in the water or on the rocks
    groups = []
    for name, count, seed in (("woods", 1500, 1), ("woods_more", 1900, 2)):
        q = np.random.default_rng(seed); m = count * 14
        rad_ = 46 + 190 * q.random(m) ** 1.25; an = q.random(m) * 2 * np.pi
        tx, tz = MID[0] + rad_ * np.cos(an), MID[1] + rad_ * np.sin(an)
        sl = np.hypot(at(tx, tz, gx), at(tx, tz, gz))
        ok = (outside(tx, tz) > 2.5) & (at(tx, tz, riv) > 7 + rad_ * .03) & (sl < 1.25)
        clump = noise(tx, tz, 26, 77)[0]; meadow = smooth(4, 16, outside(tx, tz))
        ok &= q.random(m) < np.clip(clump * 1.6 - .25, .05, 1) * (.35 + .65 * meadow)
        tx, tz, rad_, clump = (v[ok][:count] for v in (tx, tz, rad_, clump)); m = len(tx)
        cherry = q.random(m) < np.clip((noise(tx, tz, 42, 55)[0] - .60) * 5, .012, .8) * smooth(165, 85, rad_)
        kind = np.where(cherry, q.integers(2, 4, m), q.integers(0, 2, m)) + 4 * q.integers(0, 2, m)
        size = np.where(cherry, q.uniform(4.2, 6.6, m), q.uniform(6.5, 10.5, m)) * .5 * (1 + smooth(90, 220, rad_) * .5)
        flip = q.choice([-1, 1], m)
        corner = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], float)
        pos = np.stack([tx, at(tx, tz) + size * .78, tz], 1)
        off = corner[None] * size[:, None, None]
        uv = np.stack([(kind % 4)[:, None] + (corner[:, 0] * flip[:, None] * .5 + .5), (kind // 4)[:, None] + .5 - corner[:, 1] * .5], 2) * [.25, .5]
        nx, nz = -at(tx, tz, gx), -at(tx, tz, gz); nn = np.stack([nx, np.ones(m), nz], 1); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        col = np.stack([cherry * 1.0, q.random(m), at(tx, tz, ao), np.ones(m)], 1)
        four = lambda v: np.repeat(v, 4, 0)
        order = (np.arange(m)[:, None] * 4 + np.array([0, 1, 2, 0, 2, 3])).astype("<u4").reshape(-1)
        groups.append((name, four(pos), four(nn), four(col), order, uv.reshape(-1, 2), off.reshape(-1, 2))); print(name, m, "trees,", int(cherry.sum()), "cherries")
    save(OUT / "mountains.glb", [land] + groups)
    ang = np.degrees(np.arctan2(h - 1.6, r)).clip(0); ring = [int(ang[(np.abs(np.arctan2(z - MID[1], x - MID[0]) - t) < .1) & (r < 560)].max()) for t in np.arange(-3, 3.1, .5)]
    print("land", len(f), "triangles, highest", int(h[r < 560].max()), "m; skyline in degrees all round:", ring)


if __name__ == "__main__":
    build()
