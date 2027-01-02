"""Old Japanese cloth patterns as repeating grey pictures: 0 the ground, 1 the line."""
import math
from PIL import Image, ImageDraw
K = 3


def _new(n): im = Image.new("L", (n * K, n * K), 0); return im, ImageDraw.Draw(im)


def make(name, path, n=512):
    im, d = _new(n); S = n * K
    if name == "waves":                                   # seigaiha
        c = S // 4; rows = 9
        for j in range(rows + 2):
            for i in range(-1, 6):
                x, y = (i + (j % 2) * .5) * c, (j + 1) * c / 2 - c / 2
                for q, r in enumerate((.5, .39, .28, .17)):
                    R = r * c; d.ellipse((x - R, y - R, x + R, y + R), fill=0, outline=230, width=int(c * .045))
                d.ellipse((x - c * .06, y - c * .06, x + c * .06, y + c * .06), fill=230)
    elif name == "rings":                                 # shippo
        c = S // 4
        for j in range(-1, 10):
            for i in range(-1, 10): x, y = i * c / 2, j * c / 2; d.ellipse((x - c / 2, y - c / 2, x + c / 2, y + c / 2), outline=225, width=int(c * .04)) if (i + j) % 2 == 0 else None
    elif name == "hemp":                                  # asanoha
        w = S / 4; h = S / 2; L = lambda *p: d.line([(x, y) for x, y in p], fill=230, width=int(S * .008))
        for j in range(-1, 3):
            for i in range(-1, 5):
                for ox, oy in ((0, 0), (w / 2, h / 2)):
                    x, y = i * w + ox, j * h + oy; P = [(x, y - h / 3), (x + w / 2, y - h / 6), (x + w / 2, y + h / 6), (x, y + h / 3), (x - w / 2, y + h / 6), (x - w / 2, y - h / 6)]
                    for a, b in zip(P, P[1:] + P[:1]):
                        m = ((x + a[0] + b[0]) / 3, (y + a[1] + b[1]) / 3); L((x, y), a); L(a, b); L(m, (x, y)); L(m, a); L(m, b)
    elif name == "kasuri":                                # splashed crosses
        c = S // 4
        for j in range(4):
            for i in range(4):
                x, y = (i + .5) * c, (j + .5) * c; r = c * (.26 if (i + j) % 2 else .13); w = c * .05
                for k in range(int(r * 2 / (K * 2))):
                    t = -r + k * K * 2; e = w * (1 + .35 * math.sin(k * 2.3)); d.rectangle((x + t, y - e, x + t + K, y + e), fill=230); d.rectangle((x - e, y + t, x + e, y + t + K), fill=230)
    elif name == "check":                                 # shima: thin double stripes both ways
        c = S // 8
        for i in range(8):
            for q, v in ((.15, 210), (.28, 120)): x = (i + q) * c; d.rectangle((x, 0, x + c * .05, S), fill=v)
            y = (i + .5) * c; d.rectangle((0, y, S, y + c * .04), fill=150)
    im.resize((n, n), Image.LANCZOS).save(path); return path
