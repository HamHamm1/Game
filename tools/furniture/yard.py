"""python3 yard.py <out dir> <work dir> <piece>...   What stands outdoors, and the fishing."""
from pieces import *
from kit import Matrix, Vector


def roof(w, d, z, rise, m="dark", over=.0, t=.03, boards=7):
    """Two boarded slopes along x with a ridge."""
    a = math.atan2(rise, d / 2); L = math.hypot(rise, d / 2)
    for s in (-1, 1):
        for i in range(boards):
            k = (i + .5) / boards; box((w, L / boards * 1.25, t), (0, s * (d / 2) * (1 - k), z + rise * k + t * .6), m, rot=(-s * math.degrees(a) - s * -4, 0, 0), bevel=.005, grain=0)
    box((w + .06, .09, .05), (0, 0, z + rise + .035), "mid", bevel=.012)


def straw_roll(at, r, L, axis="x", ties=3):
    n = len(parts); lathe([(0, 0), (r * .8, .01), (r, .05), (r * 1.02, L / 2), (r, L - .05), (r * .8, L - .01), (0, L)], (0, 0, -L / 2), "straw", 18)
    for i in range(ties): z = -L / 2 + L * (i + 1) / (ties + 1); lathe([(r * .98, z - .014), (r * 1.06, z), (r * .98, z + .014)], (0, 0, 0), "pale", 18)
    for p in parts[n:]: p.matrix_world = Matrix.Translation(at) @ (Matrix.Rotation(math.pi / 2, 4, "Y") if axis == "x" else Matrix.Identity(4)) @ p.matrix_world


def well():
    for i in range(4):                                                     # crossed planks
        for s in (-1, 1):
            z = .10 + i * .17; box((1.18, .075, .155), (0, s * .46, z), "mid", bevel=.012); box((.075, 1.18, .155), (s * .46, 0, z + .02), "mid", bevel=.012)
    box((.86, .86, .02), (0, 0, .30), "black", bevel=0)
    for s in (-1, 1): box((.09, .09, 2.0), (s * .56, 0, 1.0), "dark", bevel=.012, grain=2); rod((s * .56, 0, 1.70), (s * .36, 0, 1.90), .028, "dark", 7)
    box((1.30, .09, .09), (0, 0, 1.94), "dark"); roof(1.55, 1.15, 1.93, .42)
    for s in (-1, 1): plate([(s * .62, -.46, 1.97), (s * .62, .46, 1.97), (s * .62, 0, 2.33)], (.02, 0, 0), "mid")
    n = len(parts); lathe([(0, -.03), (.12, -.03), (.12, -.018), (.095, 0), (.12, .018), (.12, .03), (0, .03)], (0, 0, 0), "mid", 20)
    parts[n].matrix_world = Matrix.Translation((0, 0, 1.72)) @ Matrix.Rotation(math.pi / 2, 4, "X"); rod((0, 0, 1.90), (0, 0, 1.70), .014, "iron", 6)
    rod((-.097, 0, 1.72), (-.10, 0, 1.22), .010, "straw", 6); rod((.097, 0, 1.72), (.10, 0, .35), .010, "straw", 6)
    lathe([(0, 0), (.10, 0), (.125, .22), (.112, .22), (.092, .03), (0, .03)], (-.10, 0, .88), "pale", 16)
    for z, r in ((.93, .111), (1.05, .123)): lathe([(r - .006, z - .01), (r + .004, z), (r - .006, z + .01)], (-.10, 0, 0), "iron", 16)
    tube([(-.215, 0, 1.09), (-.19, 0, 1.20), (-.10, 0, 1.24), (-.01, 0, 1.20), (.015, 0, 1.09)], .008, "iron", 6)
    lathe([(0, 0), (.14, 0), (.17, .20), (.155, .20), (.13, .03), (0, .03)], (.80, -.42, 0), "pale", 18); lathe([(.146, .055), (.153, .065), (.148, .075)], (.80, -.42, 0), "iron", 18)


def stone_lantern():
    hexa = lambda P, m, z=0, rot=0: lathe(P, (0, 0, z), m, 6, rot=(0, 0, rot), smooth=False)
    hexa([(0, 0), (.36, 0), (.36, .10), (.30, .14), (0, .14)], "moss"); hexa([(0, 0), (.25, 0), (.24, .07), (.17, .12), (0, .12)], "stone", .14)
    lathe([(0, 0), (.125, 0), (.115, .28), (.135, .30), (.135, .34), (.115, .36), (.12, .62), (0, .62)], (0, 0, .25), "stone", 16)
    hexa([(0, 0), (.14, 0), (.28, .09), (.30, .15), (0, .15)], "stone", .86)
    n = len(parts); hexa([(.145, .02), (.145, .27)], "paper", 1.0)
    for i in range(6): a = i * math.tau / 6; box((.055, .055, .29), (math.cos(a) * .18, math.sin(a) * .18, 1.145), "stone", rot=(0, 0, math.degrees(a)), bevel=.008)
    hexa([(0, 0), (.21, 0), (.21, .03), (0, .03)], "stone", 1.28)
    hexa([(0, 0), (.40, .0), (.42, .035), (.36, .075), (.20, .16), (.09, .21), (0, .21)], "stone", 1.30)
    for i in range(6): a = i * math.tau / 6; soft((.09, .06, .08), (math.cos(a) * .40, math.sin(a) * .40, 1.365), "moss", rot=(0, -20, math.degrees(a)), cuts=3)
    lathe([(0, 0), (.07, 0), (.10, .03), (.065, .05), (.085, .10), (.06, .16), (.012, .21), (0, .215)], (0, 0, 1.50), "stone", 14)
    return {"glow": [parts[n]]}


def cart():
    for s in (-1, 1):
        n = len(parts); R = .43
        lathe([(R - .055, -.03), (R, -.03), (R, .03), (R - .055, .03), (R - .055, -.03)], (0, 0, 0), "dark", 28, smooth=False); lathe([(0, -.06), (.065, -.05), (.07, .05), (.03, .075), (0, .075)], (0, 0, 0), "dark", 14)
        for i in range(8): a = i * math.tau / 8; rod((math.cos(a) * .05, math.sin(a) * .05, 0), (math.cos(a) * (R - .04), math.sin(a) * (R - .04), 0), .020, "mid", 7)
        for p in parts[n:]: p.matrix_world = Matrix.Translation((s * .52, .08, R)) @ Matrix.Rotation(s * math.pi / 2, 4, "Y") @ p.matrix_world
    rod((-.55, .08, .43), (.55, .08, .43), .028, "iron", 8)
    for i in range(7): box((.118, 1.30, .028), (-.36 + i * .12, .10, .56), "mid", grain=1)
    for s in (-1, 1): box((.05, 2.35, .06), (s * .37, -.42, .515), "dark", grain=1); box((.028, 1.30, .17), (s * .425, .10, .66), "mid", grain=1)
    box((.86, .028, .17), (0, .75, .66), "mid"); box((.80, .05, .05), (0, -1.57, .53), "dark")
    for s in (-1, 1): box((.045, .045, .50), (s * .37, -.62, .25), "dark", grain=2)
    for x, y, z in ((0, .52, .755), (0, .16, .755), (0, .34, 1.035)): straw_roll((x, y, z), .175, .70)
    soft((.36, .30, .24), (-.16, -.28, .69), "cream", round_=.3, sag=.12); soft((.32, .28, .20), (.20, -.30, .67), "straw", round_=.3, sag=.1)


def barrels():
    for x, z, y in ((-.31, 0, 0), (.31, 0, .02), (0, .60, .01)):
        lathe([(0, .01), (.24, .01), (.285, .06), (.295, .29), (.285, .52), (.24, .575), (0, .575)], (x, y, z), "cream", 26); lathe([(0, 0), (.235, 0), (.235, .025), (0, .025)], (x, y, z + .565), "pale", 22)
        for h in (.09, .49): lathe([(.283, h - .03), (.302, h - .01), (.302, h + .01), (.283, h + .03)], (x, y, z), "straw", 26)
        for i in range(8): a = i * math.tau / 8 + .2; tube([(x + math.cos(a) * .235, y + math.sin(a) * .235, z + .585), (x + math.cos(a + .39) * .306, y + math.sin(a + .39) * .306, z + .29), (x + math.cos(a) * .235, y + math.sin(a) * .235, z + .01)], .007, "straw", 5)
        on = lambda a, b, off: (x + math.sin(a / .3) * (.301 + off), y - math.cos(a / .3) * (.301 + off), z + .29 + b)
        disc = lambda cx, cz, r, m, off, n=14: sheet(lambda u, v: on(cx + math.cos(u * math.tau) * r * v, cz - math.sin(u * math.tau) * r * v, off), m, n, 2)
        disc(0, 0, .135, "red", .002, 24)                                  # a white blossom on red
        for i in range(5): a = i * math.tau / 5 + math.pi / 2; disc(math.cos(a) * .056, math.sin(a) * .056, .040, "plain", .005)
        disc(0, 0, .024, "gold", .008)


def scarecrow():
    rod((0, 0, 0), (0, 0, 1.55), .030, "bamboo", 9); rod((-.72, 0, 1.16), (.72, 0, 1.20), .024, "bamboo", 9)
    fold = lambda x: .02 * math.sin(x * 21)
    for s in (-1, 1): sheet(lambda u, v: ((u - .5) * (.46 + .26 * v), s * (.075 + .06 * v) + fold(u + s), 1.27 - v * .72 - .03 * math.sin(u * 15) * v), "indigo", 20, 14)
    for s in (-1, 1):
        for k in (-1, 1): sheet(lambda u, v: (s * (.20 + u * .42), k * .07 * (1 - .3 * u) + .01 * math.sin(u * 14), 1.29 - v * (.22 + .07 * u) + .01 * s), "indigo", 10, 8)
        for i in range(9): a = i * .7; rod((s * .60, math.cos(a) * .02, 1.18 + math.sin(a) * .02), (s * random.uniform(.76, .86), math.cos(a) * .08, 1.15 + math.sin(a) * .08), .007, "straw", 4, .003)
        plate([(s * .02, -.10, 1.29), (s * .10, -.09, 1.29), (0, -.135, 1.02), (-s * .06, -.135, 1.02)], (0, .012, 0), "rose")
    lathe([(.255, .80), (.262, .84), (.255, .88)], (0, 0, 0), "straw", 18).matrix_world = Matrix.Translation((0, 0, .22)) @ Matrix.Diagonal((1.05, .48, .80, 1))
    for i in range(14): a = i * .9; rod((math.cos(a) * .10, math.sin(a) * .06, .62), (math.cos(a) * random.uniform(.2, .3), math.sin(a) * .13, random.uniform(.40, .50)), .009, "straw", 4, .003)
    lathe([(0, 0), (.06, .01), (.115, .08), (.12, .16), (.09, .24), (0, .27)], (0, 0, 1.29), "cream", 18); lathe([(.05, 0), (.075, .02), (.05, .045)], (0, 0, 1.285), "straw", 14)
    for s in (-1, 1): tube([(s * .028, -.112, 1.455), (s * .05, -.107, 1.468), (s * .072, -.092, 1.455)], .006, "black", 5)
    tube([(-.035, -.108, 1.385), (0, -.114, 1.372), (.035, -.108, 1.385)], .006, "black", 5); soft((.02, .02, .03), (0, -.122, 1.42), "rose", cuts=2)
    lathe([(0, .20), (.05, .185), (.18, .10), (.33, 0), (.335, .008), (.18, .125), (.05, .21), (0, .222)], (0, 0, 1.475), "straw", 28)
    for r, z in ((.12, .152), (.22, .085)): lathe([(r - .008, z), (r, z + .012), (r + .008, z - .004)], (0, 0, 1.478), "pale", 24)


def shrine():
    box((1.10, 1.0, .14), (0, .10, .07), "stone", bevel=.025, seg=2); box((.86, .72, .14), (0, .20, .21), "stone", bevel=.02, seg=2); box((.40, .18, .09), (0, -.32, .175), "stone", bevel=.015)
    for x in (-1, 1):
        for y in (-1, 1): box((.05, .05, .62), (x * .25, .22 + y * .20, .59), "red", bevel=.006, grain=2)
    box((.62, .52, .035), (0, .20, .36), "mid"); box((.47, .37, .46), (0, .24, .60), "mid", grain=2)
    for s in (-1, 1):
        box((.20, .015, .36), (s * .105, .048, .575), "pale", grain=2); box((.012, .02, .36), (s * .105, .040, .575), "dark", bevel=0); box((.20, .02, .012), (s * .105, .040, .60), "dark", bevel=0); soft((.022, .018, .022), (s * .022, .036, .57), "gold", cuts=2)
    box((.66, .56, .035), (0, .20, .87), "dark"); roof(.96, .98, .88, .34, "dark", boards=6)
    for p in parts[-13:]: p.location.y += .16
    for s in (-1, 1): plate([(s * .30, -.10, .89), (s * .30, .42, .89), (s * .30, .16, 1.17)], (.018, 0, 0), "mid")
    for s in (-1, 1): rod((s * .36, .16 - .07, 1.24), (s * .36, .16 + .16, 1.42), .013, "dark", 6); rod((s * .36, .16 + .07, 1.24), (s * .36, .16 - .16, 1.42), .013, "dark", 6)
    P = [(-.27 + .54 * i / 10, -.045, .84 - .05 * math.sin(i / 10 * math.pi)) for i in range(11)]; tube(P, .017, "straw", 8)
    for x in (-.15, .0, .15):
        z = .775; 
        for k in range(3): plate([(x - .018 + k * .014, -.062, z - k * .045), (x + .018 + k * .014, -.062, z - k * .045), (x + .018 + k * .014, -.062, z - .05 - k * .045), (x - .018 + k * .014, -.062, z - .05 - k * .045)], (0, .003, 0), "plain")
    for s in (-1, 1): rod((s * .36, -.72, 0), (s * .33, -.72, 1.12), .036, "red", 12); lathe([(0, 0), (.055, 0), (.055, .07), (.04, .09), (0, .09)], (s * .36, -.72, 0), "black", 12)
    box((.86, .045, .06), (0, -.72, .90), "red", bevel=.008); box((.055, .03, .10), (0, -.72, .985), "dark")
    for i in range(8):
        t = (i + .5) / 8 * 2 - 1; box((1.12 / 8 + .012, .07, .055), (t * .56, -.72, 1.09 + .045 * t * t), "red", rot=(0, -math.degrees(.16 * t), 0), bevel=.004); box((1.18 / 8 + .012, .10, .035), (t * .59, -.72, 1.135 + .05 * t * t), "black", rot=(0, -math.degrees(.17 * t), 0), bevel=.004)
    for s in (-1, 1): lathe([(0, 0), (.028, 0), (.035, .03), (.02, .06), (.026, .075), (0, .07)], (s * .16, -.31, .22), "plain", 12); soft((.05, .03, .08), (s * .16, -.31, .32), "leaf", cuts=3)
    lathe([(0, 0), (.03, 0), (.045, .02), (.04, .02), (0, .01)], (0, -.32, .22), "plain", 14)


def parasol():
    for x in (-.62, .62):
        for y in (-.24, .24): box((.055, .055, .36), (x, y, .18), "dark", grain=2)
    box((1.50, .62, .05), (0, 0, .385), "dark", bevel=.01); box((1.42, .64, .02), (0, 0, .417), "felt", bevel=.006)
    for s in (-1, 1): sheet(lambda u, v: ((u - .5) * 1.42, s * (.322 + .012 * v + .006 * math.sin(u * 40) * v), .425 - v * .20), "felt", 40, 4)
    P = (-.0, .52); lathe([(0, 0), (.20, 0), (.20, .07), (.16, .10), (0, .10)], (P[0], P[1], 0), "stone", 18); rod((P[0], P[1], .08), (P[0], P[1], 2.40), .026, "dark", 10)
    n = 28; R, H = 1.30, .42
    def canopy(u, v):
        a = u * math.tau; f = u * n % 1; k = 1 - .035 * math.sin(f * math.pi) * v
        return (P[0] + math.cos(a) * R * v * k, P[1] + math.sin(a) * R * v * k, 2.38 - H * v ** 1.25)
    sheet(canopy, "felt", n * 2, 8)
    for v, w in ((.80, .015), (.34, .012)): tube([tuple(Vector(canopy(i / n, v)) + Vector((0, 0, .006))) for i in range(n + 1)], w, "gold", 5)
    for i in range(n): a = canopy(i / n, 1); rod((P[0], P[1], 2.36), (a[0], a[1], a[2] - .008), .007, "pale", 4); q = canopy(i / n, .5); rod((P[0], P[1], 1.98), (q[0], q[1], q[2] - .01), .005, "pale", 4)
    lathe([(0, 0), (.05, 0), (.06, .06), (0, .06)], (P[0], P[1], 1.94), "dark", 12); lathe([(0, 0), (.075, 0), (.05, .06), (.02, .12), (0, .14)], (P[0], P[1], 2.36), "black", 14)
    box((.34, .24, .018), (.40, 0, .437), "black", bevel=.005)
    for y in (-.05, .05): lathe([(0, 0), (.02, 0), (.032, .02), (.034, .05), (.028, .05), (0, .035)], (.47, y, .446), "glaze", 14)
    rod((.27, -.07, .468), (.40, .06, .468), .003, "pale", 5)
    for k, m in enumerate(("petal", "plain", "leaf")): soft((.034, .034, .034), (.295 + k * .034, -.045 + k * .034, .468), m, cuts=4, round_=.6)


def lamp_post():
    """Holds the owner's hanging lantern .30 m out at 2.27 m."""
    lathe([(0, 0), (.17, 0), (.185, .05), (.16, .13), (.11, .17), (0, .17)], (0, 0, -.03), "stone", 14)
    post([(0, 0, .10, .064), (.003, 0, .7, .060), (-.004, .003, 1.4, .058), (.002, 0, 2.10, .056), (0, 0, 2.56, .055)], "dark")
    box((.72, .075, .085), (.14, 0, 2.38), "dark", bevel=.012, hewn=2); box((.03, .09, .03), (-.10, 0, 2.38), "pale", bevel=.004)
    tube([(.045, 0, 2.02), (.13, 0, 2.20), (.30, 0, 2.34)], .024, "mid", 8)
    for s in (-1, 1): box((.24, .15, .018), (0, s * .052, 2.585), "mid", rot=(-s * 24, 0, 0), bevel=.005, grain=0)
    box((.27, .05, .03), (0, 0, 2.625), "dark", bevel=.008)
    tube([(.30, 0, 2.35), (.30, 0, 2.30), (.325, 0, 2.27), (.30, 0, 2.245), (.28, 0, 2.262)], .0055, "iron", 6)
    for z in (.34, 2.22): n = .067 if z < 1 else .060; box((n * 2, n * 2, .035), (0, 0, z), "iron", bevel=.004)
    tube([(-.062, -.03, 1.35), (-.095, -.03, 1.34), (-.095, -.03, 1.30)], .005, "iron", 5); cloth = [(-.10, -.03, 1.30), (-.105, -.02, 1.18), (-.10, -.035, 1.02)]; tube(cloth, .007, "pale", 5)


def koinobori():
    lathe([(0, 0), (.22, 0), (.20, .12), (.10, .16), (0, .16)], (0, 0, 0), "stone", 16); rod((0, 0, .1), (0, 0, 4.7), .038, "bamboo", 10, .024)
    for z in (1.0, 1.9, 2.8, 3.7): lathe([(.030, z - .012), (.044, z), (.030, z + .012)], (0, 0, 0), "bamboo", 10)
    soft((.13, .13, .13), (0, 0, 4.74), "gold", cuts=4, round_=.6)
    for i in range(8): a = i * math.tau / 8; plate([(0, 0, 0), (math.cos(a) * .20, 0, math.sin(a) * .20), (math.cos(a + .5) * .20, 0, math.sin(a + .5) * .20)], (0, .006, 0), "red" if i % 2 else "gold", at=(0, -.05, 4.58))
    mat("c0", (.86, .85, .80), (.10, .10, .13), "back"); mat("c1", (.93, .84, .76), (.72, .13, .09), "back"); mat("c2", (.86, .88, .88), (.12, .24, .46), "back")
    for k, (z, L, col) in enumerate(((4.15, 1.75, "c0"), (3.45, 1.45, "c1"), (2.85, 1.15, "c2"))):
        n = len(parts); h = L * .125; w = lambda t: .05 * math.sin(t * 7 + k) * t * L; dark = ("black", "red", "indigo")[k]
        loft([(-L * t, h * r * .62, h * r, w(t)) for t, r in ((0, .85), (.06, .98), (.2, 1), (.4, .92), (.6, .74), (.78, .52), (.86, .46))], col, 16, open_=True)
        lathe([(h * .80, -.02), (h * .92, 0), (h * .80, .02)], (0, 0, 0), "plain", 16).matrix_world = Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Diagonal((.66, 1, 1, 1))
        y = -L * .84; q = w(.86); plate([(0, y, q + h * .45), (0, y - L * .20, q + h * 1.5), (0, y - L * .13, q), (0, y - L * .20, q - h * 1.5), (0, y, q - h * .45)], (.012, 0, 0), dark)
        plate([(0, -L * .25, w(.25) + h * .9), (0, -L * .33, w(.3) + h * 1.6), (0, -L * .58, w(.55) + h * .85)], (.01, 0, 0), dark)
        for s in (-1, 1):
            plate([(s * h * .55, -L * .22, w(.2) - h * .5), (s * h * 1.25, -L * .38, w(.3) - h * 1.15), (s * h * .5, -L * .36, w(.3) - h * .5)], (0, 0, .010), dark)
            c = (s * h * .60, -L * .085, w(.08) + h * .28)
            for r, m, o in ((.36, "plain", 0), (.21, "black", .008), (.07, "plain", .015)): soft((.02, h * r * 2, h * r * 2), (c[0] + s * o, c[1], c[2]), m, cuts=4)
            for i in range(5):
                for j in range(3): t = .22 + i * .11; r_ = 1.02 - .5 * max(0, t - .25); a = math.radians(-22 + j * 26); tube([(s * h * .62 * r_ * math.cos(a + e * .20) * 1.02, -L * (t - abs(e) * .035 + .02 * (j % 2)), w(t) + h * r_ * math.sin(a + e * .20)) for e in (-1, 0, 1)], .006, "plain", 4)
        for p in parts[n:]: p.matrix_world = Matrix.Translation((.0, -.10, z)) @ Matrix.Rotation(math.radians(6 + k * 3), 4, "X") @ p.matrix_world
        for s in (-1, 1): rod((0, -.02, z + s * .02), (s * h * .5, -.10, z), .004, "cream", 4)
    for p in parts: p.matrix_world = Matrix.Rotation(math.pi / 2, 4, "Z") @ p.matrix_world


def deer_scare():
    lathe([(0, 0), (.30, 0), (.34, .10), (.34, .22), (.30, .26), (.23, .26), (.20, .17), (0, .15)], (.28, 0, 0), "stone", 18); lathe([(0, .215), (.217, .215)], (.28, 0, 0), "water", 18)
    for s in (-1, 1): rod((-.36, s * .085, 0), (-.36, s * .085, .52), .024, "bamboo", 8)
    rod((-.36, -.12, .43), (-.36, .12, .43), .010, "dark", 6)
    a, b = Vector((-.86, 0, .30)), Vector((.12, 0, .56)); rod(a, b, .042, "bamboo", 12)
    for t in (.18, .5, .82): q = a.lerp(b, t); n = len(parts); lathe([(.040, -.012), (.050, 0), (.040, .012)], (0, 0, 0), "bamboo", 12); parts[n].matrix_world = Matrix.Translation(q) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    n = len(parts); lathe([(0, 0), (.034, 0), (.034, .003), (0, .003)], (0, 0, 0), "black", 12); parts[n].matrix_world = Matrix.Translation(b + (b - a).normalized() * .001) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    rod((.44, .40, 0), (.44, .40, .86), .034, "bamboo", 10); rod((.46, .46, .80), (.20, .02, .70), .024, "bamboo", 9); lathe([(.034, -.01), (.043, 0), (.034, .01)], (.44, .40, .84), "bamboo", 10)
    soft((.30, .22, .12), (-.88, 0, .05), "stone", round_=.6, cuts=6)
    rod((.50, -.16, .275), (.10, .16, .275), .010, "bamboo", 6); lathe([(0, 0), (.045, 0), (.05, .06), (.042, .06), (.038, .012), (0, .012)], (.12, .14, .27), "bamboo", 12)


def chop_block():
    lathe([(0, 0), (.27, 0), (.245, .06), (.235, .30), (.24, .36)], (0, 0, 0), "bark", 20, smooth=False); lathe([(0, .362), (.10, .362), (.238, .360)], (0, 0, 0), "pale", 20)
    for r in (.06, .11, .16, .205): lathe([(r - .003, .3625), (r, .3645), (r + .003, .3625)], (.008, .004, 0), "mid", 20)
    n = len(parts); tube([(0, 0, 0), (.01, 0, .28), (-.005, 0, .55), (.02, 0, .72)], .015, "pale", 8)
    plate([(-.035, 0, -.045), (.035, 0, -.055), (.13, 0, -.085), (.135, 0, .055), (.035, 0, .035), (-.035, 0, .035)], (0, .030, 0), "iron"); plate([(.12, 0, -.083), (.15, 0, -.088), (.155, 0, .058), (.125, 0, .053)], (0, .012, 0), "plain")
    for p in parts[n:]: p.matrix_world = Matrix.Translation((.03, .02, .46)) @ Matrix.Rotation(math.radians(112), 4, "Y") @ Matrix.Rotation(math.radians(-8), 4, "X") @ p.matrix_world
    def split(at, rz, L=.40):
        n = len(parts); r = .095; arc = [(math.cos(a) * r, 0, math.sin(a) * r) for a in [math.radians(q) for q in range(20, 161, 28)]]
        plate(arc + [(0, 0, 0)], (0, L, 0), "pale"); plate([(x * 1.08, 0, z * 1.08) for x, _, z in arc] + [(x * .97, 0, z * .97) for x, _, z in arc[::-1]], (0, L * .99, 0), "bark")
        for p in parts[n:]: p.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ p.matrix_world
    for at, a in (((.50, .10, 0), 5), ((.68, .10, 0), -4), ((.59, .10, .095), 2), ((-.46, -.24, 0), 62), ((-.36, .34, 0), 130), ((.20, -.44, 0), 100)): split(at, a)


def harvest():
    def crate(x, y, z, w=.60, d=.42, h=.26):
        for s in (-1, 1):
            for k in range(3): box((w, .018, h / 3 - .012), (x, y + s * d / 2, z + h * (k + .5) / 3), "pale"); box((.018, d, h / 3 - .012), (x + s * w / 2, y, z + h * (k + .5) / 3), "pale")
            for t in (-1, 1): box((.035, .035, h), (x + s * (w / 2 - .025), y + t * (d / 2 - .025), z + h / 2), "mid", grain=2)
        box((w, d, .02), (x, y, z + .02), "pale")
    crate(-.34, 0, 0); crate(.34, .04, 0); crate(.0, .06, .27)
    def daikon(at, rz):
        n = len(parts); lathe([(0, 0), (.006, .02), (.028, .12), (.038, .28), (.034, .34), (0, .35)], (0, 0, -.17), "plain", 12)
        for i in range(6): a = i * 1.05; plate([(0, 0, .17), (math.cos(a) * .035 - .02, math.sin(a) * .035, .26), (math.cos(a) * .10, math.sin(a) * .10, .33), (math.cos(a) * .035 + .02, math.sin(a) * .035, .25)], (.002, .003, .002), "leaf")
        for p in parts[n:]: p.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(84), 4, "X") @ p.matrix_world
    for i in range(5): daikon((-.52 + i * .085, -.02 + (i % 2) * .02, .22 + (i % 2) * .03), 180 + random.uniform(-8, 8))
    for x, y, z in ((.18, -.02, .24), (.36, .02, .25), (.52, -.01, .24), (.27, .14, .25), (.45, .15, .25)):
        for k in range(3): soft((.17 - k * .035, .17 - k * .035, .13 + k * .02), (x, y, z), "leaf" if k < 1 else "bamboo", rot=(k * 18, k * 12, k * 50), cuts=2, sag=.10, round_=.6)
    for i in range(9):
        a = random.uniform(150, 210); at = (-.20 + (i % 5) * .10, .04 + (i // 5) * .05, .51 + (i // 5) * .045); n = len(parts)
        lathe([(0, 0), (.008, .02), (.024, .15), (.026, .19), (.012, .205), (0, .205)], (0, 0, -.10), "orange", 10); 
        for q in range(3): rod((0, 0, .10), (math.cos(q * 2.1) * .03, math.sin(q * 2.1) * .03, .19), .004, "leaf", 4)
        for p in parts[n:]: p.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(a), 4, "Z") @ Matrix.Rotation(math.radians(82), 4, "X") @ p.matrix_world
    for x, y, r in ((.78, -.14, .16), (-.80, -.10, .13)):                   # pumpkins
        for i in range(9): a = i * math.tau / 9; soft((r * 1.05, r * .72, r * 1.15), (x + math.cos(a) * r * .55, y + math.sin(a) * r * .55, r * .57), "moss" if x > 0 else "orange", rot=(0, 0, math.degrees(a)), cuts=2, round_=.6)
        tube([(x, y, r * .95), (x + .01, y, r * 1.2), (x + .04, y, r * 1.35)], .012, "bamboo", 6)


# --- the fishing (heads towards -y, so +z in the game) ----------------------

def _fish(L, w, h, col, fin, tail=1.0, eye=.010, shape=None):
    shape = shape or ((0, .12), (.03, .38), (.09, .68), (.18, .92), (.32, 1), (.5, .90), (.66, .66), (.80, .38), (.88, .28))
    loft([(L * (t - .45), w * r, h * r, 0) for t, r in shape], col, 14)
    y = lambda t: L * (t - .45)
    e = h * shape[-1][1]; plate([(0, y(.86), e), (0, y(1.0), h * 1.05 * tail), (0, y(.955), 0), (0, y(1.0), -h * 1.05 * tail), (0, y(.86), -e)], (w * .10, 0, 0), fin)
    for s in (-1, 1):
        plate([(s * w * .8, y(.20), -h * .35), (s * w * 1.75, y(.33), -h * .85), (s * w * .8, y(.27), -h * .5)], (0, 0, w * .08), fin); plate([(s * w * .55, y(.50), -h * .7), (s * w * .95, y(.60), -h * 1.35), (s * w * .4, y(.58), -h * .75)], (0, 0, w * .08), fin)
        soft((eye * .8, eye * 2, eye * 2), (s * w * .60, y(.068), h * .16), "gold", cuts=3); soft((eye * .9, eye * 1.2, eye * 1.2), (s * (w * .60 + eye * .12), y(.068), h * .16), "black", cuts=3)
    return y


def ayu():
    mat("skin", (.86, .86, .78), (.38, .42, .26), "back"); mat("fin", (.70, .64, .34), (.84, .76, .46), "mat")
    y = _fish(.22, .014, .023, "skin", "fin", 1.0, .0032); plate([(0, y(.36), .020), (0, y(.42), .045), (0, y(.56), .019)], (.0015, 0, 0), "fin"); plate([(0, y(.70), .012), (0, y(.75), .022), (0, y(.75), .010)], (.0015, 0, 0), "fin")
    for s in (-1, 1): soft((.002, .015, .009), (s * .0128, y(.24), .002), "gold", cuts=3)


def masu():
    mat("skin", (.84, .80, .74), (.30, .33, .30), "back"); mat("fin", (.44, .36, .28), (.62, .50, .38), "mat")
    y = _fish(.40, .032, .050, "skin", "fin", .95, .0052); plate([(0, y(.36), .044), (0, y(.41), .088), (0, y(.52), .070), (0, y(.55), .040)], (.003, 0, 0), "fin"); plate([(0, y(.72), .024), (0, y(.77), .044), (0, y(.77), .020)], (.003, 0, 0), "orange")
    for s in (-1, 1):
        for i in range(11): t = .20 + i * .058; r = 1 - max(0, t - .35) * 1.35; soft((.004, .012, .024), (s * .0300 * r, y(t), .004), "rose" if i % 2 else "iron", cuts=2)
        for i in range(14): t = random.uniform(.2, .7); r = 1 - max(0, t - .35) * 1.35; soft((.005, .006, .006), (s * .0215 * r, y(t), .034 * r), "black", cuts=1)


def namazu():
    mat("skin", (.62, .57, .44), (.16, .15, .12), "back"); mat("fin", (.17, .15, .12), (.30, .26, .20), "mat")
    L, w, h = .50, .062, .050; shape = ((0, .42), (.02, .74), (.07, .98), (.16, 1.05), (.26, .92), (.42, .68), (.60, .46), (.78, .28), (.90, .16))
    loft([(L * (t - .45), w * r * (1 if t < .3 else .80 - .35 * (t - .3)), h * r, -.004) for t, r in shape], "skin", 16); y = lambda t: L * (t - .45)
    plate([(0, y(.88), .010), (0, y(.96), .030), (0, y(1.0), .012), (0, y(1.0), -.016), (0, y(.96), -.032), (0, y(.88), -.014)], (.005, 0, 0), "fin"); plate([(0, y(.44), -.032), (0, y(.55), -.060), (0, y(.80), -.040), (0, y(.88), -.014)], (.004, 0, 0), "fin")
    plate([(0, y(.25), .040), (0, y(.29), .066), (0, y(.33), .036)], (.003, 0, 0), "fin")
    for s in (-1, 1):
        plate([(s * .050, y(.20), -.014), (s * .105, y(.31), -.026), (s * .046, y(.28), -.018)], (0, 0, .004), "fin"); soft((.008, .009, .008), (s * .042, y(.065), .030), "gold", cuts=3); soft((.007, .006, .006), (s * .045, y(.062), .032), "black", cuts=2)
        tube([(s * .040, y(.012), .004), (s * .085, y(-.05), .012), (s * .120, y(-.01), .002), (s * .150, y(.07), -.010)], .0028, "fin", 5); tube([(s * .018, y(.01), -.026), (s * .030, y(-.03), -.040), (s * .045, y(0), -.050)], .002, "fin", 5)
        tube([(0, y(-.006), -.008), (s * .026, y(.004), -.010), (s * .047, y(.035), -.014)], .0028, "black", 5)


def koi():
    mat("skin", (.90, .87, .80), (.82, .25, .08), "patch"); mat("fin", (.86, .80, .70), (.95, .91, .84), "mat")
    y = _fish(.78, .078, .094, "skin", "fin", 1.25, .0095); plate([(0, y(.30), .085), (0, y(.35), .165), (0, y(.48), .128), (0, y(.60), .070)], (.005, 0, 0), "fin")
    for s in (-1, 1): tube([(s * .020, y(.004), -.018), (s * .040, y(-.012), -.036), (s * .046, y(0), -.050)], .003, "fin", 5)


def rod_():
    P = [(0, 2.35 * t, .10 * t * t) for t in [i / 9 for i in range(10)]]                     # tip far along +y
    for i in range(9): rod(P[i], P[i + 1], .0125 - .0011 * i, "bamboo", 8, .0120 - .0011 * i); n = len(parts); lathe([(.0095 - .001 * i, -.005), (.0150 - .0012 * i, 0), (.0095 - .001 * i, .005)], (0, 0, 0), "bamboo", 8); parts[n].matrix_world = Matrix.Translation(P[i + 1]) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    for i in range(9): y = -.02 + i * .032; n = len(parts); lathe([(0, 0), (.0165, .001), (.0170, .015), (.0165, .029), (0, .030)], (0, 0, 0), "indigo" if i % 2 else "rose", 10); parts[n].matrix_world = Matrix.Translation((0, y, .0)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    soft((.036, .03, .036), (0, -.03, 0), "dark", cuts=4)


def bobber():
    lathe([(0, 0), (.003, .002), (.003, .03), (.012, .042), (.019, .062), (.0195, .070)], (0, 0, -.05), "plain", 14); lathe([(.0195, .070), (.017, .085), (.007, .102), (.003, .11), (.003, .15), (0, .152)], (0, 0, -.05), "red", 14)


BIG.update({"well": 1024, "cart": 1024, "shrine": 1024, "parasol": 1024, "koinobori": 1024, "barrels": 1024, "stone_lantern": 768, "scarecrow": 768, "deer_scare": 768, "chop_block": 768, "harvest": 1024, "bobber": 128, "ayu": 256, "masu": 256, "namazu": 256})
if __name__ == "__main__":
    run(dict(globals(), rod=rod_), BIG)
