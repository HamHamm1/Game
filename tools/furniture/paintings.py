"""Ink pictures for the folding screen and the hanging scroll."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
rng = np.random.default_rng(5)


def ridge(w, base, rough):
    x = np.linspace(0, 1, w); y = np.full(w, base, float)
    for k in range(1, 7): y += rough / k * np.sin(x * np.pi * 2 * k * rng.uniform(.5, 1.3) + rng.uniform(0, 6))
    return y


def branch(d, x, y, a, l, w, col, depth=0):
    if l < 9: return
    nx, ny = x + np.cos(a) * l, y + np.sin(a) * l
    d.line([(x, y), (nx, ny)], fill=col, width=max(int(w), 1))
    for _ in range(2 if depth else 1): branch(d, nx, ny, a + rng.uniform(-.65, .65), l * rng.uniform(.72, .88), w * .72, col, depth + 1)


def paper(w, h, c):
    n = np.asarray(Image.fromarray((rng.random((h // 6, w // 6)) * 255).astype("u1")).resize((w, h), Image.BICUBIC), "f") / 255
    a = np.array(c, "f")[None, None] * (0.93 + .1 * n[..., None])
    return a


def screen(path):
    w, h = 1024, 768
    a = paper(w, h, (206, 176, 118))
    yy = np.arange(h)[:, None]
    for base, col, s in ((.50, (150, 146, 118), .05), (.62, (104, 118, 104), .06), (.76, (62, 82, 78), .05)):
        r = ridge(w, base * h, s * h)[None]
        k = np.clip((yy - r) / 3, 0, 1) * np.clip(1.15 - (yy - r) / (h * .22), 0, 1)
        a = a * (1 - k[..., None] * .85) + np.array(col, "f") * k[..., None] * .85
    im = Image.fromarray(np.clip(a, 0, 255).astype("u1")); d = ImageDraw.Draw(im)
    d.ellipse((690, 90, 850, 250), fill=(236, 222, 186))
    for x in (120, 210, 905):
        branch(d, x, h, -np.pi / 2 + rng.uniform(-.2, .2), 150, 17, (52, 42, 36))
    dots = ImageDraw.Draw(im)
    for _ in range(900):
        cx = rng.choice([130, 215, 900]); x, y = rng.normal(cx, 75), rng.normal(330, 85); r = rng.uniform(4, 11)
        c = [(214, 150, 150), (232, 184, 178), (196, 120, 124)][rng.integers(3)]
        dots.ellipse((x - r, y - r * .8, x + r, y + r * .8), fill=c)
    im.filter(ImageFilter.GaussianBlur(.8)).save(path)


def scroll(path):
    w, h = 384, 900
    im = Image.fromarray(np.clip(paper(w, h, (226, 214, 188)), 0, 255).astype("u1")); d = ImageDraw.Draw(im)
    d.ellipse((205, 120, 325, 240), fill=(205, 92, 66))
    ink = np.asarray(im, "f"); yy = np.arange(h)[:, None]
    for base, k0 in ((.50, .35), (.60, .6), (.72, .85)):
        r = ridge(w, base * h, .05 * h)[None]; k = np.clip((yy - r) / 3, 0, 1) * np.clip(1 - (yy - r) / (h * .15), 0, 1) * k0
        ink = ink * (1 - k[..., None]) + np.array((56, 58, 60), "f") * k[..., None]
    im = Image.fromarray(ink.astype("u1")); d = ImageDraw.Draw(im)
    for x in (70, 105, 140, 292):   # bamboo
        y, a = h, rng.uniform(-.05, .05)
        while y > 330:
            d.line([(x, y), (x + a * 70, y - 70)], fill=(48, 52, 50), width=9); y -= 75; x += a * 75
            for s in (-1, 1):
                for _ in range(2):
                    q = rng.uniform(.2, .9) * s; l = rng.uniform(35, 60)
                    d.polygon([(x, y), (x + l * np.cos(q) * s, y + 10 + l * np.sin(abs(q))), (x + l * .5 * s, y + 16)], fill=(58, 64, 60))
    im.filter(ImageFilter.GaussianBlur(.7)).save(path)
