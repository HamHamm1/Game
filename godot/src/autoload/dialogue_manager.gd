extends Node
## DialogueManager — runs authored conversations (DIALOGUE_DESIGN.md §9, Level 1). A
## choice leading to LIVE hands over to LiveTalk (Level 3) until end(). Holds only
## WHERE a conversation is; every condition and state change goes through StoryState,
## the text lives in data/dialogue/<id>.json, and DialogueBox draws it.
##
## A file has ordered `entries` ({when, node}; the first that matches opens the
## conversation) and `nodes` ({do, lines, choices | next}). A line is a string, or
## a list of {when, text} of which the first match is spoken, or {who, text} when another
## villager standing by says it (with `when`: only if it fits). Instead of choices a node
## may have `ask` {name, hint, next}: the player types a name.

signal changed()   # new text / choices to show, or the conversation ended

const LIVE := "@live"
const DIR := "res://data/dialogue"

var text: String = ""
var choices: Array[Dictionary] = []   # the choices on offer (empty = tap to go on)
var asking: Dictionary = {}           # the name being asked for, if any
var speaker: String = ""
var npc_id: String = ""
var live: bool = false   # free conversation: TalkPanel shows LiveTalk instead

var _npc: NpcPrototype
var _data: Dictionary = {}
var _node: Dictionary = {}
var _lines: Array = []   # of the node, less those whose `when` does not fit
var _line: int = 0
var _open: bool = false
var _cache: Dictionary = {}

func _ready() -> void:
	WorldEvents.game_loaded.connect(end)
	WorldEvents.location_transition_requested.connect(func(_a, _b): end())

func is_open() -> bool:
	return _open

func definition(id: String) -> Dictionary:
	if not _cache.has(id):
		var path := DIR.path_join(id + ".json")
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
			if FileAccess.file_exists(path) else null
		if not (d is Dictionary and d.has("entries") and d.has("nodes")):
			push_error("DialogueManager: no valid conversation '%s'" % id)
			d = {}
		_cache[id] = d
	return _cache[id]

## Open conversation `id` with `npc` (may be null). False if there is nothing to say.
func start(id: String, npc: NpcPrototype) -> bool:
	if _open:
		return false
	_data = definition(id)
	for e: Dictionary in _data.get("entries", []):
		if StoryState.matches(e.get("when", {})):
			_npc = npc
			npc_id = npc.dialogue_id if npc != null else id
			speaker = npc.display_name if npc != null else String(_data.get("speaker", id))
			_open = true
			if npc != null:
				npc.tree_exiting.connect(end, CONNECT_ONE_SHOT)
			GameInput.set_gameplay_locked(true)
			_enter(String(e["node"]))
			StoryState.mark_talked(id)
			return true
	return false

## Tap: next line, next node, or the end. Ignored while a choice is awaited.
func advance() -> void:
	if not _open or live or not choices.is_empty() or not asking.is_empty():
		return
	if _line + 1 < _lines.size():
		_line += 1
		_show()
	elif _node.has("next"):
		_enter(String(_node["next"]))
	else:
		end()

func choose(index: int) -> void:
	if _open and index >= 0 and index < choices.size():
		_enter(String(choices[index]["next"]))

## The player typed a name; nothing usable keeps the question open.
func answer(words: String) -> void:
	if asking.is_empty() or StoryState.tidy_name(words) == "":
		return
	StoryState.give_name(String(asking["name"]), words)
	_enter(String(asking["next"]))

## From free talk back into the authored conversation, at `node`.
func leave_live(node: String) -> void:
	if live:
		live = false
		_enter(node)

func end() -> void:
	if not _open:
		return
	_open = false
	live = false
	text = ""
	choices = []
	asking = {}
	GameInput.set_gameplay_locked(false)
	if is_instance_valid(_npc):
		if _npc.tree_exiting.is_connected(end):
			_npc.tree_exiting.disconnect(end)
		_npc.end_talk()
	_npc = null
	changed.emit()

## Let the villager's hands go with words that LiveTalk brought.
func gesture(words: String) -> void:
	if is_instance_valid(_npc):
		_npc.speak(words)

func _enter(id: String) -> void:
	if id == LIVE:
		live = true
		text = ""
		choices = []
		changed.emit()
		return
	_node = (_data["nodes"] as Dictionary).get(id, {})
	if _node.is_empty():
		push_error("DialogueManager: missing node '%s'" % id)
		end()
		return
	StoryState.apply(_node.get("do", {}))
	_lines = (_node["lines"] as Array).filter(func(l): return not l is Dictionary or StoryState.matches(l.get("when", {})))
	_line = 0
	_show()

func _show() -> void:
	var line: Variant = _lines[_line]
	var by: NpcPrototype = _npc if is_instance_valid(_npc) else null
	if line is Dictionary:
		speaker = Villagers.name_of(line["who"])
		by = Villagers.body(line["who"])
		line = line["text"]
		_turn_to(by)
	text = pick(line)
	if by != null:
		by.speak(text)
	choices = []
	asking = {}
	if _line == _lines.size() - 1:
		asking = _node.get("ask", {})
		for c: Dictionary in _node.get("choices", []):
			if StoryState.matches(c.get("when", {})):
				choices.append(c)
	changed.emit()

## Several people in one conversation: the player looks at whoever speaks, and they at
## the player (their own brain turns them back later).
func _turn_to(who: NpcPrototype) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if who != null and player != null and player.camera_rig != null and player.is_inside_tree():
		player.camera_rig.frame_above_panel(who.head_point())
		if not who.is_seated():   # seated, the head is enough
			who.look_at_player(player.global_position)

## The first variant that fits, of a line given as text or a list of variants.
func pick(line: Variant) -> String:
	if line is String:
		return StoryState.fill(line)
	for v: Dictionary in line:
		if StoryState.matches(v.get("when", {})):
			return StoryState.fill(String(v["text"]))
	return "…"
