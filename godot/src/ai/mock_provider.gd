class_name MockProvider
extends LlmProvider
## Answers without a network or a cost: for tests. `replies` are used in order; a
## Dictionary is sent as JSON, a String as it stands, and "!busy" fails that way.

var replies: Array = []
var requests: Array[Dictionary] = []
var hold: bool = false   # leave requests unanswered

func is_available() -> bool:
	return true

func send(request: Dictionary) -> void:
	requests.append(request)
	if hold:
		return
	var r: Variant = replies.pop_front() if not replies.is_empty() else \
		{"dialogue": "อืม ฉันฟังอยู่", "emotion": "calm", "relationship_event": "none", "memory": ""}
	if r is String and r.begins_with("!"):
		failed.emit(r.substr(1))
		return
	var raw: String = r if r is String else JSON.stringify(r, "", false)
	for at in range(0, raw.length(), 7):
		delta.emit(raw.substr(at, 7))
	done.emit({"raw": raw, "stop": "end_turn", "usage": {"in": 1000, "cached": 0, "wrote": 0, "out": 100}})
