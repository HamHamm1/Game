"""python3 more.py <out dir> <work dir> <piece>...   More for the house, same way."""
from pieces import *


def kotatsu():
    def quilt(u, v):
        x, y = (u - .5) * 2, (v - .5) * 2; d = max(abs(x), abs(y)); a = math.atan2(y, x)
        if d < .6: return (x / .6 * .47, y / .6 * .47, .352)
        t = (d - .6) / .4; r = .47 + .30 * t ** .8 + .018 * math.sin(a * 22) * t
        return (x / d * r, y / d * r, .352 - .335 * t ** .75 + (.012 * math.sin(a * 17) if t > .9 else 0))
    sheet(quilt, "indigo", 48, 48)
    def hem(k):
        a = k * math.tau; x, y = math.cos(a), math.sin(a); d = max(abs(x), abs(y)); r = .775 + .018 * math.sin(a * 22)
        return (x / d * r, y / d * r, .022)
    tube([hem(k / 64) for k in range(65)], .016, "rose", 6)
    box((1.0, 1.0, .04), (0, 0, .38), "mid", bevel=.012, seg=2); box((.96, .96, .02), (0, 0, .355), "dark")
    lathe([(0, 0), (.05, 0), (.13, .045), (.14, .06), (.125, .055), (.05, .015), (0, .012)], (.1, .05, .40), "straw", 20)
    for i in range(4):
        a = i * 1.7; r = .055 if i < 3 else 0
        lathe([(0, 0), (.025, .004), (.036, .022), (.026, .044), (.006, .05), (0, .047)], (.1 + math.cos(a) * r, .05 + math.sin(a) * r, .42 if i < 3 else .452), "orange", 14)


def step_chest():
    D = .42; w = .42
    def front(x, z, wd, h, n=1):
        for i in range(n):
            q = wd / n; c = x - wd / 2 + q * (i + .5)
            box((q - .014, .025, h - .014), (c, -D / 2 + .008, z + h / 2), "mid", grain=0)
            box((.055, .008, .055), (c, -D / 2 - .007, z + h / 2), "iron", bevel=.004)
            tube([(c - .025, -D / 2 - .012, z + h / 2 + .006), (c, -D / 2 - .03, z + h / 2 - .025), (c + .025, -D / 2 - .012, z + h / 2 + .006)], .0045, "iron", 6)
    for i, H in enumerate((.42, .84, 1.26)):
        x = (i - 1) * w
        box((w - .002, D, H - .03), (x, 0, (H - .03) / 2), "dark", bevel=.004, grain=2); box((w + .02, D + .02, .032), (x, -.004, H - .016), "mid", bevel=.007, grain=0)
        front(x, .03, w - .03, .36, 1 if i != 1 else 2)
    front(0, .45, w - .03, .17); front(0, .62, w - .03, .17, 2)
    for z in (.45, .60): front(w, z, w - .03, .145)
    for s in (-1, 1):                                                     # sliding slatted doors
        c = w + s * .095; box((.19, .02, .42), (c, -D / 2 + .006, 1.0), "mid", grain=2)
        for k in range(5): box((.012, .014, .38), (c - .07 + k * .035, -D / 2 - .006, 1.0), "dark", bevel=0)
    for x in (-w * 1.5, w * 1.5):
        for z in (.05, .37): box((.05, .012, .05), (x * .955, -D / 2 - .004, z), "iron", bevel=.003)


def hibachi():
    lathe([(0, 0), (.17, 0), (.175, .03), (.23, .08), (.265, .19), (.25, .29), (.235, .315), (.25, .335), (.24, .345), (.205, .345), (.20, .29), (0, .285)], (0, 0, 0), "glaze", 32)
    for z, r in ((.12, .249), (.235, .264)): lathe([(r - .01, z - .006), (r + .003, z), (r - .01, z + .006)], (0, 0, 0), "white", 32)
    lathe([(0, .325), (.08, .322), (.15, .305), (.202, .30)], (0, 0, 0), "ash", 20)
    for i in range(6): a = i * 1.1; soft((.055, .045, .045), (math.cos(a) * .045, math.sin(a) * .045, .33), "ember" if i % 3 else "black", rot=(0, 0, i * 40), cuts=2)
    for i in range(3): a = i * math.tau / 3; tube([(math.cos(a) * .13, math.sin(a) * .13, .30), (math.cos(a) * .10, math.sin(a) * .10, .40)], .007, "iron", 6)
    lathe([(.09, .398), (.112, .398), (.112, .408), (.09, .408), (.09, .398)], (0, 0, 0), "iron", 20)
    lathe([(0, .41), (.07, .41), (.105, .45), (.10, .505), (.06, .535), (.055, .545), (.01, .55), (.012, .565), (0, .572)], (0, 0, 0), "iron", 22)
    tube([(.09, 0, .46), (.14, 0, .49), (.155, 0, .52)], .011, "iron", 7); tube([(0, -.08, .52), (0, -.075, .61), (0, 0, .645), (0, .075, .61), (0, .08, .52)], .006, "iron", 6)
    for s in (0, .018): rod((-.17 - s, .03, .31), (-.26 - s, .12, .47), .004, "iron", 5)


def go_board():
    box((.46, .50, .17), (0, 0, .215), "pale", bevel=.006)
    for x in (-1, 1):
        for y in (-1, 1): lathe([(0, 0), (.028, 0), (.05, .04), (.052, .07), (.035, .10), (.035, .135)], (x * .16, y * .18, 0), "dark", 12)
    g = .0425
    for i in range(10):
        k = (i - 4.5) * g; box((.0025, g * 9, .0015), (k, 0, .3005), "black", bevel=0); box((g * 9, .0025, .0015), (0, k, .3005), "black", bevel=0)
    spots = random.sample([(i, j) for i in range(1, 9) for j in range(1, 9)], 26)
    for n, (i, j) in enumerate(spots):
        lathe([(0, 0), (.014, .001), (.0185, .005), (.014, .009), (0, .0105)], ((i - 4.5) * g, (j - 4.5) * g, .301), "black" if n % 2 else "white", 10)
    for s, m in ((-1, "black"), (1, "white")):
        lathe([(0, 0), (.05, 0), (.075, .035), (.07, .075), (.062, .075), (.06, .055), (0, .06)], (s * .33, -s * .12, 0), "dark", 20)
        for q in range(7): a = q * .9; lathe([(0, 0), (.0185, .005), (0, .0105)], (s * .33 + math.cos(a) * .035 * (q > 0), -s * .12 + math.sin(a) * .035 * (q > 0), .058), m, 8)


def shamisen():
    box((.34, .24, .03), (0, .02, .015), "dark", bevel=.008); box((.035, .05, .72), (0, .11, .37), "dark", grain=2); box((.16, .06, .03), (0, .09, .66), "dark")
    for x in (-.06, .06): rod((x, .10, .66), (x, .015, .69), .010, "dark", 7)
    n = len(parts)
    box((.20, .09, .22), (0, 0, .14), "dark", bevel=.022, seg=3); box((.175, .006, .195), (0, -.046, .14), "white", bevel=.002); box((.175, .006, .195), (0, .046, .14), "white", bevel=.002)
    box((.028, .024, .74), (0, 0, .60), "red", bevel=.006, grain=2)
    plate([(-.018, 0, .95), (.018, 0, .95), (.026, .02, 1.05), (.02, .075, 1.12), (-.02, .075, 1.12), (-.026, .02, 1.05)], (0, .022, 0), "dark")
    for i, z in enumerate((.985, 1.02, 1.055)): s = 1 if i % 2 else -1; rod((-s * .015, .008, z), (s * .085, .008, z), .007, "white", 7, .011)
    for x in (-.007, 0, .007): rod((x, -.050, .07), (x * .9, -.016, .985), .0011, "cream", 4)
    box((.035, .010, .008), (0, -.053, .10), "pale", bevel=.002); box((.075, .006, .03), (0, -.048, .20), "rose", bevel=.002)
    m = Matrix.Translation((0, -.02, .035)) @ Matrix.Rotation(math.radians(-7), 4, "X")
    for p in parts[n:]: p.matrix_world = m @ p.matrix_world
    plate([(-.05, -.09, 0), (.05, -.09, 0), (.012, .04, 0), (-.012, .04, 0)], (0, 0, .006), "white", at=(.10, -.03, .034), rot=(0, 0, 20))


def daruma():
    lathe([(0, 0), (.075, .004), (.115, .05), (.125, .11), (.11, .175), (.075, .225), (.03, .245), (0, .247)], (0, 0, 0), "red", 28)
    n = len(parts); lathe([(0, 0), (.05, .004), (.066, .012), (.052, .024), (0, .03)], (0, 0, 0), "cream", 22)
    parts[n].matrix_world = Matrix.Translation((0, -.103, .150)) @ Matrix.Rotation(math.radians(76), 4, "X") @ Matrix.Diagonal((1.08, .74, .9, 1))
    for s in (-1, 1):
        soft((.034, .012, .030), (s * .030, -.129, .155), "white", cuts=3); soft((.014, .008, .014), (s * .029, -.1355, .155), "black", cuts=2)
        tube([(s * .010, -.132, .176), (s * .030, -.127, .188), (s * .055, -.112, .178)], .0055, "black", 6); tube([(s * .012, -.134, .127), (s * .034, -.128, .118), (s * .050, -.117, .130)], .0035, "black", 6)
    tube([(-.016, -.134, .121), (0, -.136, .124), (.016, -.134, .121)], .0028, "red", 5); soft((.012, .012, .010), (0, -.136, .142), "cream", cuts=2)


def cat():
    lathe([(0, 0), (.080, .004), (.098, .04), (.092, .10), (.066, .155), (.05, .175)], (0, .01, 0), "white", 24)
    lathe([(0, 0), (.045, .008), (.075, .045), (.076, .075), (.055, .115), (.02, .132), (0, .133)], (0, 0, .150), "white", 24)
    lathe([(.052, .158), (.064, .166), (.064, .174), (.052, .182)], (0, .004, 0), "red", 22); lathe([(0, 0), (.012, .004), (.015, .013), (.009, .024), (0, .026)], (0, -.064, .147), "gold", 12)
    for s in (-1, 1):
        plate([(s * .018, 0, .272), (s * .066, 0, .245), (s * .056, .0, .315)], (0, .022, 0), "white"); plate([(s * .030, -.013, .275), (s * .058, -.013, .259), (s * .052, -.013, .301)], (0, .003, 0), "rose")
        tube([(s * .018, -.073, .226), (s * .028, -.0745, .233), (s * .040, -.066, .226)], .0028, "black", 5)
        for k in (-1, 1): rod((s * .034, -.070, .205 + k * .004), (s * .078, -.050, .206 + k * .010), .0012, "black", 4)
        soft((.052, .075, .035), (s * .042, -.075, .018), "white", cuts=4)
        soft((.045, .05, .05), (s * .075, .03, .06), "orange" if s > 0 else "black", cuts=4)
    soft((.013, .010, .010), (0, -.079, .213), "rose", cuts=2); tube([(-.012, -.077, .201), (0, -.079, .206), (.012, -.077, .201)], .002, "black", 5)
    tube([(.070, -.01, .125), (.098, -.018, .18), (.098, -.024, .245)], .021, "white", 10); soft((.05, .045, .055), (.098, -.030, .268), "white", cuts=5)
    n = len(parts); lathe([(0, 0), (.026, 0), (.028, .004), (.026, .008), (0, .008)], (0, 0, 0), "gold", 16)
    parts[n].matrix_world = Matrix.Translation((-.03, -.100, .085)) @ Matrix.Rotation(math.radians(80), 4, "X") @ Matrix.Diagonal((1, 1.5, 1, 1))
    tube([(-.065, -.03, .12), (-.072, -.08, .10), (-.045, -.095, .10)], .018, "white", 9)
    tube([(0, .09, .03), (.03, .13, .05), (.07, .12, .08)], .014, "orange", 8)


def kokeshi():
    for x, h, m, r in ((-.055, .20, "red", .038), (.05, .155, "indigo", .033)):
        lathe([(0, 0), (r, 0), (r * 1.05, .01), (r * .82, h * .55), (r * .9, h * .85), (r * .55, h * .98)], (x, 0, 0), m, 22)
        for z in (.12, .5, .82): k = r * (1.06 - .34 * min(z / .55, 1) * (z < .6)) + .0015 if z < .6 else r * .905; lathe([(k - .004, h * z - .006), (k, h * z), (k - .004, h * z + .006)], (x, 0, 0), "gold", 22)
        c = h + r * .95; R = r * 1.25
        lathe([(R * math.sin(a), -R * math.cos(a) * .95) for a in [i * math.pi / 10 for i in range(11)]], (x, 0, c), "pale", 22)
        lathe([(R * 1.05 * math.sin(a), R * 1.0 * math.cos(a)) for a in [math.pi * .46 - i * math.pi * .46 / 6 for i in range(7)]], (x, .004, c + .004), "black", 22)
        for s in (-1, 1): tube([(x + s * R * .22, -R * .96, c - .002), (x + s * R * .48, -R * .86, c - .001)], .0018, "black", 5)
        soft((.006, .004, .004), (x, -R * .93, c - R * .42), "red", cuts=2)
        for k in range(5): a = k * math.tau / 5; soft((.013, .006, .013), (x + math.cos(a) * .010, -r * .93, h * .34 + math.sin(a) * .010), "petal", cuts=2)


def swords():
    box((.46, .16, .035), (0, 0, .0175), "black", bevel=.010, seg=2)
    for x in (-.15, .15):
        plate([(x, -.05, .03), (x, .055, .03), (x, .045, .36), (x, .012, .38), (x, .008, .31), (x, -.028, .30), (x, -.032, .21), (x, -.055, .20)], (.022, 0, 0), "black")
    box((.32, .02, .05), (0, .035, .11), "black", bevel=.006)
    def sword(y, z, L, m):
        c = lambda t: (-L / 2 + L * t, y, z + .055 * (t - .5) ** 2 * 4 * L)
        P = [c(i / 14) for i in range(15)]
        tube(P[:11], .0145, m, 9); tube(P[10:], .0135, "cream", 9)
        for i in range(5): t = .75 + i * .05; q = c(t); box((.014, .031, .031), q, "indigo", rot=(0, 0, 45), bevel=.004)
        q = c(.715); n = len(parts); lathe([(0, 0), (.036, 0), (.036, .007), (0, .007)], (0, 0, 0), "gold", 18)
        parts[n].matrix_world = Matrix.Translation(q) @ Matrix.Rotation(math.radians(84), 4, "Y")
        soft((.018, .032, .032), c(1), "gold", cuts=3); soft((.022, .032, .034), c(0), "gold", cuts=3)
        for t in (.60, .63): tube([c(t), (c(t)[0] + .01, y - .02, z - .02)], .006, "rose", 6)
    sword(-.036, .245, .98, "black"); sword(.014, .345, .72, "red")


def fan():
    N, R, r0 = 24, .52, .13; a0 = math.radians(20)
    at = lambda i, r: (lambda a: (math.cos(a) * r, -.010 + (.012 if i % 2 else 0), math.sin(a) * r + .03))(a0 + (math.pi - 2 * a0) * i / N)
    for i in range(N):
        for k, (u, v) in enumerate(((r0 + .06, .30), (.30, .44), (.44, .50), (.50, R))):
            plate([at(i, u), at(i, v), at(i + 1, v), at(i + 1, u)], (0, .003, 0), ("cream", "indigo", "cream", "gold")[k])
        if i % 2 == 0: rod((0, -.004, .03), at(i, .30), .004, "dark", 5)
    for i in (0, N): rod((0, -.008, .03), at(i, R), .008, "dark", 6)
    n = len(parts); lathe([(0, 0), (.018, .002), (.014, .016), (0, .018)], (0, 0, 0), "gold", 12); parts[n].matrix_world = Matrix.Translation((0, -.002, .03)) @ Matrix.Rotation(math.radians(90), 4, "X")
    for cx, cz, r in ((-.17, .345, .052), (.03, .395, .060), (.20, .30, .045)):
        for j in range(5): b = j * math.tau / 5 + .3; soft((r, .008, r), (cx + math.cos(b) * r * .62, -.020, cz + math.sin(b) * r * .62), "petal", cuts=3)
        soft((r * .4, .010, r * .4), (cx, -.024, cz), "gold", cuts=2)
    for s in (-1, 1): tube([(0, -.008, .03), (s * .02, -.012, -.05), (s * .012, -.012, -.17)], .005, "red", 6)


def mirror():
    box((.62, .32, .035), (0, 0, .24), "dark", bevel=.008); box((.58, .28, .21), (0, 0, .12), "mid", grain=0)
    for x in (-.145, .145):
        for z in (.07, .17): box((.275, .02, .09), (x, -.142, z), "mid", grain=0); lathe([(0, 0), (.011, .003), (.009, .012), (0, .015)], (x, -.152, z), "iron", 10, rot=(90, 0, 0))
    for s in (-1, 1): box((.03, .035, .62), (s * .235, .08, .56), "dark", grain=2); lathe([(0, 0), (.017, .004), (.012, .028), (0, .034)], (s * .235, .08, .87), "dark", 10)
    n = len(parts)
    plate([(math.copysign(abs(math.cos(a)) ** .5, math.cos(a)) * .205, 0, math.copysign(abs(math.sin(a)) ** .5, math.sin(a)) * .285) for a in [i * math.tau / 32 for i in range(32)]], (0, .022, 0), "dark")
    mat("glass", (.62, .70, .74), (.86, .91, .92), "clay", .5)
    plate([(math.copysign(abs(math.cos(a)) ** .5, math.cos(a)) * .182, -.013, math.copysign(abs(math.sin(a)) ** .5, math.sin(a)) * .262) for a in [i * math.tau / 32 for i in range(32)]], (0, .004, 0), "glass")
    for p in parts[n:]: p.matrix_world = Matrix.Translation((0, .075, .60)) @ Matrix.Rotation(math.radians(-6), 4, "X") @ p.matrix_world
    sheet(lambda u, v: ((u - .5) * .44, .10 + (-.05 if v < .5 else .02) + .008 * math.sin(u * 19) * abs(v - .5) * 2, .905 - abs(v - .5) * 2 * (.20 if v < .5 else .30) - .01 * (abs(v - .5) < .04)), "rose", 20, 14)
    lathe([(0, 0), (.03, 0), (.034, .025), (.03, .04), (.008, .045), (.008, .055), (0, .057)], (.20, -.06, .257), "red", 16); lathe([(0, 0), (.018, 0), (.024, .035), (.010, .06), (.013, .07), (0, .07)], (-.21, -.07, .257), "glaze", 14)
    box((.10, .028, .008), (-.05, -.10, .262), "pale", rot=(0, 0, 15), bevel=.003)


def kimono():
    for s in (-1, 1): box((.05, .36, .04), (s * .74, 0, .02), "dark", bevel=.008); box((.04, .04, 1.62), (s * .74, 0, .83), "dark", grain=2)
    box((1.72, .032, .04), (0, 0, 1.62), "dark"); box((1.46, .03, .03), (0, 0, .32), "dark")
    for s in (-1, 1): lathe([(0, 0), (.03, .01), (.022, .04), (0, .05)], (s * .86, 0, 1.60), "gold", 10)
    fold = lambda x, z: .012 * math.sin(x * 34) * min(1, (1.6 - z) * 1.3) + .006 * math.sin(x * 71)
    def body(side):
        def f(u, v):
            x = (u - .5) * .74; z = 1.64 - v * 1.42; return (x * (1 + .05 * v), side * (.030 + .006 * v) + fold(x, z), z)
        return f
    sheet(body(-1), "indigo", 40, 30); sheet(body(1), "indigo", 24, 20)
    for s in (-1, 1):
        for side in (-1, 1):
            sheet(lambda u, v: (s * (.365 + u * .33), side * .027 + fold(u * .4 + 2, 1.62 - v * .66) * .7, 1.64 - v * .68), "indigo", 14, 14)
            sheet(lambda u, v: (s * (.365 + u * .331), side * .032 + fold(u * .4 + 2, 1.05) * .7, 1.055 - v * .09), "rose", 14, 2)
        plate([(s * .015, -.045, 1.655), (s * .075, -.045, 1.655), (s * .012, -.052, 1.05), (-s * .035, -.052, 1.05)], (0, .008, 0), "cream")
    sheet(lambda u, v: ((u - .5) * .765, -.043 + fold((u - .5) * .74, .30), .335 - v * .115), "rose", 40, 2)
    sheet(lambda u, v: ((u - .5) * .765, -.042 + fold((u - .5) * .74, .36), .365 - v * .025), "gold", 40, 1)
    for i in range(17):                                                    # blossoms climbing from the hem
        t = random.random(); x = random.uniform(-.32, .32); z = .40 + t * t * .62; r = random.uniform(.024, .042)
        ring = lambda q, n: [(math.cos(b) * q, 0, math.sin(b) * q) for b in [k * math.tau / n for k in range(n)]]
        for j in range(5): b = j * math.tau / 5 + i; plate(ring(r * .5, 7), (0, .006, 0), "petal" if i % 3 else "cream", at=(x + math.cos(b) * r * .62, -.052 + fold(x, z), z + math.sin(b) * r * .62))
        plate(ring(r * .22, 6), (0, .008, 0), "gold", at=(x, -.055 + fold(x, z), z))


BIG.update({"kotatsu": 768, "step_chest": 1024, "kimono": 1024, "mirror": 768, "fan": 768})
if __name__ == "__main__":
    from kit import Matrix
    run(globals(), BIG)
