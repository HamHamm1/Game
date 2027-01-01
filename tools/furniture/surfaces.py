"""python3 surfaces.py <out dir>   The surfaces every house interior shares: small pictures
that repeat without a seam (periodic noise), nearly grey, so that the houses' own colours
(vertex colours, see house.py) decide. One colour and one normal picture each."""
import sys
import numpy as np
from PIL import Image
OUT = sys.argv[1]; N = 512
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
# wood: the grain runs along x and wanders
w = noise(3, 4) * .035
rings = np.sin(T * (Y + w) * 9) * .5 + np.sin(T * (Y + w * 1.3) * 23 + 1) * .3
pores = noise(7, 190, .4); h = rings * .35 + pores * .8
tone = .86 + .07 * rings + .10 * pores + .05 * noise(2, 6)
save("wood", h, np.dstack([tone, tone * (.985 + .01 * rings), tone * (.965 + .02 * rings)]), 1.1)
# plaster: trowelled clay with chopped straw in it
p = noise(5, 5) * .5 + noise(60, 60, .6) * .35; c = .90 + .05 * p
straw = np.zeros((N, N))
for _ in range(210):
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
