class_name AiConfig
extends RefCounted
## How the live talk reaches a model: shipped defaults (data/ai/config.json) plus what
## this phone's owner chose. The key lives only in the app's private folder: never in
## the project, a save, a log or the APK.

const FILE := "res://data/ai/config.json"

var path: String = "user://ai.cfg"
var key: String = ""
var model: String = ""
var spent: float = 0.0        # US dollars, reckoned from the token counts
var defaults: Dictionary = {}

func _init() -> void:
	defaults = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	model = String(defaults["model"])

func models() -> Array:
	return defaults["models"]

func model_info(id: String = model) -> Dictionary:
	for m: Dictionary in models():
		if m["id"] == id:
			return m
	return models()[0]

func read() -> void:
	var f := ConfigFile.new()
	if f.load_encrypted_pass(path, _pass()) != OK:
		return
	key = clean(String(f.get_value("ai", "key", "")))
	model = String(model_info(String(f.get_value("ai", "model", model)))["id"])
	spent = float(f.get_value("ai", "spent", 0.0))

func write() -> void:
	var f := ConfigFile.new()
	f.set_value("ai", "key", key)
	f.set_value("ai", "model", model)
	f.set_value("ai", "spent", spent)
	if f.save_encrypted_pass(path, _pass()) != OK:
		push_error("AiConfig: cannot write the settings.")

## Keeps the key out of plain sight, no more: whoever holds the phone holds the key.
func _pass() -> String:
	return "aletheia" + OS.get_unique_id()

## A pasted key often brings spaces or a line break; neither may reach a header.
static func clean(pasted: String) -> String:
	var out := ""
	for c in pasted:
		if c.unicode_at(0) > 32 and c.unicode_at(0) < 127:
			out += c
	return out.left(300)

func add_usage(u: Dictionary) -> void:
	var p: Dictionary = model_info()["price"]
	spent += (float(u["in"]) * float(p["in"]) + float(u["wrote"]) * float(p["in"]) * 1.25
		+ float(u["cached"]) * float(p["cached"]) + float(u["out"]) * float(p["out"])) / 1000000.0
	write()
