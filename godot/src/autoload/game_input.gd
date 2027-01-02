extends Node
## GameInput — the input abstraction layer (MOBILE_FIRST.md §13). Gameplay
## systems read ONLY from here; they never touch keyboard/mouse/touch APIs
## directly. Both keyboard/mouse (always, for development) and the on-screen
## touch widgets feed the same abstract actions:
##
##     abstract action  ←  keyboard/mouse  OR  touch  OR  (future) controller
##
## This preserves the existing keyboard/mouse gameplay (AI_RULES.md Rule 10)
## while adding touch as a first-class, co-equal source.

signal touch_ui_changed(enabled: bool)
## A panel took over (true) or gave the game back (false).
signal gameplay_lock_changed(locked: bool)

## True when touch controls should be shown/active (mobile, or forced for
## dev preview). Set at boot from platform detection; overridable.
var touch_ui_enabled: bool = false

# --- Touch-fed state (written by the mobile HUD widgets) ---
var _touch_move: Vector2 = Vector2.ZERO       # virtual joystick, ~[-1,1]
var _touch_look_accum: Vector2 = Vector2.ZERO # look-drag area, pixels this frame
var _touch_held: Dictionary = {}              # action -> bool (sprint/crouch)
var _latched: Dictionary = {}                 # action -> bool (edge: interact/jump/pause)

# --- Mouse look accumulation (desktop, only while captured) ---
var _mouse_look_accum: Vector2 = Vector2.ZERO

func _ready() -> void:
	_register_default_actions()
	touch_ui_enabled = _detect_touch_primary()

## Register the abstract input actions in code (so they exist for every
## scene, not just the main one) with default desktop keyboard bindings.
## Physical keycodes = keyboard-layout independent. Touch and controller
## bindings feed the same action names through this autoload.
func _register_default_actions() -> void:
	_bind("move_forward", [KEY_W, KEY_UP])
	_bind("move_back", [KEY_S, KEY_DOWN])
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("sprint", [KEY_SHIFT])
	_bind("crouch", [KEY_CTRL])
	_bind("jump", [KEY_SPACE])
	_bind("interact", [KEY_E])
	_bind("pause", [KEY_ESCAPE])
	_bind("bag", [KEY_I, KEY_TAB])
	_bind("build", [KEY_B])
	_bind("turn", [KEY_R])
	_bind("bigger", [KEY_EQUAL])
	_bind("smaller", [KEY_MINUS])
	_bind("lift", [KEY_X])
	_bind("done", [KEY_Q])
	_bind("quicksave", [KEY_F5])
	_bind("quickload", [KEY_F9])

func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _detect_touch_primary() -> bool:
	if OS.has_feature("mobile"):
		return true
	# A desktop with a touchscreen still defaults to KB/mouse; only treat
	# touch as primary on an actual handheld OS.
	var name := OS.get_name()
	return name == "Android" or name == "iOS"

func set_touch_ui_enabled(value: bool) -> void:
	if value == touch_ui_enabled:
		return
	touch_ui_enabled = value
	touch_ui_changed.emit(value)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_look_accum += (event as InputEventMouseMotion).relative

# --- Gameplay lock (a conversation is open) ---

var _locked: bool = false
var _unlock_at_ms: int = 0

## While locked, movement, look and every action except pause read as idle.
## Unlocking takes a moment, so the press that closed the conversation cannot also
## jump or start the next one.
func set_gameplay_locked(value: bool) -> void:
	_locked = value
	_unlock_at_ms = 0 if value else Time.get_ticks_msec() + 250
	_touch_move = Vector2.ZERO
	_touch_held.clear()
	_latched.clear()
	gameplay_lock_changed.emit(value)

## A panel is open right now (without the short unlock delay).
func is_panel_open() -> bool:
	return _locked

func is_gameplay_locked() -> bool:
	return _locked or Time.get_ticks_msec() < _unlock_at_ms

# --- Feeds from the touch widgets ---

func set_touch_move(v: Vector2) -> void:
	_touch_move = v

func add_touch_look(delta: Vector2) -> void:
	_touch_look_accum += delta

func set_touch_held(action: String, held: bool) -> void:
	_touch_held[action] = held

## Latch an edge-triggered action (interact/jump/pause) from a touch button.
func latch_action(action: String) -> void:
	_latched[action] = true

# --- Reads consumed by gameplay ---

## Combined movement intent, camera-relative resolution done by the caller.
func get_move_vector() -> Vector2:
	if is_gameplay_locked():
		return Vector2.ZERO
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (kb + _touch_move).limit_length(1.0)

## Combined look delta in pixels since last call; caller applies sensitivity.
## Consumes (resets) the accumulators.
func get_look_delta() -> Vector2:
	var d := _mouse_look_accum + _touch_look_accum
	_mouse_look_accum = Vector2.ZERO
	_touch_look_accum = Vector2.ZERO
	return Vector2.ZERO if is_gameplay_locked() else d

## Held state for continuous actions (sprint, crouch).
func is_held(action: String) -> bool:
	if is_gameplay_locked():
		return false
	if InputMap.has_action(action) and Input.is_action_pressed(action):
		return true
	return _touch_held.get(action, false)

## One-shot consume for edge actions (interact, jump, pause). Returns true
## once per press from either keyboard or a touch latch, then clears.
func consume_action(action: String) -> bool:
	var kb := InputMap.has_action(action) and Input.is_action_just_pressed(action)
	var touched: bool = _latched.get(action, false)
	_latched[action] = false
	if action != "pause" and is_gameplay_locked():
		return false
	return kb or touched
