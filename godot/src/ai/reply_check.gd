class_name ReplyCheck
extends RefCounted
## Nothing a model writes is trusted: only a well-formed reply gets through, cut to
## size, with every field from a fixed list (DIALOGUE_DESIGN.md §5).

## emotion -> how it is shown beside the name
const EMOTIONS := {"calm": "", "happy": "ยิ้ม", "amused": "หัวเราะเบา ๆ", "shy": "หลบตา",
	"thoughtful": "คิดอยู่", "sad": "เงียบลง", "surprised": "ตกใจนิดหน่อย"}
const EVENTS: Array[String] = ["none", "meaningful_conversation"]
const DIALOGUE_LIMIT := 420
const MEMORY_LIMIT := 120

## {dialogue, emotion, relationship_event, memory, proposal}, or {} if it is not usable.
static func read(raw: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(raw) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not d.get("dialogue") is String or tidy(d["dialogue"], DIALOGUE_LIMIT) == "":
		return {}
	var emotion: Variant = d.get("emotion")
	var event: Variant = d.get("relationship_event")
	return {"dialogue": tidy(d["dialogue"], DIALOGUE_LIMIT),
		"emotion": emotion if emotion is String and EMOTIONS.has(emotion) else "calm",
		"relationship_event": event if event is String and event in EVENTS else "none",
		"memory": tidy(d["memory"], MEMORY_LIMIT) if d.get("memory") is String else "",
		"proposal": d["proposal"] if d.get("proposal") is String and d["proposal"] != "none" else ""}

static func tidy(from: String, limit: int) -> String:
	var out := from.replace("\n", " ").replace("\t", " ").replace("*", "").strip_escapes().strip_edges()
	return out if out.length() <= limit else out.left(limit) + "…"

## The words so far, out of JSON that is still arriving.
static func partial(raw: String) -> String:
	var at := raw.find("\"dialogue\"")
	at = raw.find("\"", raw.find(":", at)) if at >= 0 else -1
	if at < 0 or raw.find(":") < 0:
		return ""
	var i := at + 1
	var end := i
	while i < raw.length() and raw[i] != "\"":
		if raw[i] == "\\":
			var long := i + 1 < raw.length() and raw[i + 1] == "u"
			if i + (6 if long else 2) > raw.length():
				break
			i += 6 if long else 2
		else:
			i += 1
		end = i
	var words: Variant = JSON.parse_string("\"" + raw.substr(at + 1, end - at - 1) + "\"")
	return tidy(words, DIALOGUE_LIMIT) if words is String else ""
