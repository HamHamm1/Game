"""python3 pieces.py <out dir> <work dir> <piece>...   The furniture, one GLB each."""
import sys, math, random
from kit import *
from kit import _mats
import paintings, patterns
OUT, WORK = sys.argv[1], sys.argv[2]


def woods():
    mat("dark", (.145, .085, .052), (.30, .185, .115)); mat("mid", (.31, .185, .105), (.54, .35, .21)); mat("pale", (.55, .39, .23), (.78, .60, .40))
    mat("iron", (.055, .05, .05), (.155, .14, .135), "iron", metal=.55); mat("brass", (.50, .34, .12), (.82, .62, .28), "clay", 3, rough=.35, metal=.9)
    mat("indigo", (.065, .105, .215), (.13, .20, .35), "cloth")
    for n, pat, a, b, k in (("waves", "waves", (.065, .10, .21), (.62, .66, .68), 5), ("hemp", "hemp", (.07, .11, .23), (.66, .69, .70), 5), ("kasuri", "kasuri", (.06, .09, .19), (.74, .74, .70), 4),
                            ("rings", "rings", (.46, .12, .11), (.84, .68, .52), 6), ("big_waves", "waves", (.065, .10, .21), (.60, .65, .68), 1.5), ("big_hemp", "hemp", (.07, .11, .23), (.60, .64, .67), 1.4), ("check", "check", (.70, .62, .47), (.33, .20, .16), 4), ("leafy", "hemp", (.20, .27, .17), (.62, .64, .44), 6)):
        mat(n, a, b, "print", k, patterns.make(pat, WORK + "/" + pat + ".png"))
    mat("cream", (.76, .69, .55), (.90, .84, .72), "cloth"); mat("rose", (.55, .19, .18), (.72, .33, .29), "cloth")
    mat("paper", (.90, .84, .70), (.96, .91, .79), "cloth"); mat("straw", (.48, .38, .18), (.74, .62, .36), "mat"); mat("basket", (.30, .19, .09), (.72, .54, .30), "weave")
    mat("clay", (.33, .18, .11), (.55, .34, .22), "clay"); mat("glaze", (.34, .21, .14), (.13, .30, .29), "glaze"); mat("white", (.50, .38, .28), (.91, .89, .82), "glaze"); mat("ame", (.24, .15, .10), (.50, .24, .07), "glaze")
    mat("plain", (.80, .76, .68), (.93, .91, .85), "clay", rough=.4); mat("water", (.07, .13, .13), (.13, .21, .20), "clay", .6, rough=.06)
    mat("ash", (.40, .38, .36), (.64, .62, .59), "clay", 5, rough=1.0); mat("ember", (.55, .10, .02), (1, .50, .12), "clay", 8); mat("coal", (.05, .045, .045), (.20, .18, .17), "clay", 7)
    mat("leaf", (.13, .25, .09), (.32, .45, .17), "clay"); mat("petal", (.95, .62, .67), (1, .86, .86), "clay")
    mat("red", (.48, .06, .045), (.70, .14, .09), "clay", rough=.35); mat("gold", (.58, .41, .12), (.86, .68, .28), "clay", rough=.35, metal=.7); mat("black", (.045, .04, .045), (.11, .10, .105), "clay", rough=.3)
    mat("stone", (.33, .34, .32), (.60, .60, .55), "clay", 3); mat("moss", (.20, .28, .11), (.44, .48, .26), "clay", 3); mat("bamboo", (.46, .42, .17), (.70, .64, .33), rough=.45)
    mat("felt", (.56, .06, .06), (.72, .15, .11), "cloth"); mat("orange", (.74, .27, .04), (.93, .46, .09), "clay"); mat("bark", (.16, .11, .075), (.35, .25, .17), "wood", .6)


# --- what stands on shelves everywhere ----------------------------------------------------
def bowl(x, y, z, m, r=.075, h=.075):
    lathe([(0, .006), (r * .40, .004), (r * .42, 0), (r * .50, 0), (r * .48, .013), (r * .70, h * .30), (r * .92, h * .66), (r, h), (r * .975, h + .003), (r * .93, h), (r * .84, h * .66), (r * .60, h * .30), (0, h * .20)], (x, y, z), m, 26)


def pot(x, y, z, r, h, m, lid=None):
    """A storage jar: foot, shoulder, rolled lip; with a cloth tied over, or a wooden lid."""
    lathe([(0, 0), (r * .60, 0), (r * .62, h * .02), (r * .80, h * .18), (r * .97, h * .42), (r, h * .58), (r * .93, h * .73), (r * .72, h * .84), (r * .58, h * .88), (r * .57, h * .93), (r * .66, h * .97), (r * .66, h), (r * .58, h), (r * .50, h * .93), (r * .5, h * .8), (0, h * .78)], (x, y, z), m, 30)
    if lid == "wood":
        lathe([(0, 0), (r * .70, 0), (r * .72, .006), (r * .70, .016), (0, .019)], (x, y, z + h), "pale", 24); box((r * .7, .020, .018), (x, y, z + h + .026), "dark", bevel=.004)
    elif lid:                                             # cloth and cord
        q = random.uniform(0, 6)
        def over(u, v):
            a = u * math.tau; fold = math.sin(a * 11 + q)
            if v < .5: k = v / .5; return (x + math.cos(a) * r * .68 * k, y + math.sin(a) * r * .68 * k, z + h + .010 - .008 * k ** 4 + .004 * (1 - k))
            k = (v - .5) / .5; w = r * (.69 - .06 * math.sin(k * math.pi) + .22 * max(k - .5, 0) * (1 + .5 * fold)) + .004 * fold * k
            return (x + math.cos(a) * w, y + math.sin(a) * w, z + h + .002 - k * h * .17)
        sheet(over, lid, 44, 10, grain=0)
        tube([(x + math.cos(t * math.tau / 16) * r * .68, y + math.sin(t * math.tau / 16) * r * .68, z + h * .945) for t in range(17)], .004, "straw", 5, smooth=1)
        for s in (-1, 1): tube([(x + s * .004, y - r * .68, z + h * .945), (x + s * .03, y - r * .78, z + h * .96), (x + s * .035, y - r * .80, z + h * .88), (x + s * .012, y - r * .74, z + h * .86)], .003, "straw", 5)


def basket(x, y, z, r, h, r0=.78, handle=False):
    """Woven all round, with a bound rim."""
    rows = max(int(h / .018), 4); n = max(int(r * 150) // 2 * 2, 14)
    def side(u, v):
        a = u * math.tau; w = r * (r0 + (1 - r0) * math.sin(min(v * 1.1, 1) * math.pi / 2)); w += .0028 * math.cos(u * n * math.pi + math.floor(v * rows) * math.pi)
        return (x + math.cos(a) * w, y + math.sin(a) * w, z + h * v)
    sheet(side, "basket", n * 2, rows, strands=(n, rows)); lathe([(0, .004), (r * r0, .004)], (x, y, z), "basket", 20)
    lathe([(0, h * .25), (r * .80, h * .25), (r * .95, h)], (x, y, z), "bark", 20)
    tube([(x + math.cos(t * math.tau / 24) * r, y + math.sin(t * math.tau / 24) * r, z + h) for t in range(25)], .0075, "straw", 7, smooth=1)
    if handle: tube([(x - r, y, z + h * .9), (x - r * .95, y, z + h + r * .7), (x, y, z + h + r * 1.15), (x + r * .95, y, z + h + r * .7), (x + r, y, z + h * .9)], .007, "straw", 7, smooth=5)


def tome(x, y, z, w, d, h, m, a=0, bare=False):
    """A book sewn at the back: soft cover, leaves, title slip, thread."""
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); at = lambda u, v, q: (x + u * c - v * s, y + u * s + v * c, z + q)
    box((w - .006, d - .006, h - .004), at(.001, 0, h / 2), "paper", rot=(0, 0, a), bevel=0, grain=1)
    for q in (.0016, h - .0016): box((w, d, .0032), at(0, 0, q), m, rot=(0, 0, a), bevel=0)
    if bare: return
    box((w * .22, d * .58, .001), at(-w * .24, d * .12, h + .0006), "paper", rot=(0, 0, a), bevel=0)
    for i in range(5): v = -d * .42 + d * .21 * i; box((.014, .0016, .0012), at(w / 2 - .008, v, h + .0006), "cream", rot=(0, 0, a), bevel=0)
    box((.0016, d * .9, .0012), at(w / 2 - .015, 0, h + .0006), "cream", rot=(0, 0, a), bevel=0)


def roll(x, y, z, l, r, m="paper"):
    """A rolled scroll lying front to back: paper in turns, wooden ends, a cord."""
    lathe([(0, 0), (r * .30, 0), (r * .32, .004), (r * .6, .002), (r, .003), (r, l)], (x, y + l / 2, z + r), m, 12, (90, 0, 0))
    lathe([(0, 0), (r * .36, 0), (r * .40, .006), (r * .28, .018), (0, .018)], (x, y - l / 2 + .0, z + r), "dark", 8, (90, 0, 0))
    lathe([(r * 1.05, 0), (r * 1.05, .010)], (x, y + .005, z + r), "rose", 12, (90, 0, 0))


def cloth_pile(x, y, z, w, d, ms):
    """Folded cloth: every fold a rounded lip at the front."""
    for i, m in enumerate(ms):
        h = random.uniform(.030, .042); dx = random.uniform(-.008, .008); k = 2
        for q in range(k): soft((w - random.uniform(0, .010), d - random.uniform(0, .014), h / k * 1.25), (x + dx, y, z + h / k * (q + .5)), m, round_=.5, sag=.03, cuts=3, grain=0)
        z += h


def futon():
    def pad(w, d, h, z, y, m, puff, quilt=0, lean=0):
        ph = random.uniform(0, 6)
        for side in (1, -1):
            def f(u, v):
                a, b = (u - .5) * 2, (v - .5) * 2; rim = max(1 - abs(a) ** 9, 0) ** .5 * max(1 - abs(b) ** 11, 0) ** .5
                top = .04 + .96 * rim; crease = .010 * math.sin(a * 9 + b * 4 + ph) * math.sin(b * 7 - a * 3) * rim + .006 * math.sin(a * 23 + ph) * (1 - rim)
                tuft = sum(math.exp(-((a - p) ** 2 * 60 + (b - q) ** 2 * 60)) for p in (-.5, 0, .5) for q in (-.5, 0, .5)) * quilt if side > 0 else 0
                k = 1 - .020 * (1 - abs(b) ** 2) * (abs(a) > .9) + .006 * math.sin(b * 13 + ph) * abs(a)
                return (a * w / 2 * k, y + b * d / 2, z + side * h / 2 * top + (crease - tuft if side > 0 else 0) + lean * max(b, 0))
            sheet(f, m, 26, 30, grain=0) if side > 0 else sheet(lambda u, v: f(1 - u, v), m, 10, 12, grain=0)
    pad(1.12, 2.05, .13, .065, 0, "cream", 1, .016)
    pad(1.20, 1.42, .15, .185, -.34, "big_waves", 1, .022)
    def fold(u, v):                                       # the sheet, turned back over the quilt
        a = (u - .5) * 2; t = v * math.pi; r = .030 + .004 * math.sin(a * 11)
        y = .36 - .26 * (1 - v) if v < .8 else .36 + .055 * math.sin((v - .8) / .2 * math.pi)
        zz = .268 + .004 * math.sin(a * 17 + v * 5) if v < .8 else .268 - .11 * (v - .8) / .2
        return (a * .607, y, zz - .02 * abs(a) ** 8 * 4)
    sheet(fold, "cream", 26, 16, grain=0)
    soft((.50, .27, .15), (0, .80, .20), "white_cloth" if "white_cloth" in _mats else "cream", round_=.55, sag=.02, cuts=12)
    for s in (-1, 1):                                     # buckwheat pillow with printed ends
        lathe([(0, 0), (.055, .002), (.066, .012), (.055, .020), (0, .022)], (s * .235, .80, .20), "rings", 20, (0, 90 * s, 0))


def table():
    """Low table: framed top with breadboard ends, aprons cut to a curve, turned-in feet."""
    n = 4
    for i in range(n): w = .74 / n; box((1.10, w - .0025, .034), (0, -.37 + w * (i + .5), .352), "mid", bevel=.004)
    for s in (-1, 1):
        box((.085, .78, .040), (s * .592, 0, .350), "dark", bevel=.010); box((1.10, .030, .038), (0, s * .385, .350), "dark", bevel=.009)
        for y in (-.24, 0, .24): lathe([(0, 0), (.0075, 0), (.006, .002), (0, .0025)], (s * .592, y, .370), "pale", 8)
    def apron(l, at, turn):
        pts = [(-l / 2, 0, .332), (l / 2, 0, .332), (l / 2, 0, .245)] + [(l / 2 - .04 - (l - .08) * t / 14, 0, .262 + .030 * math.sin(math.pi * t / 14) ** .5 + .010 * math.cos(t / 14 * math.tau * 2)) for t in range(15)] + [(-l / 2, 0, .245)]
        plate(pts, (0, .024, 0), "dark", at, (0, 0, turn))
    for s in (-1, 1): apron(1.0, (0, s * .31, 0), 0); apron(.56, (s * .51, 0, 0), 90)
    for x in (-1, 1):
        for y in (-1, 1):                                 # legs bow out and come back to a small foot
            post([((.51 + .014 * math.sin(z / .332 * math.pi)) * x, (.31 + .014 * math.sin(z / .332 * math.pi)) * y, z, r) for r, z in ((.034, 0), (.039, .012), (.036, .028), (.026, .050), (.025, .10), (.028, .17), (.034, .24), (.041, .30), (.043, .332))], "dark")


def cushion():
    """Zabuton: full in the middle, pulled in by the stitch, pointed corners with tassels."""
    def face(side):
        def f(u, v):
            a, b = (u - .5) * 2, (v - .5) * 2; r = math.hypot(a, b)
            body = max((1 - abs(a) ** 2.6) * (1 - abs(b) ** 2.6), 0) ** .42
            pull = math.exp(-r * r * 26) * .034 + math.exp(-r * r * 300) * .010; t = math.atan2(b, a)
            crease = .0042 * math.cos(t * 8 + .4) * math.exp(-((r - .28) / .22) ** 2) + .0040 * math.sin(t * 20) * math.exp(-((r - 1.15) / .28) ** 2)
            out = .30 * (1 - .055 * (1 - (a * b) ** 2) * max(abs(a), abs(b)) ** 4)
            return (a * out, b * out, .052 + side * (.060 * body - (pull - crease) * (side > 0)))
        return f
    sheet(face(1), "kasuri", 34, 34, grain=0); sheet(lambda u, v: face(-1)(1 - u, v), "indigo", 12, 12, grain=0)
    edge = [(a, b) for k in range(4) for t in np.linspace(-1, 1, 9)[:-1] for a, b in [((t, -1), (1, t), (-t, 1), (-1, -t))[k]]]
    rim = [(a * .30 * (1 - .055 * (1 - (a * b) ** 2)), b * .30 * (1 - .055 * (1 - (a * b) ** 2)), .052) for a, b in edge]
    tube(rim + rim[:1], .0055, "cream", 6, smooth=2)
    for x in (-1, 1):
        for y in (-1, 1):
            soft((.020, .020, .020), (x * .302, y * .302, .050), "cream", cuts=2)
            for i in range(7):
                t = math.atan2(y, x) + (i - 3) * .16; tube([(x * .305, y * .305, .050), (x * .305 + math.cos(t) * .022, y * .305 + math.sin(t) * .022, .040), (x * .305 + math.cos(t) * .042, y * .305 + math.sin(t) * .042, .006 + i % 3 * .004)], .0032, "cream", 5)
    for i in range(4): t = i * math.pi / 2 + .78; tube([(0, 0, .083), (math.cos(t) * .012, math.sin(t) * .012, .088), (math.cos(t) * .026, math.sin(t) * .026, .090)], .0028, "cream", 5)


def handle(x, y, z, w=.07, m="iron"):
    """A drop handle on two roses, in front of y."""
    for s in (-1, 1): lathe([(0, 0), (.011, 0), (.009, .004), (.004, .009), (0, .010)], (x + s * w / 2, y, z), m, 10, (90, 0, 0))
    tube([(x - w / 2, y - .008, z), (x - w * .52, y - .013, z - .018), (x - w * .30, y - .016, z - .032), (x + w * .30, y - .016, z - .032), (x + w * .52, y - .013, z - .018), (x + w / 2, y - .008, z)], .0038, m, 7, smooth=4)


def strap(x, z, y, w, h, m="iron"):
    """Forged corner plate with nail heads."""
    box((w, .004, h), (x, y, z), m, bevel=.0012)
    n = max(int(h / .07), 1)
    for i in range(n + 1):
        q = z - h / 2 + .012 + (h - .024) * i / n
        for s in ((-1, 1) if w > .05 else (0,)): lathe([(0, 0), (.0055, 0), (.004, .003), (0, .004)], (x + s * (w / 2 - .010), y - .002, q), m, 7, (90, 0, 0))


def chest():
    """Tansu: two stacked boxes with iron corners, a lock plate, drawers of four sizes."""
    W, D = 1.05, .45
    def case(z0, H, rows):
        for z in (z0 + .018, z0 + H - .018): box((W, D, .036), (0, 0, z), "dark", bevel=.006)
        for x in (-1, 1): box((.036, D, H - .07), (x * (W / 2 - .018), 0, z0 + H / 2), "dark", grain=2, bevel=.005)
        box((W - .06, .016, H - .06), (0, D / 2 - .010, z0 + H / 2), "mid", grain=0, bevel=.002); box((W - .07, D - .08, H - .07), (0, .02, z0 + H / 2), "dark", bevel=0)
        z = z0 + .038; f = -D / 2
        for h, cols in rows:
            w = (W - .076) / cols
            for i in range(cols):
                x = -(W - .076) / 2 + w * (i + .5)
                box((w - .010, .030, h - .010), (x, f + .022, z + h / 2), "mid", bevel=.004, grain=0)
                box((w - .034, .006, h - .034), (x, f + .005, z + h / 2), "mid", bevel=.003, grain=0)
                if cols == 1:
                    for s in (-1, 1): handle(x + s * w * .27, f + .002, z + h / 2 + .022, .085)
                    lathe([(0, 0), (.058, 0), (.056, .003), (.046, .004), (.044, .007), (.016, .007), (.014, .012), (0, .013)], (x, f + .002, z + h / 2), "iron", 24, (90, 0, 0)); box((.005, .003, .020), (x, f - .011, z + h / 2), "black", bevel=0)
                else: handle(x, f + .002, z + h / 2 + .016, .06); lathe([(0, 0), (.030, 0), (.027, .003), (0, .003)], (x, f + .002, z + h / 2 + .012), "iron", 18, (90, 0, 0))
            z += h
            if z < z0 + H - .05: box((W - .07, .020, .008), (0, f + .012, z), "dark", bevel=.002)
        for x in (-1, 1):
            for z, h in ((z0 + .055, .11), (z0 + H - .055, .11)): strap(x * (W / 2 - .034), z, f - .001, .062, h)
            box((.004, .10, .05), (x * (W / 2 + .001), -D / 2 + .06, z0 + H - .03), "iron", bevel=.001); strap_ = tube([(x * (W / 2 + .004), -.07, z0 + H * .62), (x * (W / 2 + .020), -.06, z0 + H * .62 - .03), (x * (W / 2 + .020), .06, z0 + H * .62 - .03), (x * (W / 2 + .004), .07, z0 + H * .62)], .006, "iron", 7, smooth=4)
    box((W - .04, D - .04, .030), (0, 0, .015), "dark", bevel=.004)
    case(.030, .47, ((.20, 1), (.195, 1))); case(.505, .475, ((.19, 1), (.125, 2), (.085, 3)))


def kettle(x, y, z, k=1.0, hang=False):
    """Tetsubin: cast iron with a ring of shoulders, lid with a knob, arched handle."""
    P = [(0, 0), (.070, 0), (.088, .012), (.118, .046), (.126, .060), (.131, .062), (.131, .070), (.126, .074), (.122, .102), (.104, .134), (.078, .150), (.066, .154), (.066, .162), (.060, .162), (.058, .156), (0, .156)]
    lathe([(r * k, h * k) for r, h in P], (x, y, z), "iron", 36)
    lathe([(r * k, h * k) for r, h in [(0, 0), (.064, 0), (.066, .004), (.050, .013), (.020, .018), (.010, .020), (.009, .027), (.017, .034), (.015, .043), (0, .047)]], (x, y, z + .160 * k), "iron", 26)
    p = lambda *v: [(x + a * k, y + b * k, z + c * k) for a, b, c in v]
    tube(p((.105, 0, .085), (.140, 0, .098), (.158, 0, .125), (.168, 0, .150)), .021 * k, "iron", 10, .012 * k)
    for s in (-1, 1): soft((.018 * k, .030 * k, .034 * k), p((0, s * .088, .148))[0], "iron", cuts=3)
    tube(p((0, -.088, .150), (0, -.100, .205), (0, -.078, .262), (0, 0, .288), (0, .078, .262), (0, .100, .205), (0, .088, .150)), .0062 * k, "iron", 8, smooth=5)


def irori():
    """Sunken hearth: mitred frame, ash raked in rings round the fire, charcoal, trivet, kettle."""
    R, h, w = .62, .11, .125
    for i in range(4):
        a = i * math.pi / 2; M_ = lambda x, y: (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a))
        P = [(*M_(x, y), z) for z in (0, h) for x, y in ((-R, -R), (R, -R), (R - w, -R + w), (-R + w, -R + w))]
        hull(P, "dark", i % 2, .008)
        c = M_(0, -R + w * .5); box((.11, .05, .003), (*c, h + .0005), "mid", rot=(0, 0, math.degrees(a)), bevel=.001, grain=0)      # a butterfly key
        c = M_(R - .0, -R + .0)
    q = R - w + .004
    def ash(u, v):
        x, y = (u - .5) * 2 * q, (v - .5) * 2 * q; r = math.hypot(x, y)
        rake = .0042 * math.sin(r * 150) * min(max((r - .19) / .05, 0), 1); heap = .040 * math.exp(-(r / .17) ** 2)
        return (x, y, .060 + rake + heap + .007 * math.sin(x * 9 + 1) * math.sin(y * 8))
    sheet(ash, "ash", 56, 56, grain=0)
    for i in range(6):                                    # charcoal leaning together, lit at the inner ends
        a = i * math.tau / 6 + .3; c, s = math.cos(a), math.sin(a); rod((c * .200, s * .200, .090), (c * .060, s * .060, .128), .021, "coal", 9, .018); rod((c * .062, s * .062, .1275), (c * .022, s * .022, .138), .018, "ember", 8, .010)
    for i in range(9): a = random.uniform(0, 6.28); r = random.uniform(0, .08); soft((.040, .034, .028), (math.cos(a) * r, math.sin(a) * r, .112), "ember" if i % 3 else "coal", rot=(0, 0, random.uniform(0, 90)), cuts=2)
    for i in range(3):
        a = i * math.tau / 3 + .9; c, s = math.cos(a), math.sin(a); tube([(c * .215, s * .215, .058), (c * .190, s * .190, .10), (c * .150, s * .150, .19), (c * .150, s * .150, .238), (c * .115, s * .115, .246)], .0075, "iron", 7)
    lathe([(.140, .238), (.158, .238), (.160, .246), (.158, .254), (.140, .254), (.140, .238)], (0, 0, 0), "iron", 28)
    kettle(0, 0, .252, 1.18)
    for s in (0, 1): tube([(.40 + s * .012, -.30, .075), (.41 + s * .010, -.20, .155), (.43, -.02, .26 + s * .004)], .0035, "iron", 6)      # fire sticks standing in the ash


def andon():
    """Floor lantern: splayed frame, thin lattice, paper, a little drawer for the oil."""
    w, h = .27, .72
    box((w + .10, w + .10, .030), (0, 0, .027), "dark", bevel=.007)
    for x in (-1, 1):
        for y in (-1, 1): box((.040, .040, .014), (x * (w / 2 + .025), y * (w / 2 + .025), .007), "dark", bevel=.004)
    for x in (-1, 1):
        for y in (-1, 1): rod((x * (w / 2 + .012), y * (w / 2 + .012), .040), (x * w / 2, y * w / 2, .775), .0125, "dark", 4, .0115); lathe([(0, 0), (.014, 0), (.016, .008), (.010, .016), (0, .019)], (x * w / 2, y * w / 2, .772), "dark", 10)
    box((w + .01, w + .01, .016), (0, 0, .165), "dark", bevel=.003); box((.17, .15, .075), (0, -.03, .080), "mid", bevel=.004); lathe([(0, 0), (.007, 0), (.006, .010), (0, .012)], (0, -.105, .082), "brass", 8, (90, 0, 0))
    for z, t in ((.19, .020), (.755, .020)):
        for s in (-1, 1): box((w, .018, t), (0, s * w / 2, z), "dark", bevel=.003); box((.018, w, t), (s * w / 2, 0, z), "dark", bevel=.003)
    for s in (-1, 1):
        for z in (.33, .47, .61): box((w - .01, .007, .007), (0, s * (w / 2 - .003), z), "dark", bevel=0, hewn=0); box((.007, w - .01, .007), (s * (w / 2 - .003), 0, z), "dark", bevel=0, hewn=0)
        for q in (-.045, .045): box((.007, .007, .55), (q, s * (w / 2 - .003), .47), "dark", bevel=0, hewn=0); box((.007, .007, .55), (s * (w / 2 - .003), q, .47), "dark", bevel=0, hewn=0)
    tube([(0, -w / 2, .765), (0, -w / 2 * .98, .83), (0, -w * .30, .872), (0, w * .30, .872), (0, w / 2 * .98, .83), (0, w / 2, .765)], .0075, "dark", 8, smooth=4)
    n = len(parts); box((w - .016, w - .016, .56), (0, 0, .47), "paper", bevel=0, grain=2, hewn=0)
    return {"glow": parts[n:]}


def shelf():
    """Kitchen shelf: boards let into the posts, a back of thin slats, a low cupboard below."""
    W, D, H = 1.15, .34, 1.45; detail[0] = .72
    for x in (-1, 1):
        for y in (-1, 1): box((.046, .046, H), (x * (W / 2 - .023), y * (D / 2 - .023), H / 2), "dark", bevel=.006); lathe([(0, 0), (.020, 0), (.022, .006), (0, .014)], (x * (W / 2 - .023), y * (D / 2 - .023), H), "dark", 4)
        for z in (.05, .52, .92, 1.33): box((.030, D - .08, .040), (x * (W / 2 - .023), 0, z - .030), "dark", bevel=.004)
    for z in (.10, .50, .92, 1.34):
        for s in (-1, 1): box((W - .03, D / 2 - .012, .024), (0, s * (D / 4 - .004), z), "mid", bevel=.004)
        box((W - .09, .018, .036), (0, -D / 2 + .012, z - .006), "dark", bevel=.004)
        for x in (-1, 1): box((.014, .006, .022), (x * (W / 2 - .023), -D / 2 - .002, z), "pale", bevel=.002)      # the tenon ends
    for i in range(6): box((W - .08, .010, .030), (0, D / 2 - .012, .62 + i * .135 - (i > 1) * .0), "mid", bevel=.002)
    box((W - .08, .010, .39), (0, D / 2 - .012, .30), "mid", bevel=.002, grain=0)
    for i, y in ((0, -D / 2 + .030), (1, -D / 2 + .046)):  # sliding lattice doors, one pushed half open
        cx = -.27 if i == 0 else -.05; w = .50
        for s in (-1, 1): box((.026, .012, .36), (cx + s * (w / 2 - .013), y, .295), "dark", bevel=.003); box((w, .012, .028), (cx, y, .295 + s * .170), "dark", bevel=.003)
        for k in range(1, 9): box((.008, .008, .32), (cx - w / 2 + w * k / 9, y, .295), "mid", bevel=0, hewn=0)
        box((w - .04, .003, .32), (cx, y + .006, .295), "paper", bevel=0, hewn=0)
    for i in range(4): bowl(-.43, 0, .932 + i * .024, ("white", "glaze")[i % 2], .078)
    for i in range(3): bowl(-.26, -.01, .932 + i * .020, "ame", .066, .060)
    for i in range(5): lathe([(0, .004), (.045, 0), (.050, 0), (.085, .010), (.098, .018), (.095, .020), (.05, .008), (0, .008)], (-.08, .02, .932 + i * .008), "white" if i % 2 else "glaze", 26)
    pot(.15, .02, .932, .080, .20, "glaze", "check"); pot(.33, .0, .932, .062, .17, "ame", "wood"); pot(.465, .02, .932, .05, .125, "white", "indigo")
    basket(-.33, 0, .512, .135, .15, handle=True); basket(-.03, .0, .512, .125, .115)
    for i in range(7): a = i * 2.4; soft((.062, .062, .055), (-.03 + math.cos(a) * .065 * (i > 0), math.sin(a) * .065 * (i > 0), .585 + (i == 0) * .02), "orange", round_=.7, cuts=2); rod((-.03 + math.cos(a) * .065 * (i > 0), math.sin(a) * .065 * (i > 0), .61 + (i == 0) * .02), (-.03 + math.cos(a) * .065 * (i > 0) + .003, math.sin(a) * .065 * (i > 0), .618 + (i == 0) * .02), .004, "leaf", 5)
    cloth_pile(.35, 0, .512, .25, .22, ("waves", "cream", "rings", "leafy", "check", "indigo"))
    pot(.33, .02, .112, .125, .285, "ame", "wood"); pot(.12, .04, .112, .09, .22, "clay", "indigo")
    for s, l in ((-.16, .30), (-.08, .26), (.0, .22)): tube([(s + .40, -D / 2 - .020, 1.30), (s + .40, -D / 2 - .024, 1.30 - l)], .006, "pale", 7, smooth=1); soft((.050, .018, .060), (s + .40, -D / 2 - .024, 1.30 - l), "pale", cuts=4)
    box((.28, .012, .014), (.32, -D / 2 - .012, 1.305), "dark", bevel=.003)
    basket(-.28, 0, 1.354, .16, .13); box((.34, .22, .10), (.25, 0, 1.404), "pale", bevel=.006); box((.355, .235, .022), (.25, 0, 1.458), "pale", bevel=.005); tube([(.25, -.120, 1.358), (.25, -.121, 1.47), (.25, 0, 1.473), (.25, .121, 1.47)], .004, "rose", 5, smooth=1)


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
    """Woven rush with cloth borders and a fringe."""
    def weave(u, v): x, y = (u - .5) * 2.06, (v - .5) * 1.36; return (x, y, .011 + .0016 * math.sin(x * 5 + y * 3))
    sheet(weave, "straw", 20, 14, grain=0); box((2.06, 1.36, .006), (0, 0, .004), "straw", bevel=0)
    for s in (-1, 1):
        box((2.1, .085, .016), (0, s * .695, .009), "waves", bevel=.005, grain=0, hewn=0); box((2.1, .012, .0175), (0, s * .640, .009), "rose", bevel=.003, hewn=0)
        for i in range(44): y = -.72 + 1.44 * i / 43; tube([(s * 1.045, y, .010), (s * 1.075, y + random.uniform(-.008, .008), .008), (s * 1.10, y + random.uniform(-.014, .014), .004)], .0045, "cream", 4, smooth=1)


def jar():
    """Big water jar: ame glaze running over clay, tied rope, wooden lid, bamboo ladle."""
    lathe([(0, 0), (.145, 0), (.15, .012), (.185, .07), (.245, .19), (.268, .31), (.262, .41), (.228, .495), (.19, .535), (.178, .548), (.180, .562), (.198, .572), (.198, .584), (.176, .586), (.16, .565), (.16, .50), (0, .50)], (0, 0, 0), "ame", 44)
    for z, r in ((.452, .250), (.462, .246)): tube([(math.cos(t * math.tau / 28) * r, math.sin(t * math.tau / 28) * r, z) for t in range(29)], .0085, "straw", 7, smooth=1)
    for s in (-1, 1): tube([(s * .01, -.250, .456), (s * .045, -.268, .470), (s * .055, -.275, .440), (s * .022, -.270, .400), (s * .03, -.272, .36)], .007, "straw", 6, .004)
    n = 5
    for i in range(n):                                    # planks cut round
        a, b = -1 + 2 * i / n, -1 + 2 * (i + 1) / n; f = lambda t: .2 * math.sqrt(max(1 - t * t, 0)); P = [(f(t) * s, t * .2, z) for z in (.588, .608) for t in (a + .008, (a + b) / 2, b - .008) for s in (-1, 1)]; hull(P, "pale", 0, .002)
    box((.045, .34, .024), (0, 0, .619), "dark", bevel=.006)
    rod((.02, -.03, .638), (.33, -.22, .665), .0085, "bamboo", 9); lathe([(0, 0), (.042, 0), (.044, .004), (.044, .066), (.038, .066), (.038, .010), (0, .010)], (-.015, -.01, .630), "bamboo", 18)


def vase():
    """A flask with one branch of blossom that leans the way it grew."""
    lathe([(0, 0), (.046, 0), (.050, .004), (.083, .045), (.092, .085), (.078, .128), (.046, .170), (.027, .202), (.025, .225), (.034, .243), (.031, .245), (.022, .228), (.02, .20), (0, .19)], (0, 0, 0), "glaze", 32)
    def flower(c, n_, r=.015):
        n_ = Vector(n_).normalized(); s = n_.orthogonal().normalized(); t = n_.cross(s); c = Vector(c); w = random.uniform(0, 6)
        for j in range(5):
            a = w + j * math.tau / 5; d = s * math.cos(a) + t * math.sin(a); e = n_.cross(d)
            sheet(lambda u, v: c + d * (r * v) + e * (r * .62 * (u - .5) * 2 * math.sin(math.pi * min(v * .80 + .08, 1))) + n_ * (r * (.55 * v * v + .10 * abs(u - .5))), "petal", 2, 3)
        soft((r * .4,) * 3, c + n_ * r * .12, "gold", cuts=2)
    def twig(p, d, l, r, deep):
        P = [Vector(p)]; d = Vector(d).normalized()
        for k in range(5): d = (d + Vector((random.uniform(-.25, .25), random.uniform(-.25, .25), random.uniform(-.05, .22)))).normalized(); P.append(P[-1] + d * l / 5)
        tube(P, r, "bark", 6, r * .45, smooth=2)
        for k in range(1, 6):
            if deep and k in (2, 3, 4): twig(P[k], d + Vector((random.uniform(-1, 1), random.uniform(-.8, .8), .5)), l * .45, r * .55, deep - 1)
            if deep < 2 and random.random() < .85: q = Vector((random.uniform(-1, 1), random.uniform(-1, .4), random.uniform(.1, 1))); flower(P[k] + q.normalized() * .006, q)
    twig((0, 0, .18), (.28, -.06, 1), .36, .0052, 2)


def cup(x, y, z, m="white"):
    lathe([(0, .004), (.016, .004), (.017, 0), (.021, 0), (.021, .006), (.030, .018), (.0335, .040), (.0335, .056), (.0315, .058), (.0300, .054), (.029, .040), (.022, .018), (0, .014)], (x, y, z), m, 24); lathe([(0, 0), (.0285, 0)], (x, y, z + .041), "leafy_tea" if "leafy_tea" in _mats else "leaf", 18)


def tea():
    """Lacquer tray with a raised lip, side-handled pot, three cups, a dish of sweets."""
    w, d = .46, .32; box((w - .02, d - .02, .010), (0, 0, .009), "dark", bevel=.003)
    for s in (-1, 1): box((w, .012, .032), (0, s * (d / 2 - .006), .018), "dark", bevel=.005); box((.012, d - .02, .032), (s * (w / 2 - .006), 0, .018), "dark", bevel=.005)
    z = .0145
    lathe([(0, .003), (.036, .003), (.038, 0), (.044, 0), (.046, .006), (.068, .026), (.077, .046), (.070, .068), (.048, .082), (.040, .084), (.040, .088), (.034, .088), (.034, .084), (0, .084)], (-.10, .03, z), "glaze", 34)
    lathe([(0, 0), (.037, 0), (.039, .003), (.028, .009), (.010, .012), (.007, .017), (.013, .024), (.010, .031), (0, .033)], (-.10, .03, z + .087), "glaze", 24)
    tube([(-.045, .03, z + .045), (-.018, .03, z + .058), (-.002, .03, z + .080), (.006, .03, z + .094)], .0125, "glaze", 10, .007); tube([(-.10, -.035, z + .052), (-.10, -.075, z + .062), (-.10, -.112, z + .070)], .0115, "ame", 10, .0135)
    cup(.09, -.085, z); cup(.155, -.035, z, "glaze"); cup(.085, -.005, z)
    lathe([(0, .004), (.022, 0), (.028, 0), (.050, .012), (.058, .018), (.055, .020), (.03, .008), (0, .008)], (.135, .085, z), "ame", 26)
    for i, m in enumerate(("petal", "cream", "leafy")): a = i * 2.1; soft((.030, .030, .024), (.135 + math.cos(a) * .019, .085 + math.sin(a) * .019, z + .022), m, round_=.7, cuts=4)


def books():
    z = 0
    for m in ("indigo", "leafy", "check", "rose", "waves"): h = random.uniform(.020, .032); tome(random.uniform(-.01, .01), random.uniform(-.01, .01), z, random.uniform(.175, .20), random.uniform(.25, .275), h, m, random.uniform(-13, 13)); z += h
    tube([(-.10, -.09, z + .007), (.07, .10, z + .007)], .0052, "bamboo", 8, smooth=1); rod((.07, .10, z + .007), (.096, .129, z + .004), .0055, "black", 8, .0008)


BIG = {"futon": 1024, "chest": 1024, "shelf": 1024, "cushion": 768, "jar": 768, "screen": 1024, "irori": 768, "rug": 768, "scroll": 768, "table": 768}


def run(ns, big):
    for name in sys.argv[3:]:
        reset(sum(map(ord, name))); woods()
        k = ns[name]() or {}
        held = [p for v in k.values() for p in v]
        bake(f"{OUT}/{name}.glb", groups={"main": ([p for p in parts if p not in held], big.get(name, 512))}, keep=k, ao=.35 if name == "kimono" else .75,
             samples=20)


if __name__ == "__main__":
    run(globals(), BIG)
