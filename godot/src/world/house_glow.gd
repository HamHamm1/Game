class_name HouseGlow
extends RefCounted
## What the inside of a house is made of. Two shining papers: the windows, bright by day,
## and the lamps, lit at night; HouseInterior keeps them up to date. And the surfaces all
## houses share (tools/furniture/surfaces.py): each house tints them by its corner colours.

const PHOTOS := "res://assets/textures/house/"

const SURFACES := {"wood": 0.7, "plaster": 0.95, "tatami": 0.85, "earth": 0.95, "stone": 0.8, "cloth": 1.0}

static var _surfaces: Dictionary = {}

static var _window: StandardMaterial3D
static var _lamp: StandardMaterial3D

static func window() -> StandardMaterial3D:
	if _window == null:
		_window = _paper()
	return _window

static func lamp() -> StandardMaterial3D:
	if _lamp == null:
		_lamp = _paper()
	return _lamp

static func surface(kind: String) -> StandardMaterial3D:
	if not _surfaces.has(kind):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(PHOTOS + kind + ".jpg")
		m.normal_enabled = true
		m.normal_texture = load(PHOTOS + kind + "_normal.png")
		m.normal_scale = 0.7
		m.roughness = SURFACES[kind]
		m.metallic_specular = 0.15   # no bright slits where light grazes an edge
		m.vertex_color_use_as_albedo = true
		if kind == "cloth":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_surfaces[kind] = m
	return _surfaces[kind]

static func _paper() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func update(minute: int) -> void:
	var night := NightLamps.strength(minute)
	var sky := LightingProfile.exterior_at(minute)
	var gold := Color(1.0, 0.90, 0.74).lerp(sky.sun_color, 0.6)
	window().albedo_color = Color(0.97, 0.94, 0.86).lerp(gold, 0.6).lerp(Color(0.17, 0.20, 0.30), night)
	lamp().albedo_color = Color(0.86, 0.81, 0.70).lerp(Color(1.0, 0.80, 0.50), night)
