"""python3 surfaces.py <out dir>   The surfaces every house interior shares: small pictures
that repeat without a seam (periodic noise), nearly grey, so that the houses' own colours
(vertex colours, see house.py) decide. One colour and one normal picture each."""
import sys
import numpy as np
from PIL import Image
OUT = sys.argv[1]; N = 1024
rng = np.random.default_rng(7)
fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing="ij")


def noise(sx, sy, power=1.6):
    """Periodic; features about 1/sx and 1/sy of the picture long."""
    f = np.hypot(fx / sx, fy / sy)
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-f ** 2 / 2) / (1 + f) ** power * (f > 0)).real
    return a / (np.abs(a).max() * .6)


def save(name, height, colour, depth):
    c = np.clip(colour, 0, 1)
    c = c if c.ndim == 3 else np.repeat(c[..., None], 3, 2)
    Image.fromarray((c * 255).astype("u1")).save(f"{OUT}/{name}.jpg", quality=92, subsampling=0)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth; dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
    n = np.dstack([-dx, dy, np.ones_like(dx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype("u1")).save(f"{OUT}/{name}_normal.png")


Y, X = np.mgrid[0:N, 0:N] / N
T = 2 * np.pi
# wood: rings that wander, a few knots they bend round, pores, darker weathered streaks
w = noise(2, 4) * .05
K = np.zeros((N, N)); D = np.zeros((N, N))
for kx, ky, kr in ((.22, .31, .020), (.71, .64, .026), (.50, .88, .014)):
    dx = (X - kx + .5) % 1 - .5; dy = (Y - ky + .5) % 1 - .5; r = np.hypot(dx * .38, dy)
    D += np.sign(dy) * .022 * np.exp(-(r / (kr * 1.9)) ** 2); K = np.maximum(K, np.exp(-(r / (kr * .62)) ** 4))
P = Y + w + D
rings = np.sin(T * P * 11) * .5 + np.sin(T * P * 29 + 1) * .25 + np.sin(T * (P * 5 + noise(1, 2) * .3)) * .35
pores = noise(8, 330, .35); fibre = noise(4, 90, .6); h = rings * .25 + pores * .7 + fibre * .5 - K * .8
tone = .80 + .13 * rings + .10 * pores + .12 * fibre + .09 * noise(2, 5)
tone = tone * (1 - .55 * K)
save("wood", h, np.dstack([tone, tone * (.97 + .03 * rings), tone * (.92 + .05 * rings)]), 1.5)
# plaster: trowelled clay with chopped straw in it
sweep = noise(5, 14, 1.2) * .6 + noise(12, 5, 1.2) * .5; p = sweep + noise(60, 60, .6) * .35; c = .88 + .075 * p + .04 * noise(2, 2)
straw = np.zeros((N, N))
for _ in range(520):
    x, y, a, l = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, np.pi), rng.uniform(6, 20)
    for t in np.linspace(0, l, int(l * 2)): straw[int(y + np.sin(a) * t) % N, int(x + np.cos(a) * t) % N] = rng.uniform(.5, 1)
save("plaster", p + straw * .25, np.dstack([c + straw * .06, c + straw * .045, c]), 1.0)
# tatami: rush across (x), held by warp threads
r = np.sin(T * Y * 64); k = np.sin(T * X * 16 + np.pi * (np.floor(Y * 64) % 2)); h = r * .6 + k * .25
c = .86 + .07 * r + .03 * k + .07 * noise(3, 120, .5)
save("tatami", h, np.dstack([c, c * 1.0, c * .93]), .9)
# earth: beaten floor, small stones
e = noise(7, 7) * .6 + noise(40, 40, .5) * .5; g = np.clip(noise(70, 70, .2) - .45, 0, 1) * 2
save("earth", e + g, .82 + .10 * e + .12 * g, 1.3)
# stone: split and worn
s = noise(9, 9, 1.1) * .7 + noise(90, 90, .4) * .35
save("stone", s, .84 + .11 * s, 1.5)
# cloth: plain weave
a, b = np.sin(T * X * 128), np.sin(T * Y * 128); k = np.where(np.sin(T * X * 64) * np.sin(T * Y * 64) > 0, a, b)
save("cloth", k, .88 + .05 * k + .05 * noise(6, 6), .6)


def doors(path):
    """The sliding doors: gold leaf, mist, an old pine over water, cranes."""
    import math
    from PIL import ImageDraw, ImageFilter
    W, H = 1024, 1024; r = np.random.default_rng(12)
    leaf = np.zeros((H, W)); s = 86
    for j in range(H // s + 1):
        for i in range(W // s + 1): leaf[j * s:(j + 1) * s, i * s:(i + 1) * s] = r.uniform(-.035, .035); leaf[j * s:j * s + 2, i * s:(i + 1) * s] -= .05; leaf[j * s:(j + 1) * s, i * s:i * s + 2] -= .05
    n = noise(9, 9); gold = np.dstack([.80 + leaf + n * .05, .68 + leaf + n * .05, .42 + leaf + n * .05])
    im = Image.fromarray((np.clip(gold, 0, 1) * 255).astype("u1")); y = np.arange(H)[:, None]; x = np.arange(W)[None]
    def wash(im, top, soft, col, k):
        a = np.asarray(im, "f"); m = np.clip((y - top) / soft, 0, 1) * np.clip(1 - (y - top) / 230, 0, 1) * k; return Image.fromarray((a * (1 - m[..., None]) + np.array(col, "f") * m[..., None]).astype("u1"))
    for base, col, k in ((430, (150, 152, 122), .55), (540, (98, 122, 110), .7), (660, (58, 88, 84), .8)):
        top = base + sum(46 / q * np.sin(x / W * T * q * r.uniform(.5, 1.2) + r.uniform(0, 6)) for q in range(1, 7)); im = wash(im, top, 4, col, k)
    a = np.asarray(im, "f"); m = np.clip((y - 800) / 40, 0, 1); im = Image.fromarray((a * (1 - m[..., None]) + np.array((48, 82, 96), "f") * m[..., None]).astype("u1")); d = ImageDraw.Draw(im)
    for _ in range(60):                                   # water lines
        yy = r.uniform(830, 1015); xx = r.uniform(-60, W); l = r.uniform(50, 180); d.line([(xx + t * l / 12, yy + 3.5 * math.sin(t * .9)) for t in range(13)], fill=(168, 178, 158), width=2)
    def limb(x, y, a, l, w, deep):
        pts = [(x, y)]
        for _ in range(7): a += r.uniform(-.30, .30); x += math.cos(a) * l / 7; y += math.sin(a) * l / 7; pts.append((x, y))
        for (p, q), i in zip(zip(pts, pts[1:]), range(7)): ww = int(w * (1 - i * .09)); d.line([p, q], fill=(58, 42, 34), width=ww); d.ellipse((q[0] - ww / 2, q[1] - ww / 2, q[0] + ww / 2, q[1] + ww / 2), fill=(58, 42, 34)); d.line([(p[0] - ww * .2, p[1]), (q[0] - ww * .2, q[1])], fill=(104, 78, 58), width=max(ww // 5, 1))
        ends.append((x, y))
        if deep:
            for i in (2, 3, 4, 5, 6):
                if r.random() < .75: limb(*pts[i], min(max(a + r.choice((-1, 1)) * r.uniform(.5, 1.2), -2.95), -.2), l * .58, w * .5, deep - 1)
    for x0, a0, l0 in ((70, -1.15, 560), (965, -1.95, 430)):
        ends = []; limb(x0, 860, a0, l0, 46, 2)
        for ex, ey in sorted(ends, key=lambda e: -e[1]):  # needles in flat clouds
            for dx in (-44, 0, 44):
                cx, cy, R = ex + dx + r.uniform(-8, 8), ey - r.uniform(0, 14) + abs(dx) * .22, r.uniform(34, 46)
                d.pieslice((cx - R, cy - R * .62, cx + R, cy + R * .62), 180, 360, fill=(34, 62, 46))
                for t in np.linspace(math.pi, math.tau, 15): d.line([(cx, cy), (cx + math.cos(t) * R * 1.06, cy + math.sin(t) * R * .72)], fill=(86, 116, 72), width=2)
    for bx, bw in ((40, 250), (985, 210)):                # the banks they stand on
        d.ellipse((bx - bw, 808, bx + bw, 1000), fill=(44, 66, 44)); d.ellipse((bx - bw * .9, 806, bx + bw * .86, 960), fill=(76, 98, 58))
        for _ in range(26): gx = bx + r.uniform(-bw * .8, bw * .8); gy = 822 + abs(gx - bx) * .12 + r.uniform(0, 30); d.line([(gx, gy), (gx + r.uniform(-9, 9), gy - r.uniform(16, 34))], fill=(40, 62, 40), width=3)
        for k_, rr in ((.55, 46), (.78, 32), (-.5, 40)): gx = bx + bw * k_; d.ellipse((gx - rr * 1.3, 872 - rr, gx + rr * 1.3, 872 + rr), fill=(92, 98, 94)); d.ellipse((gx - rr * 1.0, 872 - rr * .95, gx + rr * .7, 872 - rr * .1), fill=(140, 144, 134))
    for cx, cy, k in ((520, 190, 1.0), (640, 260, .8), (420, 300, .7)):   # cranes
        L = lambda pts, f: d.polygon([(cx + p * k, cy + q * k) for p, q in pts], fill=f)
        L([(-74, -34), (-20, -6), (20, -4), (78, -44), (34, 8), (0, 16), (-26, 10)], (240, 236, 222)); L([(-74, -34), (-52, -14), (-36, -10)], (38, 36, 38)); L([(78, -44), (54, -16), (40, -8)], (38, 36, 38)); d.line([(cx + 8 * k, cy + 6 * k), (cx + 30 * k, cy + 30 * k), (cx + 56 * k, cy + 34 * k)], fill=(240, 236, 222), width=int(6 * k)); d.ellipse((cx + 52 * k, cy + 29 * k, cx + 61 * k, cy + 38 * k), fill=(186, 44, 34)); d.line([(cx - 24 * k, cy + 10 * k), (cx - 70 * k, cy + 26 * k)], fill=(38, 36, 38), width=int(3 * k))
    a = np.asarray(im, "f")                               # bands of golden mist over everything
    for yy, hh, x0 in ((470, 34, .2), (600, 30, .75), (735, 36, .45), (120, 30, .85)):
        edge = yy + 10 * np.sin(x / 70.0) ; m = np.exp(-np.abs((y - edge) / hh) ** 3) * np.clip(1.25 - np.abs(x / W - x0) * 2.4, 0, 1); a = a * (1 - m[..., None]) + np.clip(gold * 1.06, 0, 1) * 255 * m[..., None]
    im = Image.fromarray(np.clip(a * (.97 + .05 * noise(120, 120, .3))[..., None], 0, 255).astype("u1")).filter(ImageFilter.GaussianBlur(.6)); im.save(path, quality=90)


doors(f"{OUT}/fusuma.jpg")
n = noise(200, 200, .2); nn = np.dstack([.5 + n * .03, .5 + np.roll(n, 9) * .03, np.ones_like(n)]); Image.fromarray((np.clip(nn, 0, 1) * 255).astype("u1")).resize((256, 256)).save(f"{OUT}/fusuma_normal.png")


def leaves(path):
    """What stands outside, as its shadow on window paper: bamboo and a branch, out of focus."""
    from PIL import ImageDraw, ImageFilter
    r = np.random.default_rng(4); S = 1024; im = Image.new("L", (S, S), 255); d = ImageDraw.Draw(im)
    def put(pts, f):
        for ox in (-S, 0, S): d.polygon([(a + ox, b) for a, b in pts], fill=f)
    for x0, lean, f in ((120, .10, 120), (330, -.06, 165), (640, .05, 105), (890, -.12, 150)):
        for k in range(10): y0, y1 = S - k * 110, S - (k + 1) * 110; w = 9 if f < 130 else 6; put([(x0 + lean * (S - y0) - w, y0), (x0 + lean * (S - y0) + w, y0), (x0 + lean * (S - y1) + w, y1), (x0 + lean * (S - y1) - w, y1)], f)
        for _ in range(75):
            t = r.uniform(.25, 1.0); x, y = x0 + lean * S * t + r.normal(0, 60), S - S * t + r.normal(0, 25); a = r.uniform(.3, 1.2) * r.choice((1, -1)) + np.pi / 2; l = r.uniform(50, 105); c, s = np.cos(a), np.sin(a); put([(x, y), (x + c * l * .4 - s * 8, y + s * l * .4 + c * 8), (x + c * l, y + s * l), (x + c * l * .4 + s * 8, y + s * l * .4 - c * 8)], f)
    im.filter(ImageFilter.GaussianBlur(7)).resize((512, 512), Image.LANCZOS).save(path, quality=88)


leaves(f"{OUT}/leaves.jpg")
