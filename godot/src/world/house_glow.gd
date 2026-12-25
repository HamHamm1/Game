class_name HouseGlow
extends RefCounted
## The two shining papers of a house: the windows, bright by day, and the lamps, lit at
## night. Shared by everything that uses them; HouseInterior keeps them up to date.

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
