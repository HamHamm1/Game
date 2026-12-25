extends Node
## LiveTalk — free conversation with a villager, answered live by a language model
## (DIALOGUE_DESIGN.md, Level 3). Only coordinates: DialogueContext gathers, PromptBuilder
## words it, a LlmProvider sends it, ReplyCheck reads the answer. A reply can change
## nothing by itself; the game decides what a good talk is worth. The story stays
## authored, and any failure ends in an authored line.

signal changed()

enum State { IDLE, WAITING, STREAMING }

const PROFILES := "res://data/npc_profiles"
const RETRY_AFTER := 1.5

var config := AiConfig.new()
var provider: LlmProvider

var state: State = State.IDLE
var text: String = ""          # what the villager is saying
var asked: String = ""         # what the player said last
var emotion: String = "calm"
var proposal: String = ""      # the activity on offer (Together), if any
var notice: String = ""        # why there was no live answer

var _npc: String = ""
var _history: Dictionary = {}   # npc -> [{who, text}]
var _memory: Dictionary = {}    # npc -> [String], newest last
var _today: Dictionary = {}     # npc -> {day, count}
var _raw: String = ""
var _request: Dictionary = {}
var _retries: int = 0
var _retry_in: float = -1.0
var _profiles: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	config.read()
	var claude := AnthropicProvider.new()
	claude.endpoint = String(config.defaults["endpoint"])
	claude.timeout = float(config.defaults["timeout"])
	claude.key = func() -> String: return config.key
	use(claude)
	SaveManager.register_savable("live_talk", self)
	DialogueManager.changed.connect(func():
		if not DialogueManager.live:
			stop())

## Which provider answers (tests put a MockProvider here).
func use(p: LlmProvider) -> void:
	stop()
	if provider != null:
		provider.queue_free()
	provider = p
	add_child(p)
	p.delta.connect(_on_delta)
	p.done.connect(_on_done)
	p.failed.connect(_on_failed)

func is_ready() -> bool:
	return provider.is_available()

func profile(npc: String) -> Dictionary:
	if not _profiles.has(npc):
		var file := PROFILES.path_join(npc + ".json")
		_profiles[npc] = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
	return _profiles[npc]

func can_talk(npc: String) -> bool:
	return not profile(npc).is_empty()

## Sit down to talk: an authored first line, so nothing waits for the network.
func open(npc: String) -> void:
	stop()
	_npc = npc
	asked = ""
	proposal = ""
	notice = ""
	emotion = "calm"
	text = String((profile(npc)["openers"] as Array).pick_random())
	changed.emit()

func say(words: String) -> void:
	words = words.strip_edges()
	if state != State.IDLE or words == "" or _npc == "" or not is_ready():
		return
	asked = words
	_request = PromptBuilder.build(config, profile(_npc),
		DialogueContext.lines(_npc, profile(_npc), _memory.get(_npc, [])), (_history.get(_npc, []) as Array).duplicate(), words)
	_retries = 0
	_send()

func _send() -> void:
	state = State.WAITING
	_retry_in = -1.0
	_raw = ""
	text = ""
	proposal = ""
	notice = ""
	emotion = "calm"
	changed.emit()
	provider.send(_request)

## The player says yes: the authored conversation takes it from here.
func accept() -> void:
	var a := Together.activity(proposal)
	var still := proposal != "" and Together.can(proposal)
	proposal = ""
	if still:
		DialogueManager.leave_live(String(a["node"]))
	else:
		changed.emit()

## Break off. What was said so far stays on the page but is not remembered.
func stop() -> void:
	if state == State.IDLE:
		return
	state = State.IDLE
	_retry_in = -1.0
	provider.cancel()
	changed.emit()

func _process(delta: float) -> void:
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_send()

func _on_delta(more: String) -> void:
	if state == State.IDLE:
		return
	_raw += more
	var words := ReplyCheck.partial(_raw)
	if words != "" and words != text:
		state = State.STREAMING
		text = words
		changed.emit()

func _on_done(result: Dictionary) -> void:
	if state == State.IDLE:
		return
	config.add_usage(result["usage"])
	if result["stop"] == "refusal":
		_answer_instead("refused", "")
		return
	var r := ReplyCheck.read(result["raw"]) if result["stop"] == "end_turn" else {}
	if r.is_empty():
		_on_failed("bad")
		return
	state = State.IDLE
	text = r["dialogue"]
	emotion = r["emotion"]
	if r["proposal"] in Together.ids(_npc) and Together.can(r["proposal"]):
		proposal = r["proposal"]
	_remember(r)
	changed.emit()

func _on_failed(kind: String) -> void:
	if state == State.IDLE:
		return
	if kind in ["busy", "offline", "bad"] and _retries < int(config.defaults["retry_count"]):
		_retries += 1
		state = State.WAITING
		_retry_in = RETRY_AFTER
		return
	_answer_instead("lost", String(config.defaults["errors"][kind]))

## The authored way out: the conversation always goes on.
func _answer_instead(lines: String, why: String) -> void:
	state = State.IDLE
	emotion = "calm"
	text = String((profile(_npc)[lines] as Array).pick_random())
	notice = why
	changed.emit()

func _remember(r: Dictionary) -> void:
	var h: Array = _history.get_or_add(_npc, [])
	h.append({"who": "player", "text": _request["message"]})
	h.append({"who": "npc", "text": r["dialogue"]})
	# Cut seldom and by half, so the cached beginning stays the same for a while.
	if h.size() > int(config.defaults["history_limit"]):
		_history[_npc] = h.slice(-int(config.defaults["history_limit"]) / 2)
	var m: Array = _memory.get_or_add(_npc, [])
	if r["memory"] != "" and r["memory"] not in m:
		m.append(r["memory"])
		if m.size() > int(config.defaults["memory_limit"]):
			m.pop_front()
	var t: Dictionary = _today.get(_npc, {})
	if int(t.get("day", -1)) != TimeManager.day_index:
		t = {"day": TimeManager.day_index, "count": 0, "good": false}
	t["count"] = int(t["count"]) + 1
	t["good"] = bool(t["good"]) or r["relationship_event"] == "meaningful_conversation"
	_today[_npc] = t
	if t["good"] and int(t["count"]) >= int(config.defaults["good_talk_after"]):
		StoryState.good_talk(_npc)
	AutosaveManager.request_autosave("live_talk", true)

func memories(npc: String) -> Array:
	return _memory.get(npc, [])

func forget(npc: String) -> void:
	_history.erase(npc)
	_memory.erase(npc)
	AutosaveManager.request_autosave("live_talk", true)

# --- save -------------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"history": _history.duplicate(true), "memory": _memory.duplicate(true), "today": _today.duplicate(true)}

func load_save_data(data: Dictionary) -> void:
	stop()
	_history = (data.get("history", {}) as Dictionary).duplicate(true)
	_memory = (data.get("memory", {}) as Dictionary).duplicate(true)
	_today = (data.get("today", {}) as Dictionary).duplicate(true)
