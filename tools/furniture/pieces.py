"""python3 pieces.py <out dir> <work dir> <piece>...   The furniture, one GLB each."""
import sys, math, random
from kit import *
import paintings
OUT, WORK = sys.argv[1], sys.argv[2]


def woods():
    mat("dark", (.20, .125, .08), (.36, .235, .15)); mat("mid", (.36, .235, .14), (.56, .39, .25)); mat("pale", (.58, .44, .29), (.76, .61, .43))
    mat("iron", (.095, .09, .09), (.19, .18, .175), "clay", 4); mat("indigo", (.10, .15, .27), (.17, .24, .38), "cloth")
    mat("cream", (.80, .74, .62), (.90, .85, .75), "cloth"); mat("rose", (.62, .30, .29), (.74, .42, .39), "cloth")
    mat("paper", (.90, .84, .70), (.97, .93, .83), "cloth"); mat("straw", (.55, .47, .28), (.74, .66, .43), "mat")
    mat("clay", (.36, .21, .14), (.52, .33, .22), "clay"); mat("glaze", (.17, .27, .28), (.30, .42, .41), "clay"); mat("white", (.80, .78, .72), (.91, .89, .84), "clay")
    mat("ash", (.42, .40, .38), (.62, .60, .57), "clay", 5); mat("ember", (.55, .13, .03), (1, .55, .15), "clay", 8)
    mat("leaf", (.16, .27, .12), (.30, .42, .19), "clay"); mat("petal", (.86, .56, .60), (.96, .78, .78), "clay")
    mat("red", (.52, .09, .07), (.70, .18, .12), "clay"); mat("gold", (.60, .44, .15), (.84, .68, .32), "clay"); mat("black", (.05, .05, .06), (.13, .12, .13), "clay")
    mat("stone", (.38, .39, .37), (.60, .60, .56), "clay", 3); mat("moss", (.24, .30, .15), (.44, .48, .30), "clay", 3); mat("bamboo", (.44, .46, .20), (.66, .65, .36))
    mat("felt", (.60, .10, .10), (.72, .18, .15), "cloth"); mat("orange", (.72, .30, .06), (.90, .46, .12), "clay"); mat("bark", (.19, .14, .10), (.34, .26, .19), "wood", .6)


def futon():
    soft((1.12, 2.05, .13), (0, 0, .065), "cream", sag=.10)
    soft((1.20, 1.42, .13), (0, -.33, .165), "indigo", sag=.16, cuts=14)
    soft((1.215, .26, .10), (0, .33, .185), "cream", sag=.10)          # the sheet folded over
    soft((.52, .30, .14), (0, .80, .19), "white", round_=.6)


def table():
    box((1.25, .80, .045), (0, 0, .345), "mid", bevel=.012, seg=2)
    for x in (-.51, .51):
        for y in (-.30, .30): box((.065, .065, .325), (x, y, .1625), "dark", bevel=.01)
        box((.04, .56, .06), (x, 0, .285), "dark")
    for y in (-.30, .30): box((.98, .035, .06), (0, y, .285), "dark")


def cushion():
    soft((.60, .60, .13), (0, 0, .065), "indigo", round_=.55, sag=.05)
    for x in (-1, 1):
        for y in (-1, 1): rod((x * .275, y * .275, .065), (x * .325, y * .325, .035), .008, "cream", 6)
    lathe([(0, 0), (.016, .004), (.012, .012), (0, .016)], (0, 0, .122), "cream", 8)


def chest():
    W, D, H = 1.05, .45, .98
    box((W, D, .05), (0, 0, .025), "dark"); box((W + .03, D + .02, .035), (0, 0, H - .018), "dark", bevel=.008)
    for x in (-1, 1): box((.035, D, H - .06), (x * (W / 2 - .018), 0, H / 2), "mid", grain=2)
    box((W - .05, .02, H - .08), (0, D / 2 - .012, H / 2), "mid", grain=0); box((W - .05, D - .05, H - .1), (0, .012, H / 2), "dark", bevel=0)
    def drawer(x, z, w, h):
        box((w - .012, .03, h - .012), (x, -D / 2 + .012, z), "mid", bevel=.005, grain=0)
        box((.10, .008, .05), (x, -D / 2 - .006, z), "iron", bevel=.003)
        tube([(x - .035, -D / 2 - .010, z + .008), (x - .03, -D / 2 - .032, z - .022), (x + .03, -D / 2 - .032, z - .022), (x + .035, -D / 2 - .010, z + .008)], .005, "iron", 6)
        for s in (-1, 1): box((.035, .007, h - .03), (x + s * (w / 2 - .028), -D / 2 - .005, z), "iron", bevel=.002)
    z = .055
    for h, cols in ((.27, 1), (.27, 1), (.22, 2), (.14, 3)):
        w = (W - .07) / cols
        for i in range(cols): drawer(-(W - .07) / 2 + w * (i + .5), z + h / 2, w, h)
        z += h


def irori():
    R, h = .62, .11
    for s in (-1, 1):
        box((R * 2, .12, h), (0, s * (R - .06), h / 2), "dark", bevel=.01); box((.12, R * 2 - .24, h), (s * (R - .06), 0, h / 2), "dark", bevel=.01)
    soft((R * 2 - .2, R * 2 - .2, .09), (0, 0, .045), "ash", sag=.25, cuts=12)
    for i in range(5):
        a = i * math.tau / 5 + .3; rod((math.cos(a) * .27, math.sin(a) * .27, .095), (math.cos(a) * .03, math.sin(a) * .03, .125), .026, "dark", 7, .02)
    for i in range(9):
        a = random.uniform(0, 6.28); r = random.uniform(.0, .10); soft((.06, .05, .045), (math.cos(a) * r, math.sin(a) * r, .115), "ember", rot=(0, 0, random.uniform(0, 90)), cuts=2)
    for i in range(3):                                                    # trivet
        a = i * math.tau / 3 + .9; tube([(math.cos(a) * .19, math.sin(a) * .19, .07), (math.cos(a) * .15, math.sin(a) * .15, .245)], .009, "iron", 6)
    lathe([(.135, .245), (.158, .245), (.158, .258), (.135, .258), (.135, .245)], (0, 0, 0), "iron", 20)
    lathe([(0, .262), (.09, .262), (.145, .30), (.158, .36), (.14, .42), (.085, .45), (.082, .462), (.07, .466), (.015, .474), (.012, .49), (.018, .502), (0, .506)], (0, 0, 0), "iron", 24)
    tube([(.13, 0, .37), (.19, 0, .40), (.215, 0, .44)], .016, "iron", 8)
    tube([(0, -.115, .43), (0, -.11, .53), (0, -.06, .585), (0, .06, .585), (0, .11, .53), (0, .115, .43)], .007, "iron", 6)


def andon():
    w, h = .27, .72
    box((w + .09, w + .09, .035), (0, 0, .0175), "dark", bevel=.008)
    for x in (-1, 1):
        for y in (-1, 1): box((.022, .022, h), (x * w / 2, y * w / 2, .035 + h / 2), "dark", bevel=.003)
    for z in (.17, .43, .74):
        for s in (-1, 1): box((w, .016, .016), (0, s * w / 2, z), "dark", bevel=0); box((.016, w, .016), (s * w / 2, 0, z), "dark", bevel=0)
    tube([(0, -w / 2, .755), (0, -w / 2, .84), (0, w / 2, .84), (0, w / 2, .755)], .008, "dark", 6)
    n = len(parts); box((w - .012, w - .012, .57), (0, 0, .457), "paper", bevel=0, grain=2)
    return {"glow": parts[n:]}


def shelf():
    W, D, H = 1.15, .34, 1.45
    for x in (-1, 1):
        for y in (-1, 1): box((.045, .045, H), (x * (W / 2 - .023), y * (D / 2 - .023), H / 2), "dark")
    for z in (.10, .50, .92, 1.34): box((W - .02, D - .02, .028), (0, 0, z), "mid", bevel=.005)
    for s in (-1, 1): box((.02, D, .03), (s * (W / 2 - .02), 0, 1.40), "dark")
    bowl = lambda x, z, m, r=.075: lathe([(0, 0), (r * .45, 0), (r * .45, .012), (r * .85, .035), (r, .075), (r * .93, .075), (r * .75, .038), (0, .02)], (x, random.uniform(-.03, .03), z), m, 18)
    for i in range(4): bowl(-.40 + .0 * i, .935 + i * .022, "white" if i % 2 else "glaze")
    for x, m in ((-.20, "clay"), (-.02, "white")): bowl(x, .935, m)
    lathe([(0, 0), (.06, 0), (.095, .06), (.10, .13), (.07, .19), (.045, .205), (.055, .23), (.045, .23), (0, .215)], (.20, 0, .935), "glaze", 20)
    lathe([(0, 0), (.055, 0), (.075, .05), (.075, .16), (.06, .19), (.065, .20), (0, .205)], (.41, .01, .935), "clay", 18)
    for i, x in enumerate((-.34, .02)):                                    # baskets
        soft((.32, .25, .20), (x, 0, .615), "straw", round_=.25, cuts=5); box((.33, .26, .022), (x, 0, .71), "straw", bevel=.008)
    for i in range(3): box((.22, .20 - i * .01, .045), (.38, 0, .54 + i * .047), ("indigo", "cream", "rose")[i], bevel=.018, seg=2)
    lathe([(0, 0), (.12, 0), (.15, .08), (.15, .20), (.11, .27), (.115, .29), (0, .30)], (-.33, 0, .115), "clay", 22)
    lathe([(0, 0), (.09, 0), (.125, .07), (.12, .17), (.08, .23), (.085, .245), (0, .25)], (-.02, 0, .115), "glaze", 22)
    for i in range(6): rod((.22 + i * .052 % .26, -.13, .15 + (i // 5) * .06), (.23 + i * .052 % .26, .13, .15 + (i // 5) * .06), .026, "pale", 7)


def screen():
    paintings.screen(WORK + "/screen.png"); mat("pic", (1, 1, 1), kind="image", image=WORK + "/screen.png")
    n, w, h = 4, .46, 1.45
    from mathutils import Matrix as M
    x0, y = -w * n * .5 * math.cos(math.radians(24)), 0
    for i in range(n):
        a = 24 * (1 if i % 2 == 0 else -1); c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        cx, cy = x0 + c * w / 2, y + s * w / 2 - .09
        o = box((w - .05, .012, h - .09), (cx, cy, h / 2 + .02), "pic", rot=(0, 0, a), bevel=0, pic=True)
        uv = o.data.uv_layers["pic"]
        for d in uv.data: d.uv = ((i + d.uv[0]) / n, d.uv[1])
        for q, sz in (((-1, 0), (.03, .026, h)), ((1, 0), (.03, .026, h)), ((0, -1), (w, .026, .045)), ((0, 1), (w, .026, .03))):
            dx = q[0] * (w / 2 - .015); z = h / 2 + .02 + q[1] * (h / 2 - .02)
            box(sz, (cx + c * dx, cy + s * dx, z), "dark", rot=(0, 0, a), bevel=.004)
        x0 += c * w; y += s * w


def scroll():
    paintings.scroll(WORK + "/scroll.png"); mat("pic", (1, 1, 1), kind="image", image=WORK + "/scroll.png")
    box((.50, .008, 1.18), (0, .004, .66), "indigo", bevel=0); box((.42, .008, .86), (0, -.003, .66), "pic", bevel=0, pic=True)
    for z in (.665 + .45, .665 - .46): box((.50, .010, .02), (0, -.003, z), "straw", bevel=0)
    rod((-.30, -.006, .055), (.30, -.006, .055), .020, "dark", 10); rod((-.26, -.004, 1.25), (.26, -.004, 1.25), .011, "dark", 8)
    tube([(-.16, -.004, 1.25), (0, 0, 1.36), (.16, -.004, 1.25)], .003, "cream", 5)


def rug():
    box((2.1, 1.45, .014), (0, 0, .007), "straw", bevel=.004, grain=0)
    for s in (-1, 1): box((2.1, .07, .018), (0, s * .70, .009), "indigo", bevel=.004)
    for s in (-1, 1): box((.05, 1.34, .017), (s * 1.03, 0, .0085), "rose", bevel=.004)


def jar():
    lathe([(0, 0), (.15, 0), (.20, .06), (.265, .22), (.27, .36), (.23, .48), (.175, .54), (.19, .565), (.185, .58), (.15, .575), (.14, .53), (0, .50)], (0, 0, 0), "clay", 32)
    lathe([(0, 0), (.195, 0), (.195, .022), (0, .026)], (0, 0, .58), "pale", 28); box((.30, .045, .03), (0, 0, .617), "dark")
    rod((.10, -.06, .61), (.33, -.22, .66), .009, "pale", 7); lathe([(0, 0), (.045, .005), (.05, .055), (.043, .055), (.038, .012), (0, .012)], (.08, -.05, .606), "pale", 14)


def vase():
    lathe([(0, 0), (.05, 0), (.085, .05), (.09, .10), (.055, .17), (.028, .205), (.032, .235), (.026, .235), (.02, .20), (0, .19)], (0, 0, 0), "glaze", 24)
    for i in range(5):
        a = i * 2.4; l = random.uniform(.20, .34); p = [(0, 0, .20)]
        for k in range(1, 5): t = k / 4; p.append((math.cos(a) * .17 * t ** 1.4, math.sin(a) * .12 * t ** 1.4, .20 + l * t))
        tube(p, .0035, "dark", 5)
        for k in range(7):
            t = random.uniform(.45, 1); x = (math.cos(a) * .17 * t ** 1.4, math.sin(a) * .12 * t ** 1.4, .20 + l * t)
            o = tuple(q + random.uniform(-.022, .022) for q in x)
            if k == 0: soft((.05, .02, .012), o, "leaf", rot=(random.uniform(-40, 40), 0, random.uniform(0, 360)), cuts=3); continue
            for j in range(5):
                b = j * math.tau / 5; box((.024, .018, .004), (o[0] + math.cos(b) * .012, o[1] + math.sin(b) * .012, o[2]), "petal", rot=(0, -25, math.degrees(b)), bevel=0)


def tea():
    box((.46, .32, .014), (0, 0, .014), "dark", bevel=.005)
    for x in (-1, 1): box((.014, .32, .034), (x * .223, 0, .017), "dark", bevel=.004)
    for y in (-1, 1): box((.46, .014, .034), (0, y * .153, .017), "dark", bevel=.004)
    z = .021
    lathe([(0, 0), (.045, 0), (.075, .03), (.08, .06), (.06, .092), (.04, .10), (.038, .106), (.012, .112), (.01, .12), (.014, .13), (0, .134)], (-.09, .02, z), "glaze", 24)
    tube([(-.02, .02, z + .055), (.015, .02, z + .07), (.03, .02, z + .095)], .010, "glaze", 8)
    tube([(-.09, -.05, z + .095), (-.09, -.045, z + .15), (-.09, .0, z + .178), (-.09, .04, z + .178), (-.09, .085, z + .15), (-.09, .09, z + .095)], .005, "straw", 6)
    for x, y in ((.10, -.07), (.165, .02), (.09, .09)):
        lathe([(0, 0), (.02, 0), (.03, .02), (.032, .052), (.028, .052), (.026, .036), (0, .034)], (x, y, z), "white", 16)


def books():
    z = 0
    for i, m in enumerate(("indigo", "rose", "cream", "glaze", "indigo")):
        w, d, h = random.uniform(.17, .21), random.uniform(.24, .28), random.uniform(.022, .034); a = random.uniform(-14, 14)
        box((w, d, .003), (0, 0, z + .0015), m, rot=(0, 0, a), bevel=0); box((w - .008, d - .008, h - .004), (.002, 0, z + h / 2), "paper", rot=(0, 0, a), bevel=0, grain=2); box((w, d, .003), (0, 0, z + h - .0015), m, rot=(0, 0, a), bevel=0)
        z += h
    rod((-.10, -.10, z + .006), (.07, .11, z + .006), .005, "pale", 7); rod((.07, .11, z + .006), (.088, .133, z + .003), .005, "dark", 7, .001)


BIG = {"futon": 768, "chest": 1024, "shelf": 1024, "screen": 1024, "irori": 768, "rug": 768, "scroll": 768, "table": 768}


def run(ns, big):
    for name in sys.argv[3:]:
        reset(sum(map(ord, name))); woods()
        k = ns[name]() or {}
        held = [p for v in k.values() for p in v]
        bake(f"{OUT}/{name}.glb", groups={"main": ([p for p in parts if p not in held], big.get(name, 512))}, keep=k, ao=.35 if name == "kimono" else .75,
             rough=.55 if name in ("tea", "vase", "jar", "daruma", "cat", "hibachi") else .85)


if __name__ == "__main__":
    run(globals(), BIG)
