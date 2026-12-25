"""python3 room.py <out.glb> <width> <depth>   An empty house from inside: the inner faces,
one texture for the floor and one for the rest. The door is in the front (-y) wall."""
import sys, math
from kit import *
W, D = float(sys.argv[2]), float(sys.argv[3]); H = 2.62; DOMA = 1.0
reset(3)
mat("dark", (.17, .105, .07), (.31, .20, .13)); mat("mid", (.32, .21, .13), (.50, .35, .23)); mat("board", (.25, .165, .105), (.42, .295, .195))
mat("plaster", (.70, .62, .50), (.80, .73, .61), "clay", .5); mat("tatami", (.52, .50, .31), (.70, .67, .44), "mat"); mat("edge", (.10, .13, .16), (.17, .21, .24), "cloth")
mat("stone", (.30, .285, .265), (.46, .44, .41), "clay", .7); mat("paper", (.92, .87, .75), (.97, .94, .85), "cloth"); mat("clay", (.40, .33, .26), (.52, .44, .35), "clay")
floor = []; rest = []; glow = []
def keep(l, n): l.extend(parts[n:])
# --- floor: an entrance strip of stone, a boarded rim, mats in the middle
n = len(parts); y0 = -D / 2 + DOMA
k = max(int(W / .75), 1)
for i in range(k):
    for j in range(2): box((W / k - .015, DOMA / 2 - .015, .06), (-W / 2 + W / k * (i + .5), -D / 2 + DOMA / 2 * (j + .5), -.03 - .004 * ((i * 7 + j * 3) % 3)), "stone", bevel=.012)
box((W, DOMA, .02), (0, -D / 2 + DOMA / 2, -.07), "clay", bevel=0)
box((W, .14, .06), (0, y0 + .07, -.022), "dark", bevel=.01)
rim = .30; bx = int((W) / .30)
mw, md = W - rim * 2, D - DOMA - .14 - rim
for s in (-1, 1):
    for i in range(2): box((.15 - .004, D - DOMA - .14, .04), (s * (W / 2 - .075 - .15 * i), (y0 + .14 + D / 2) / 2, -.02), "board", bevel=.003)
for i in range(2): box((W - rim * 2, .15 - .004, .04), (0, D / 2 - .075 - .15 * i, -.02), "board", bevel=.003)
cols = max(round(mw / 1.8), 1); rows = max(round(md / .9), 1); tw, td = mw / cols, md / rows
for r in range(rows):
    off = 0
    for c in range(cols):
        cx, cy = -mw / 2 + tw * (c + .5), y0 + .14 + td * (r + .5)
        box((tw - .006, td - .006, .04), (cx, cy, -.02), "tatami", bevel=.004, grain=1 if (r + c) % 2 else 0)
        for s in (-1, 1): box((tw - .006, .035, .041), (cx, cy + s * (td / 2 - .021), -.0195), "edge", bevel=.003)
keep(floor, n)
# --- walls
def wall(length, at, rot, window=None, door=None):
    """Built along x facing -y, then turned into place."""
    n0 = len(parts); T = .05
    gap = window or door
    cells = [(-length / 2, length / 2)]
    if gap: cells = [(-length / 2, gap[0]), (gap[1], length / 2)]
    for a, b in cells: box((b - a, T, H), ((a + b) / 2, T / 2, H / 2), "plaster", bevel=0)
    if window:
        box((gap[1] - gap[0], T, .62), ((gap[0] + gap[1]) / 2, T / 2, .31), "plaster", bevel=0)
    if gap: box((gap[1] - gap[0], T, H - 1.88), ((gap[0] + gap[1]) / 2, T / 2, (H + 1.88) / 2), "plaster", bevel=0)
    def rail(z, h, d, m="dark"):
        for a, b in (cells if (door or (window and .62 < z < 1.88)) and z < 1.88 else [(-length / 2, length / 2)]): box((b - a, d, h), ((a + b) / 2, -d / 2, z), m, bevel=.004)
    # wainscot of upright boards
    for a, b in cells if door else [(-length / 2, length / 2)]:
        m = max(int((b - a) / .22), 1)
        for i in range(m): box(((b - a) / m - .006, .018, .56), (a + (b - a) / m * (i + .5), -.009, .30), "board", bevel=.004)
    rail(.05, .10, .035); rail(.60, .05, .04); rail(1.90, .09, .05); rail(H - .06, .12, .07)
    posts = [-length / 2 + .055, length / 2 - .055] + ([gap[0] - .05, gap[1] + .05] if gap else [])
    ins = [p for p in np.linspace(-length / 2, length / 2, max(round(length / 1.5), 2) + 1)[1:-1] if not gap or p < gap[0] - .4 or p > gap[1] + .4]
    for p in posts + list(ins): box((.11, .085, H), (p, -.0425, H / 2), "dark", bevel=.008)
    if gap:                                                   # sliding panels
        z0, z1 = (.62, 1.86) if window else (.0, 1.86); m = max(round((gap[1] - gap[0]) / .8), 2); w = (gap[1] - gap[0]) / m
        for i in range(m):
            cx = gap[0] + w * (i + .5); y = .012 if i % 2 else .034
            low = z0 + (.45 if door else .0)
            if door: box((w - .05, .018, .42), (cx, y, z0 + .23), "mid", bevel=.004)
            for s in (-1, 1): box((.035, .03, z1 - z0), (cx + s * (w / 2 - .018), y, (z0 + z1) / 2), "mid", bevel=.004)
            for z in (z0 + .02, low + .02, z1 - .02): box((w, .03, .04), (cx, y, z), "mid", bevel=.004)
            for q in range(1, 4): box((.012, .016, z1 - low), (cx - w / 2 + w * q / 4, y, (low + z1) / 2), "mid", bevel=0)
            for q in range(1, 6): box((w, .015, .012), (cx, y, low + (z1 - low) * q / 6), "mid", bevel=0)
            g = box((w - .03, .004, z1 - low), (cx, y + .012, (low + z1) / 2), "paper", bevel=0); glow.append(g)
    e = Matrix.Translation(at) @ Matrix.Rotation(math.radians(rot), 4, "Z")
    for p in parts[n0:]: p.matrix_world = e @ p.matrix_world
n = len(parts)
wall(W, (0, D / 2, 0), 0)
span = min(1.6, D * .33); mid = DOMA / 2
wall(D, (-W / 2, 0, 0), 90, window=(mid - span / 2, mid + span / 2))
wall(D, (W / 2, 0, 0), -90, window=(-mid - span / 2, -mid + span / 2))
wall(W, (0, -D / 2, 0), 180, door=(-.8, .8))
# --- ceiling: boards on beams
m = int(D / .32)
for i in range(m): box((W, D / m - .006, .02), (0, -D / 2 + D / m * (i + .5), H + .01), "board", bevel=.004)
for x in np.linspace(-W / 2, W / 2, max(round(W / 1.4), 2) + 1)[1:-1]: box((.13, D, .16), (x, 0, H - .08), "dark", bevel=.012)
box((W, .17, .20), (0, y0 + .1, H - .12), "dark", bevel=.014)
keep(rest, n)
rest = [p for p in rest if p not in glow]
bake(sys.argv[1], samples=int(sys.argv[4]) if len(sys.argv) > 4 else 24, ao=.7, ao_dist=.7, groups={"floor": (floor, 2048), "walls": (rest, 2048)}, keep={"glow": glow}, rough=.9)
