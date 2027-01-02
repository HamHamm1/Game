"""python3 work.py <out dir> <work dir> <piece>...   What people work and cook with."""
from pieces import *


def kamado():
    """Two fires in one clay stove, a rice pot and a stew pot on top."""
    W, D, H = 1.50, .72, .62
    box((W + .10, D + .10, .07), (0, 0, .035), "stone", bevel=.02)
    soft((W, D, H * 2), (0, 0, .07), "clay", round_=.05, cuts=12)
    for o in parts[-1:]:                                  # only the upper half of the lump
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -1), clear_outer=True); bm.to_mesh(o.data); bm.free()
    for x in (-.37, .37):
        arch = [(x + .145 * math.cos(a), -D / 2 - .004, .22 + .15 * math.sin(a)) for a in np.linspace(0, math.pi, 11)]
        plate([(x + .145, -D / 2 - .004, .085)] + arch + [(x - .145, -D / 2 - .004, .085)], (0, .022, 0), "black")
        ring = [(x + .165, -D / 2, .08)] + [(x + .165 * math.cos(a), -D / 2, .22 + .17 * math.sin(a)) for a in np.linspace(0, math.pi, 11)] + [(x - .165, -D / 2, .08)]
        tube(ring, .022, "clay", 8)
        for i in range(3): rod((x - .05 + i * .05, -D / 2 - .17, .10 + i % 2 * .03), (x - .03 + i * .03, -D / 2 + .01, .13), .022, "bark", 8)
        for i in range(5): soft((.05, .03, .04), (x + random.uniform(-.09, .09), -D / 2 - .020, .11 + random.uniform(0, .06)), "ember", cuts=2)
        lathe([(.21, .0), (.235, .0), (.235, .03), (.21, .03), (.21, 0)], (x, 0, .07 + H - .02), "iron", 28)
    z = .07 + H
    lathe([(.0, -.05), (.17, -.03), (.215, .03), (.26, .035), (.26, .05), (.215, .055), (.205, .14), (.20, .145), (0, .145)], (-.37, 0, z), "iron", 28)
    lathe([(0, 0), (.215, 0), (.215, .035), (0, .035)], (-.37, 0, z + .145), "pale", 26)
    for y in (-.07, .07): box((.36, .035, .045), (-.37, y, z + .20), "mid")
    lathe([(0, -.05), (.16, -.03), (.215, .04), (.225, .12), (.235, .125), (.215, .13), (.205, .05), (0, .04)], (.37, 0, z), "iron", 28)
    lathe([(0, .095), (.208, .095)], (.37, 0, z), "orange", 26)
    for i in range(9): a = i * 2.4; soft((.05, .04, .025), (.37 + math.cos(a) * .018 * i, math.sin(a) * .018 * i, z + .098), ("leaf", "cream", "pale")[i % 3], rot=(0, 0, i * 50), cuts=2)
    rod((.33, .02, z + .09), (.60, .10, z + .30), .010, "pale", 7)


def water_tub():
    for i in range(22):
        a = i * math.tau / 22; n = len(parts); box((.095, .024, .62), (0, 0, 0), "pale", grain=2, bevel=.003)
        parts[n].matrix_world = Matrix.Translation((math.cos(a) * .32, math.sin(a) * .32, .31)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z")
    for z in (.10, .48): lathe([(.33, z), (.342, z), (.342, z + .03), (.33, z + .03)], (0, 0, 0), "bamboo", 30)
    lathe([(0, .54), (.31, .54)], (0, 0, 0), "water", 28)
    box((.74, .09, .02), (0, .08, .635), "mid"); lathe([(0, 0), (.055, .0), (.06, .075), (.052, .075), (.048, .012), (0, .012)], (-.08, .08, .645), "bamboo", 16); rod((-.03, .08, .70), (.34, .04, .73), .008, "bamboo", 7)


def bales():
    def bale(x, z, y=0):
        lathe([(0, 0), (.14, .0), (.20, .03), (.215, .12), (.215, .58), (.20, .67), (.14, .70), (0, .70)], (x, y + .35, z), "straw", 22, (90, 0, 0))
        for t in (.10, .25, .45, .60): lathe([(.212, t - .012), (.225, t), (.212, t + .012)], (x, y + .35, z), "pale", 22, (90, 0, 0))
        for s in (0, .70): lathe([(0, 0), (.16, 0), (.16, .006), (0, .006)], (x, y + .35 - s + (.006 if s else 0), z), "pale", 18, (90, 0, 0))
    for x in (-.44, 0, .44): bale(x, .215, random.uniform(-.03, .03))
    for x in (-.22, .22): bale(x, .59, random.uniform(-.03, .03))
    bale(0, .965)


def pickle_tubs():
    for x, y, r, h in ((-.42, .03, .25, .52), (.14, .05, .27, .46), (.60, -.02, .18, .34)):
        n_ = round(r * 70)
        for i in range(n_):
            a = i * math.tau / n_; n = len(parts); box((math.tau * r / n_ * 1.04, .022, h), (0, 0, 0), "mid", grain=2, bevel=.003)
            parts[n].matrix_world = Matrix.Translation((x + math.cos(a) * r, y + math.sin(a) * r, h / 2)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z")
        for z in (.08, h - .10): lathe([(r + .008, z), (r + .020, z), (r + .020, z + .025), (r + .008, z + .025)], (x, y, 0), "bamboo", 28)
        lathe([(0, 0), (r - .02, 0), (r - .02, .03), (0, .03)], (x, y, h - .06), "pale", 24)
        for i in range(2 if r > .2 else 1): soft((r * .9, r * .75, .13), (x + (i - .5) * r * .5 * (r > .2), y + (i - .5) * .1, h + .03 + i * .04), "stone", cuts=5, rot=(0, 0, i * 70))


def bookcase():
    """Books laid flat in piles, scrolls with their ends out, jars and baskets between."""
    W, D, H = 1.20, .34, 1.86; detail[0] = .55
    for x in (-1, 0, 1): box((.036, D, H - .03), (x * (W / 2 - .018), 0, H / 2), "dark", grain=2, bevel=.005)
    for i in range(7): box((W / 7 - .004, .012, H - .08), (-W / 2 + W / 7 * (i + .5), D / 2 - .008, H / 2), "mid", grain=2, bevel=.002)
    box((W + .06, D + .05, .040), (0, -.01, H - .01), "dark", bevel=.010); box((W + .02, D + .02, .07), (0, 0, .035), "dark", bevel=.006)
    levels = [.06, .42, .78, 1.14, 1.50]; plan = ["books", "scrolls", "jars", "books", "books", "basket", "scrolls", "books", "jars", "books"]
    for z in levels:
        box((W - .04, D - .02, .024), (0, .004, z), "dark", grain=0, bevel=.004); box((W - .04, .016, .036), (0, -D / 2 + .010, z - .004), "mid", bevel=.004)
    for n, kind in enumerate(plan):
        z = levels[n // 2] + .012; x = (-1 if n % 2 == 0 else 1) * W / 4; w = W / 2 - .07
        if kind == "books":
            for q in (x - .172, x, x + .172):        # three piles, clear of the sides
                zz = z
                n_ = random.randint(3, 7)
                for i in range(n_):
                    t = random.uniform(.022, .036); tome(q + random.uniform(-.006, .006), -.02 + random.uniform(-.012, .012), zz, .156, .235, t, random.choice(("indigo", "indigo", "rose", "leafy", "cream", "check", "waves")), random.uniform(-3, 3), i < n_ - 1); zz += t
                if random.random() < .5: box((.030, .004, .09), (q - .03, -.145, max(zz - .045, z + .045)), "paper", bevel=0)      # a slip that says which
        elif kind == "scrolls":
            for row, c in ((0, 7), (1, 6), (2, 5)):
                for i in range(c): roll(x + (i - (c - 1) / 2) * .066, -.01 + random.uniform(-.012, .012), z + row * .055, .25, .030, random.choice(("paper", "cream", "paper", "straw")))
        elif kind == "jars":
            pot(x - .15, .01, z, .085, .21, "ame", "check"); pot(x + .03, -.02, z, .068, .16, "glaze", "wood"); pot(x + .18, .01, z, .060, .19, "white", "indigo")
        else:
            basket(x - .10, -.01, z, .125, .13); roll(x - .12, -.02, z + .05, .24, .026); roll(x - .07, -.02, z + .05, .22, .024)
            box((.17, .22, .13), (x + .14, 0, z + .065), "pale", bevel=.004); box((.18, .23, .02), (x + .14, 0, z + .138), "pale", bevel=.004)


def desk():
    box((1.10, .46, .035), (0, 0, .30), "mid", bevel=.008, seg=2)
    for x in (-.50, .50): box((.035, .40, .28), (x, 0, .14), "dark", grain=1); box((.05, .46, .03), (x, 0, .335), "dark", bevel=.008)
    box((.34, .38, .13), (.28, 0, .215), "dark"); box((.31, .01, .10), (.28, -.195, .215), "mid"); soft((.03, .02, .02), (.28, -.205, .215), "iron", cuts=2)
    z = .3185
    box((.46, .32, .004), (-.10, -.01, z), "indigo", bevel=0); box((.28, .24, .004), (-.10, -.01, z + .004), "paper", bevel=0, rot=(0, 0, 3))
    for i in range(4): tube([(-.02 - i * .05, .07, z + .0075), (-.021 - i * .05, .02, z + .0075), (-.018 - i * .05, -.06 + .02 * (i % 2), z + .0075)], .0028, "black", 4)
    box((.09, .14, .022), (.25, .02, z + .011), "black", bevel=.004); box((.07, .07, .003), (.25, -.01, z + .022), "iron", bevel=0)
    for i in range(2): rod((.34 + i * .03, -.10, z + .008), (.35 + i * .03, .10, z + .008), .006, "bamboo", 7); rod((.35 + i * .03, .10, z + .008), (.352 + i * .03, .135, z + .004), .006, "black", 7, .001)
    box((.16, .22, .05), (.42, .05, z + .025), "indigo", bevel=.003); box((.155, .005, .04), (.42, -.06, z + .025), "paper", bevel=0)


def workbench():
    for x in (-.62, .62):
        for s in (-1, 1): box((.08, .08, .58), (x, s * .17, .28), "dark", rot=(s * 9, 0, 0), grain=2)
        box((.09, .46, .07), (x, 0, .40), "dark")
    box((1.90, .36, .11), (0, 0, .61), "pale", bevel=.008, grain=0)
    box((1.30, .13, .05), (-.12, -.05, .69), "pale", grain=0)                            # the plank being planed
    box((.26, .075, .045), (.18, -.05, .737), "mid", bevel=.006); box((.05, .065, .07), (.20, -.05, .775), "iron", rot=(0, 28, 0), bevel=.003)
    for i in range(16):                                    # shavings, on the bench and under it
        on = i < 6; x, y = (random.uniform(.4, .85), random.uniform(-.12, .12)) if on else (random.uniform(-.5, .9), random.uniform(-.32, .32)); z = .68 if on else .02; r = random.uniform(.016, .03); a = random.uniform(0, 6)
        sheet(lambda u, v, x=x, y=y, z=z, r=r, a=a: (x + math.cos(a) * (r * math.cos(u * 9) * (1 - u * .4) + u * .05) - math.sin(a) * (v - .5) * .04, y + math.sin(a) * (r * math.cos(u * 9) * (1 - u * .4) + u * .05) + math.cos(a) * (v - .5) * .04, z + r + r * math.sin(u * 9) * (1 - u * .4)), "cream", 14, 1)
    plate([(-.86, .09, .672), (-.50, .05, .672), (-.50, .14, .672)], (0, 0, .004), "iron"); rod((-.50, .095, .677), (-.25, .10, .677), .014, "pale", 8)
    for i in range(3): rod((.66 + i * .05, .06, .675), (.66 + i * .05, .16, .675), .010, "mid", 7); box((.018, .09, .005), (.66 + i * .05, .02, .672), "iron", bevel=.001)


def tool_wall():
    """Hung on a wall: saws, chisels, a mallet, a square."""
    box((1.30, .025, .70), (0, .0125, .35), "mid", grain=0)
    for z in (.10, .60): box((1.30, .045, .05), (0, -.005, z), "dark")
    for x, l in ((-.52, .34), (-.36, .28)):
        plate([(x - .05, -.025, .40), (x + .05, -.025, .40), (x + .035, -.025, .40 - l), (x - .035, -.025, .40 - l)], (0, .004, 0), "iron"); rod((x, -.025, .40), (x, -.025, .62), .014, "pale", 8)
        for i in range(9): box((.004, .005, .012), (x + .05 - i * .0017, -.025, .39 - i * l / 9), "black", bevel=0)
    for i in range(6): x = -.18 + i * .075; rod((x, -.03, .44), (x, -.03, .62), .013, ("pale", "mid")[i % 2], 8); box((.012 + i * .004, .006, .17), (x, -.03, .36), "iron", bevel=.001)
    rod((.38, -.035, .20), (.38, -.035, .58), .013, "pale", 8); box((.15, .07, .08), (.38, -.04, .22), "dark", bevel=.01)
    box((.03, .006, .40), (.52, -.028, .40), "iron", bevel=.001); box((.15, .006, .03), (.585, -.028, .585), "iron", bevel=.001)


def loom():
    W, L, H = .86, 1.35, 1.18
    for x in (-W / 2, W / 2):
        box((.06, L, .07), (x, 0, .22), "dark"); box((.06, L * .62, .06), (x, .22, 1.10), "dark")
        for y, h in ((-L / 2 + .05, .62), (.0, H), (L / 2 - .05, H)): box((.065, .065, h), (x, y, h / 2), "dark", grain=2)
    for y, z in ((-.05, .22), (L / 2 - .05, .22), (.0, 1.14), (L / 2 - .05, 1.14)): box((W, .05, .06), (0, y, z), "dark")
    rod((-W / 2 - .05, -L / 2 + .05, .60), (W / 2 + .05, -L / 2 + .05, .60), .045, "mid", 14); rod((-W / 2 - .05, L / 2 - .05, .66), (W / 2 + .05, L / 2 - .05, .66), .05, "mid", 14)
    A, B = (-L / 2 + .05, .645), (L / 2 - .05, .71); at = lambda t: (A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t)
    for a, b_, m in ((0, .10, "rose"), (.10, .13, "cream"), (.13, .26, "indigo"), (.26, .28, "cream"), (.28, .36, "rose")):
        p, q = at(a), at(b_); sheet(lambda u, v, p=p, q=q: ((u - .5) * .62, p[0] + (q[0] - p[0]) * v, p[1] + (q[1] - p[1]) * v), m, 6, 2)
    for i in range(40): x = (i / 39 - .5) * .62; p, q = at(.36), at(1); rod((x, *p), (x, *q), .0016, "cream", 3)
    for y in (.06, .18):                                  # the heddles
        for z in (.52, .92): box((.72, .016, .025), (0, y, z), "pale")
        for i in range(26): x = (i / 25 - .5) * .62; rod((x, y, .52), (x, y, .92), .0014, "cream", 3)
        for x in (-.30, .30): rod((x, y, .93), (x, y + .0, 1.14), .004, "straw", 5)
    p = at(.40); box((.74, .035, .15), (0, p[0], p[1]), "mid"); soft((.20, .05, .03), (.14, at(.30)[0], at(.30)[1] + .016), "dark", cuts=4)
    box((W + .02, .24, .035), (0, -L / 2 - .16, .44), "mid"); 
    for x in (-W / 2 + .05, W / 2 - .05): box((.05, .22, .42), (x, -L / 2 - .16, .21), "dark", grain=2)
    for i, m in enumerate(("rose", "indigo", "gold")): lathe([(0, 0), (.05, .01), (.07, .05), (.05, .09), (0, .10)], (-.25 + i * .17, .34, .255), m, 14)


def counter():
    """The low counter of a shop: an abacus, a ledger, a coin box."""
    W, D, H = 1.70, .55, .62
    box((W, D, .045), (0, 0, H - .022), "mid", bevel=.008, seg=2); box((W - .06, D - .06, .04), (0, 0, .03), "dark")
    for x in np.linspace(-W / 2 + .05, W / 2 - .05, 5): box((.05, .05, H - .05), (x, -D / 2 + .05, H / 2 - .02), "dark", grain=2)
    for i in range(4): box(((W - .15) / 4 - .04, .015, H - .10), (-W / 2 + .05 + (W - .1) / 4 * (i + .5), -D / 2 + .06, H / 2 - .02), "mid", grain=2)
    for x in (-1, 1): box((.02, D - .08, H - .08), (x * (W / 2 - .04), 0, H / 2 - .02), "mid", grain=2)
    box((.42, .13, .012), (-.38, -.05, H + .008), "dark")
    for y in (-.065, .065, .018): box((.42, .012, .03), (-.38, -.05 + y, H + .018), "dark")
    for i in range(13):
        x = -.57 + i * .032; rod((x, -.115, H + .022), (x, .015, H + .022), .0016, "pale", 4)
        for k in range(5): lathe([(0, -.005), (.012, 0), (0, .005)], (x, -.105 + k * .014 + (.012 if k > i % 5 else 0), H + .022), "pale", 8, (90, 0, 0), False)
    box((.25, .19, .03), (.10, -.04, H + .015), "indigo", rot=(0, 0, 8)); box((.24, .185, .024), (.103, -.042, H + .016), "paper", rot=(0, 0, 8), bevel=0)
    box((.24, .18, .15), (.58, .02, H + .075), "dark"); box((.05, .008, .05), (.58, -.072, H + .09), "iron"); 
    for s in (-1, 1): box((.025, .185, .152), (.58 + s * .10, .02, H + .076), "iron", bevel=.002)
    for i in range(5): lathe([(0, 0), (.014, 0), (.014, .003), (0, .003)], (.36 + random.uniform(-.05, .05), -.10 + random.uniform(-.04, .04), H + .001), "gold", 12)


def taiko():
    R, L, z = .36, .62, .86
    prof = [(R * (1 + .16 * math.sin(math.pi * t / 10)), -L / 2 + L * t / 10) for t in range(11)]
    lathe(prof, (0, 0, z), "red", 36, (90, 0, 0))
    for s in (-1, 1):
        lathe([(0, 0), (R * .97, 0), (R + .006, -.012), (R + .012, -.05), (R + .004, -.055)], (0, s * (L / 2 + .008), z), "cream", 36, (-90 * s, 0, 0))
        for i in range(28): a = i * math.tau / 28; soft((.024, .024, .024), (math.cos(a) * (R + .014), s * (L / 2 - .025), z + math.sin(a) * (R + .014)), "iron", cuts=2)
        lathe([(0, .0), (.10, 0)], (0, s * (L / 2 + .0095), z), "black", 24, (-90 * s, 0, 0))
    for s in (-1, 1):
        box((.90, .09, .09), (0, s * .24, .06), "dark", bevel=.012)
        for t in (-1, 1): box((.08, .08, 1.02), (t * .36, s * .24, .50), "dark", rot=(0, t * 15, 0), grain=2)
        box((.74, .06, .07), (0, s * .24, .43), "dark")
    for t in (-1, 1): box((.07, .48, .07), (t * .40, 0, .22), "dark")
    for i in range(2): rod((-.18 + i * .07, -.10, .475), (-.10 + i * .07, .30, .475), .016, "pale", 9)
    box((.5, .5, .02), (0, 0, .455), "dark")


def herbs():
    """A pole on the wall with what is drying: radishes, chillies, corn, garlic."""
    rod((-.62, -.10, .74), (.62, -.10, .74), .016, "bamboo", 9)
    for x in (-.55, .55): box((.035, .12, .035), (x, -.05, .74), "dark"); box((.045, .02, .14), (x, -.01, .72), "dark")
    x = -.50
    for kind in ("radish", "chilli", "corn", "radish", "garlic", "chilli", "leaf"):
        rod((x, -.10, .74), (x, -.10, .60), .004, "straw", 5)
        if kind == "radish":
            for s in (-.03, .03):
                lathe([(0, 0), (.012, .05), (.026, .18), (.030, .26), (.018, .29), (0, .295)], (x + s, -.10, .30), "plain", 12)
                for k in range(4): box((.016, .006, .13), (x + s + (k - 1.5) * .010, -.10 - (k % 2) * .012, .635), "leaf", rot=(0, (k - 1.5) * 9, 0), bevel=0)
        elif kind == "chilli":
            for i in range(20): a = i * 2.4; q = .60 - i * .018; rod((x + math.cos(a) * .010, -.10 + math.sin(a) * .010, q), (x + math.cos(a) * .042, -.10 + math.sin(a) * .035, q - .055), .008, "red", 6, .002)
        elif kind == "corn":
            for s in (-.035, .0, .035): lathe([(0, 0), (.016, .02), (.023, .08), (.022, .14), (.014, .17), (0, .175)], (x + s, -.10 - abs(s) * .4, .40), "gold", 12); box((.03, .012, .10), (x + s, -.10, .60), "straw", bevel=0)
        elif kind == "garlic":
            for i in range(7): soft((.055, .055, .05), (x + (-1) ** i * .018, -.10, .58 - i * .040), "plain", cuts=4)
        else:
            for i in range(16): a = i * 2.4; box((.020, .004, .22), (x + math.cos(a) * .025, -.10 + math.sin(a) * .02, .50), "leaf", rot=(math.sin(a) * 10, math.cos(a) * 12, i * 30), bevel=0)
        x += .167


def long_table():
    box((2.30, .74, .05), (0, 0, .345), "dark", bevel=.012, seg=2); box((2.22, .66, .006), (0, 0, .371), "red", bevel=.002)
    for x in (-1.0, 0, 1.0):
        for y in (-.28, .28): box((.07, .07, .32), (x, y, .16), "dark", bevel=.01)
        box((.045, .52, .06), (x, 0, .285), "dark")
    for i in range(3):                                    # bowls, a pot in the middle
        x = (i - 1) * .74
        for s in (-1, 1):
            lathe([(0, 0), (.026, 0), (.028, .010), (.058, .045), (.060, .058), (.055, .056), (.03, .018), (0, .016)], (x - .08, s * .22, .374), "glaze", 18); lathe([(0, 0), (.022, 0), (.05, .035), (.052, .05), (.047, .048), (0, .018)], (x + .07, s * .21, .374), "black", 18)
            for k in (0, .012): rod((x - .09, s * .12 + k, .378), (x + .10, s * .12 + k, .378), .0035, "red", 5)
    lathe([(0, 0), (.13, 0), (.17, .05), (.175, .11), (.185, .115), (.165, .12), (.155, .06), (0, .055)], (.37, 0, .374), "clay", 26); lathe([(0, .09), (.163, .09)], (.37, 0, .374), "orange", 24)
    basket(-.37, 0, .374, .14, .05)
    for i in range(6): a = i * 1.05; lathe([(0, 0), (.025, .004), (.036, .022), (.026, .044), (.006, .05), (0, .047)], (-.37 + math.cos(a) * .065, math.sin(a) * .065, .392), "orange", 12)


# In a villager's hand, the middle of the grip at the origin.
def held_bowl():
    lathe([(0, -.03), (.028, -.03), (.03, -.022), (.060, .012), (.064, .032), (.059, .030), (.035, -.008), (0, -.010)], (0, 0, 0), "glaze", 20); lathe([(0, .020), (.055, .016)], (0, 0, 0), "plain", 16)


def held_cup():
    lathe([(0, -.03), (.022, -.03), (.030, -.01), (.032, .035), (.028, .035), (.026, .0), (0, -.002)], (0, 0, 0), "glaze", 18)


def held_book():
    for s in (-1, 1):
        box((.13, .19, .006), (s * .063, 0, .004), "indigo", rot=(0, -s * 12, 0), bevel=0); box((.122, .182, .010), (s * .062, 0, .013), "paper", rot=(0, -s * 12, 0), bevel=0)
        for i in range(5): box((.003, .13 - i % 2 * .03, .001), (s * (.025 + i * .020), .01, .0195 + (.025 + i * .020) * .21), "black", rot=(0, -s * 12, 0), bevel=0)


def held_ladle():
    rod((0, 0, .10), (0, .02, -.30), .009, "pale", 8); lathe([(0, 0), (.03, .004), (.045, .03), (.040, .03), (.026, .010), (0, .008)], (0, -.02, -.33), "bamboo", 16)


def held_abacus():
    """Lying in the palm, beads up."""
    box((.11, .27, .008), (0, 0, -.004), "dark", bevel=.002)
    for x in (-.052, .052): box((.010, .27, .024), (x, 0, .008), "mid", bevel=.002)
    for y in (-.131, .131): box((.114, .010, .024), (0, y, .008), "mid", bevel=.002)
    box((.008, .25, .020), (.022, 0, .008), "mid", bevel=0)
    for i in range(13):
        y = -.115 + i * .0192; rod((-.05, y, .012), (.05, y, .012), .0014, "pale", 4)
        for k, x in enumerate((-.044, -.033, -.022, -.011)): lathe([(0, -.005), (.009, 0), (0, .005)], (x + (.014 if k > i * 7 % 5 else 0), y, .012), "pale", 8, (0, 90, 0), False)
        lathe([(0, -.005), (.009, 0), (0, .005)], (.034 + i * 3 % 2 * .009, y, .012), "red", 8, (0, 90, 0), False)


def held_brush():
    rod((0, 0, .11), (0, 0, -.09), .006, "bamboo", 9); rod((0, 0, -.09), (0, 0, -.105), .007, "dark", 9); rod((0, 0, -.105), (0, 0, -.145), .0065, "black", 9, .0008); tube([(0, 0, .11), (.008, 0, .125), (0, 0, .135), (-.008, 0, .125), (0, 0, .11)], .0015, "red", 4)


def held_shamisen():
    """Across the lap: the skin faces away from the player, the neck goes up over the left hand."""
    n = len(parts)
    box((.20, .09, .22), (0, 0, .14), "dark", bevel=.022, seg=3)
    for y in (-.046, .046): box((.175, .006, .195), (0, y, .14), "plain", bevel=.002)
    box((.028, .024, .74), (0, 0, .60), "red", bevel=.006, grain=2)
    plate([(-.018, 0, .95), (.018, 0, .95), (.026, .02, 1.05), (.02, .075, 1.12), (-.02, .075, 1.12), (-.026, .02, 1.05)], (0, .022, 0), "dark")
    for i, z in enumerate((.985, 1.02, 1.055)): s = 1 if i % 2 else -1; rod((-s * .015, .008, z), (s * .085, .008, z), .007, "plain", 7, .011)
    for x in (-.007, 0, .007): rod((x, -.050, .07), (x * .9, -.016, .985), .0011, "cream", 4)
    box((.035, .010, .008), (0, -.053, .10), "pale", bevel=.002); box((.075, .006, .03), (0, -.048, .20), "rose", bevel=.002)
    m = Matrix.Scale(.86, 4) @ Matrix.Rotation(math.radians(62), 4, "Y") @ Matrix.Translation((0, 0, -.74))      # the left hand is high on the neck
    for p in parts[n:]: p.matrix_world = m @ p.matrix_world


def held_broom():
    rod((0, 0, .45), (0, 0, -.62), .011, "bamboo", 9); rod((0, 0, -.58), (0, 0, -.70), .020, "dark", 9, .030)
    for i in range(26):
        a = i * 2.4; r = .010 + .018 * (i % 5) / 4; x, y = r * math.cos(a), r * math.sin(a); rod((x, y, -.66), (x * 3.4, y * 1.9, -.96 - i % 3 * .012), .0045, "straw" if i % 3 else "pale", 4, .003)


def held_plane():
    box((.075, .27, .045), (0, 0, 0), "mid", bevel=.006); box((.060, .05, .07), (0, .02, .035), "iron", rot=(-30, 0, 0), bevel=.003)


if __name__ == "__main__":
    run(globals(), {"kamado": 1024, "bookcase": 1024, "loom": 1024, "counter": 768, "taiko": 768, "workbench": 768, "bales": 768, "long_table": 768, "tool_wall": 768})
