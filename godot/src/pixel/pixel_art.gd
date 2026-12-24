class_name PixelArt
extends RefCounted
## M3.0 — builds runtime resources from the baked pixel PNGs (tools/pixel_baker.gd):
## a terrain TileSet (grass / flower-grass / dirt path / water, with water
## collidable) and 4-direction walk SpriteFrames from a 3x4 character sheet. Keeps
## all the "how the art becomes engine resources" in one place so the world,
## player and NPC scenes stay small.

const DIR := "res://assets/pixel/"
const TILE := 16

# terrain tile ids (source ids in the built TileSet)
enum Tile { GRASS = 0, FLOWER = 1, PATH = 2, WATER = 3 }

static func terrain_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer(0)
	ts.set_physics_layer_collision_layer(0, 1)   # world solids on layer 1
	var files: Array[String] = ["grass.png", "grass_flower.png", "path.png", "water.png"]
	for i in files.size():
		var src := TileSetAtlasSource.new()
		src.texture = load(DIR + files[i]) as Texture2D
		src.texture_region_size = Vector2i(TILE, TILE)
		src.create_tile(Vector2i(0, 0))
		ts.add_source(src, i)
		# Water blocks walking: give its one tile a full-cell collision polygon
		# (after the source is in the TileSet, so physics layer 0 exists on it).
		if i == Tile.WATER:
			var td := src.get_tile_data(Vector2i(0, 0), 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	return ts

## 4-direction walk frames from a 3-col (idle, stepA, stepB) x 4-row
## (down, left, right, up) 16px sheet. Each anim bobs idle→step→idle→step.
static func char_frames(sheet_path: String) -> SpriteFrames:
	var tex := load(sheet_path) as Texture2D
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var dirs: Array[String] = ["down", "left", "right", "up"]
	for row in dirs.size():
		var nm: String = dirs[row]
		sf.add_animation(nm)
		sf.set_animation_loop(nm, true)
		sf.set_animation_speed(nm, 6.0)
		var order: Array[int] = [0, 1, 0, 2]   # idle, stepA, idle, stepB
		for col in order:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col * TILE, row * TILE, TILE, TILE)
			sf.add_frame(nm, at)
	return sf

static func sprite(name: String) -> Texture2D:
	return load(DIR + name) as Texture2D
