extends Node
## GraphicsManager — resolves a quality preset (LOW/MEDIUM/HIGH/ULTRA) into
## concrete rendering parameters (MOBILE_FIRST.md §5, MOBILE_ART_DIRECTION.md
## §50). It does NOT hold scene references; it emits `changed` and exposes
## get_params(), and the world root applies them to its environment / sun /
## camera / viewport. Systems that don't exist yet (vegetation, reflections,
## particles) read their intent value here when they are built — no
## expensive effect is created just to have a toggle (MOBILE_ART_DIRECTION.md
## §31, the user's "do not implement expensive effects for the sake of it").

signal changed()

const PRESETS: Dictionary = {
	"LOW": {
		"shadows": false, "shadow_max_distance": 20.0, "shadow_splits": 0, "shadow_map": 2048, "shadow_filter": 0, "shadow_blur": 1.0, "view_distance": 90.0,
		"fog": true, "fog_density": 0.011, "glow": false, "ssao": false,
		"scale_3d": 0.7, "msaa": 0,
		"mirror": 0.0, "mirror_every": 1, "vegetation": 0.4, "lod_px": 8.0, "effects": 0.4,
	},
	"MEDIUM": {
		"shadows": true, "shadow_max_distance": 40.0, "shadow_splits": 0, "shadow_map": 2048, "shadow_filter": 2, "shadow_blur": 1.0, "view_distance": 160.0,
		"fog": true, "fog_density": 0.006, "glow": false, "ssao": false,
		"scale_3d": 0.85, "msaa": 1,
		"mirror": 0.33, "mirror_every": 3, "vegetation": 0.7, "lod_px": 4.0, "effects": 0.7,
	},
	"HIGH": {
		"shadows": true, "shadow_max_distance": 80.0, "shadow_splits": 1, "shadow_map": 4096, "shadow_filter": 2, "shadow_blur": 1.0, "view_distance": 300.0,
		"fog": true, "fog_density": 0.005, "glow": true, "ssao": true,
		"scale_3d": 1.0, "msaa": 1,
		"mirror": 0.5, "mirror_every": 2, "vegetation": 1.0, "lod_px": 2.0, "effects": 1.0,
	},
	"ULTRA": {
		"shadows": true, "shadow_max_distance": 150.0, "shadow_splits": 2, "shadow_map": 4096, "shadow_filter": 3, "shadow_blur": 1.0, "view_distance": 500.0,
		"fog": true, "fog_density": 0.004, "glow": true, "ssao": true,
		"scale_3d": 1.0, "msaa": 2,
		"mirror": 0.6, "mirror_every": 1, "vegetation": 1.0, "lod_px": 2.0, "effects": 1.0,
	},
}

func _ready() -> void:
	Settings.changed.connect(_on_settings_changed)

func _on_settings_changed(key: String) -> void:
	if key == "graphics_preset":
		changed.emit()

func preset_name() -> String:
	var p := Settings.graphics_preset
	return p if PRESETS.has(p) else "MEDIUM"

func get_params() -> Dictionary:
	return PRESETS[preset_name()]

func preset_names() -> Array:
	return PRESETS.keys()
