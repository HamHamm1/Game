extends SceneTree
## M3.0 — procedural pixel-art asset baker. Builds the whole 2D village art set in
## code (no external 3D models needed) and writes PNGs to assets/pixel/. Run once:
##   godot --headless --script tools/pixel_baker.gd
## Sprites are authored as char grids (space = transparent); tiles are generated
## with a seeded noise so they tile without obvious repetition. Japanese rural
## village palette, echoing the earlier 3D village (dark wood, tiled roofs, a blue
## stream, cherry blossom).

const OUT := "res://assets/pixel/"

var PAL := {
	"o": c("20181aff"),   # outline / dark
	"g": c("4f7a37ff"), "G": c("5f9142ff"), "j": c("3f682eff"),   # grass
	"d": c("9a7850ff"), "D": c("7c5e3eff"), "t": c("b59468ff"),   # dirt / path
	"w": c("3f6ea8ff"), "W": c("5a8fc6ff"), "a": c("7fb0dcff"),   # water
	"k": c("3b2d22ff"), "K": c("5a4433ff"), "L": c("6f553fff"),   # wood
	"r": c("474b54ff"), "R": c("646a74ff"), "m": c("2f333aff"),   # roof
	"p": c("e79ec0ff"), "P": c("f4c8dcff"), "q": c("d27aa6ff"),   # blossom
	"n": c("5a4030ff"), "N": c("6e5038ff"),   # trunk
	"s": c("8b9099ff"), "S": c("a7acb4ff"),   # stone
	"f": c("e8b892ff"), "F": c("d6a078ff"),   # skin
	"h": c("2a211cff"), "H": c("3a2e26ff"),   # hair
	"b": c("2f5a86ff"), "B": c("3f6f9cff"),   # blue cloth (villager)
	"v": c("3e6b38ff"), "V": c("4f8046ff"),   # green cloth (player)
	"y": c("23262eff"), "e": c("15110eff"),   # pants / eye
	"i": c("efe6c8ff"), "u": c("c8b88cff"),   # paper lantern / tan
}

func c(hex: String) -> Color:
	return Color.html(hex)

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# --- terrain tiles (16x16) ---
	_grass("grass.png", 991, 0)
	_grass("grass_flower.png", 992, 3)
	_path("path.png", 993)
	_water("water.png", 994)
	# --- objects / characters ---
	_grid("tree.png", _TREE)
	_grid("rock.png", _ROCK)
	_grid("house.png", _HOUSE)
	_grid("lantern.png", _LANTERN)
	_grid("sign.png", _SIGN)
	_char_sheet("player.png", "v", "V", "h")      # green-clad player
	_char_sheet("npc.png", "b", "B", "H")         # blue jinbei villager (NPC)
	print("PIXEL BAKE DONE -> ", OUT)
	quit()

# --- tile generators --------------------------------------------------------

func _img(w: int, h: int) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im

func _save(im: Image, name: String) -> void:
	im.save_png(OUT + name)

func _grass(name: String, seed: int, flowers: int) -> void:
	var im := _img(16, 16)
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for y in 16:
		for x in 16:
			var r := rng.randf()
			im.set_pixel(x, y, PAL["g"] if r < 0.7 else (PAL["G"] if r < 0.88 else PAL["j"]))
	for _i in flowers:
		var fx := rng.randi_range(1, 14); var fy := rng.randi_range(1, 14)
		im.set_pixel(fx, fy, PAL["P"]); im.set_pixel(fx, fy + 1, PAL["p"])
	_save(im, name)

func _path(name: String, seed: int) -> void:
	var im := _img(16, 16)
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for y in 16:
		for x in 16:
			var r := rng.randf()
			im.set_pixel(x, y, PAL["d"] if r < 0.68 else (PAL["t"] if r < 0.86 else PAL["D"]))
	for _i in 5:
		im.set_pixel(rng.randi_range(0, 15), rng.randi_range(0, 15), PAL["s"])
	_save(im, name)

func _water(name: String, seed: int) -> void:
	var im := _img(16, 16)
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for y in 16:
		for x in 16:
			var r := rng.randf()
			im.set_pixel(x, y, PAL["w"] if r < 0.75 else PAL["W"])
	for y in range(2, 16, 5):
		for x in 16:
			if (x + y) % 3 == 0:
				im.set_pixel(x, (y + rng.randi_range(0, 1)) % 16, PAL["a"])
	_save(im, name)

# --- char-grid sprites ------------------------------------------------------

func _grid(name: String, rows: Array) -> void:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, (r as String).length())
	var im := _img(w, h)
	for y in h:
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if ch != " " and PAL.has(ch):
				im.set_pixel(x, y, PAL[ch])
	_save(im, name)

## A 3-frame x 4-direction character sheet (16x16 cells): rows = down,left,right,up;
## cols = idle, stepA, stepB. Built from base poses with the legs nudged per frame.
func _char_sheet(name: String, cloth: String, cloth2: String, hair: String) -> void:
	var sheet := _img(16 * 3, 16 * 4)
	var dirs := [_body_down(cloth, cloth2, hair), _body_side(cloth, cloth2, hair),
		_body_side(cloth, cloth2, hair), _body_up(cloth, cloth2, hair)]
	for d in 4:
		var base: Array = dirs[d]
		for f in 3:
			var frame := _walk_frame(base, f)
			if d == 2:
				frame = _mirror(frame)   # right = mirrored side
			_blit(sheet, frame, 16 * f, 16 * d)
	_save(sheet, name)

func _blit(dst: Image, rows: Array, ox: int, oy: int) -> void:
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if ch != " " and PAL.has(ch):
				dst.set_pixel(ox + x, oy + y, PAL[ch])

func _mirror(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		var s: String = r
		var rev := ""
		for i in range(s.length() - 1, -1, -1):
			rev += s[i]
		# pad to 16 so mirroring keeps alignment
		while rev.length() < 16:
			rev += " "
		out.append(rev)
	return out

## Nudge the two foot rows to fake a walk cycle (frame 0 idle, 1 left-step, 2 right).
func _walk_frame(base: Array, f: int) -> Array:
	var rows: Array = base.duplicate(true)
	if f == 0:
		return rows
	var legA := 13
	var legB := 14
	# swap a foot pixel left/right depending on frame for a simple bob
	if f == 1:
		rows[legA] = _shift(rows[legA], -1)
		rows[legB] = _shift(rows[legB], 1)
	else:
		rows[legA] = _shift(rows[legA], 1)
		rows[legB] = _shift(rows[legB], -1)
	return rows

func _shift(row: String, dx: int) -> String:
	var s := row
	while s.length() < 16:
		s += " "
	if dx < 0:
		return (s.substr(1) + " ")
	return (" " + s.substr(0, 15))

# Char-grid bodies (16x16). c=cloth, C=cloth hi, H=hair. Uses skin f/F, pants y, eye e.
func _body_down(cc: String, cC: String, H: String) -> Array:
	return _subst([
		"                ",
		"     HHHHHH     ",
		"    H%H%H%H%H    ".replace("%", H),
		"    HffffffH    ",
		"    HffffffH    ",
		"    fe ffe f    ".substr(0,16),
		"    HffffffH    ",
		"     ffffff     ",
		"     occcccco    ",
		"   fcCcccCcf    ",
		"   fcccccccf    ",
		"    occcccco    ",
		"    oyyyyyyo    ",
		"    oy    yo    ",
		"    oo    oo    ",
		"                ",
	], cc, cC, H)

func _body_up(cc: String, cC: String, H: String) -> Array:
	return _subst([
		"                ",
		"     HHHHHH     ",
		"    HHHHHHHH    ",
		"    HHHHHHHH    ",
		"    HHHHHHHH    ",
		"    HHHHHHHH    ",
		"    HHHHHHHH    ",
		"     HHHHHH     ",
		"    occcccco    ",
		"   fcCcccCcf    ",
		"   fcccccccf    ",
		"    occcccco    ",
		"    oyyyyyyo    ",
		"    oy    yo    ",
		"    oo    oo    ",
		"                ",
	], cc, cC, H)

func _body_side(cc: String, cC: String, H: String) -> Array:
	return _subst([
		"                ",
		"     HHHHH      ",
		"    HHHHHHH     ",
		"    HffffH      ",
		"    Hfffe H     ".substr(0,16),
		"    Hffff H     ".substr(0,16),
		"    Hffff       ",
		"     ffff       ",
		"    occcc o     ".substr(0,16),
		"   fcCccc f     ".substr(0,16),
		"    ccccc       ",
		"    occcc o     ".substr(0,16),
		"    oyyyy       ",
		"    oy yy       ",
		"    oo oo       ",
		"                ",
	], cc, cC, H)

## Replace placeholder 'c'/'C' with the cloth chars and keep hair 'H' as given.
func _subst(rows: Array, cc: String, cC: String, H: String) -> Array:
	var out: Array = []
	for r in rows:
		var s: String = r
		s = s.replace("c", cc).replace("C", cC)
		out.append(s)
	return out

# --- object art (char grids) ------------------------------------------------

var _TREE := [
	"      qpp       ",
	"    qppppppq     ",
	"   pppPPpppp     ",
	"  qppPPPPpppq    ",
	"  pppppPPpppp    ",
	"  qpppppppppq    ",
	"   ppppppppp     ",
	"    qpppppq      ",
	"      nNn        ",
	"      nNn        ",
	"      nNn        ",
	"     onNno       ",
]

var _ROCK := [
	"                ",
	"     ossso      ",
	"   osSSSSSo     ",
	"  osSSSsSSSo    ",
	"  oSSssSSSSo    ",
	"  osSSSSSsso    ",
	"   ooooooooo    ",
	"                ",
]

var _HOUSE := [
	"                                ",
	"        rrrrrrrrrrrrrr          ",
	"       rmmmmmmmmmmmmmmr         ",
	"      rmRRRRRRRRRRRRRRmr        ",
	"     rmRRRRRRRRRRRRRRRRmr       ",
	"    rrmmmmmmmmmmmmmmmmmmrr      ",
	"    rLLLLLLLLLLLLLLLLLLLLr      ",
	"    kK  KKKKKKKKKK  KKKKKk      ",
	"    kK  K kk  kk K  KiiiKk      ",
	"    kK  K kk  kk K  KiiiKk      ",
	"    kK  K kk  kk K  KiiiKk      ",
	"    kKKKK kk  kk KKKKKKKKk      ",
	"    kkkkk kk  kk kkkkkkkkk      ",
	"    oooooookkooookoooooooo      ",
	"                                ",
	"                                ",
]

var _LANTERN := [
	"   o    ",
	"   k    ",
	"  oooo  ",
	" oiiiio ",
	" oiiiio ",
	" oieiio ",
	" oiiiio ",
	"  oooo  ",
	"   k    ",
]

var _SIGN := [
	"  oooooo  ",
	" oLLLLLLo ",
	" oLiiiiLo ",
	" oLiiiiLo ",
	" oLLLLLLo ",
	"   oKKo   ",
	"   oKKo   ",
	"   oKKo   ",
	"  ooKKoo  ",
]
