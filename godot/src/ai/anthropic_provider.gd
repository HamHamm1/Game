class_name AnthropicProvider
extends LlmProvider
## Claude over raw HTTPS (there is no SDK for GDScript): POST /v1/messages with
## server-sent events, polled from _process so the game never waits.

const VERSION := "2026-10-21"
const FALLBACK_BETA := "server-side-fallback-2026-07-01"

var endpoint: String = "https://api.anthropic.com"   # a proxy speaking the same API works too
var key: Callable                                    # () -> String, asked for at each request
var timeout: float = 45.0                            # seconds without anything arriving

var _http: HTTPClient
var _payload: String = ""
var _headers: PackedStringArray = []
var _sent: bool = false
var _code: int = 0
var _buffer := PackedByteArray()
var _quiet: float = 0.0
var _raw: String = ""
var _stop: String = ""
var _usage: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the settings page tests a key while paused
	set_process(false)

func is_available() -> bool:
	return String(key.call()) != ""

func send(request: Dictionary) -> void:
	cancel()
	_payload = JSON.stringify(body_for(request), "", false)
	_headers = ["content-type: application/json", "anthropic-version: " + VERSION,
		"x-api-key: " + String(key.call())]
	if bool(request.get("fallbacks", false)):
		_headers.append("anthropic-beta: " + FALLBACK_BETA)
	_sent = false
	_code = 0
	_buffer.clear()
	_quiet = 0.0
	_raw = ""
	_stop = ""
	_usage = {"in": 0, "cached": 0, "wrote": 0, "out": 0}
	_http = HTTPClient.new()
	var secure := endpoint.begins_with("https://")
	var host := endpoint.get_slice("://", 1).trim_suffix("/")
	var port := 443 if secure else 80
	if ":" in host:
		port = int(host.get_slice(":", 1))
		host = host.get_slice(":", 0)
	if _http.connect_to_host(host, port, TLSOptions.client() if secure else null) != OK:
		_fail("offline")
		return
	set_process(true)

func cancel() -> void:
	set_process(false)
	if _http != null:
		_http.close()
		_http = null

## This API's shape of a request. The stable layers come first and are cached; what
## changes every turn goes last, as an operator message the player cannot write.
static func body_for(r: Dictionary) -> Dictionary:
	var system: Array = []
	for layer: String in r["system"]:
		system.append({"type": "text", "text": layer})
	system[-1]["cache_control"] = {"type": "ephemeral"}
	var messages: Array = []
	for m: Dictionary in r["history"]:
		messages.append({"role": "assistant" if m["who"] == "npc" else "user",
			"content": [{"type": "text", "text": m["text"]}]})
	if not messages.is_empty():
		messages[-1]["content"][0]["cache_control"] = {"type": "ephemeral"}
	messages.append({"role": "user", "content": r["message"]})
	messages.append({"role": "system", "content": r["context"]})
	var body := {"model": r["model"], "max_tokens": int(r["max_tokens"]), "stream": true,
		"system": system, "messages": messages,
		"output_config": {"effort": r["effort"], "format": {"type": "json_schema", "schema": r["schema"]}}}
	if bool(r.get("fallbacks", false)):
		body["fallbacks"] = "default"   # a mistaken safety refusal is retried on another model
	return body

func _process(delta_s: float) -> void:
	_quiet += minf(delta_s, 0.5)
	if _quiet > timeout:
		_fail("offline")
		return
	_http.poll()
	match _http.get_status():
		HTTPClient.STATUS_CONNECTED:
			if not _sent:
				_sent = true
				if _http.request(HTTPClient.METHOD_POST, "/v1/messages", _headers, _payload) != OK:
					_fail("offline")
			elif _code != 0:
				_ended()
			else:
				_fail("offline")
		HTTPClient.STATUS_BODY:
			_code = _http.get_response_code()
			for _i in 16:
				var chunk := _http.read_response_body_chunk()
				if chunk.is_empty():
					break
				_quiet = 0.0
				_buffer.append_array(chunk)
			if _code == 200:
				_read_events()
		HTTPClient.STATUS_DISCONNECTED:
			if _code != 0:
				_ended()
			else:
				_fail("offline")
		HTTPClient.STATUS_CANT_CONNECT, HTTPClient.STATUS_CANT_RESOLVE, \
		HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_TLS_HANDSHAKE_ERROR:
			_fail("offline")

## The body is over without message_stop: an error page, or a cut line.
func _ended() -> void:
	if _code == 200:
		_fail("offline")
	else:
		_fail(kind_of(_code, _buffer.get_string_from_utf8()))

static func kind_of(code: int, body: String) -> String:
	if code in [401, 403]:
		return "key"
	if code == 402 or "credit balance" in body:
		return "credit"
	if code == 429 or code >= 500:
		return "busy"
	return "bad"

## Whole lines only: a chunk may end inside a Thai letter.
func _read_events() -> void:
	while _http != null:
		var end := _buffer.find(10)
		if end < 0:
			return
		var line := _buffer.slice(0, end).get_string_from_utf8().strip_edges()
		_buffer = _buffer.slice(end + 1)
		if not line.begins_with("data:"):
			continue
		var e: Variant = JSON.parse_string(line.substr(5))
		if e is Dictionary:
			_on_event(e)

func _on_event(e: Dictionary) -> void:
	match String(e.get("type", "")):
		"message_start":
			_count((e.get("message", {}) as Dictionary).get("usage", {}))
		"content_block_delta":
			var d: Dictionary = e.get("delta", {})
			if d.get("type", "") == "text_delta":
				_raw += String(d["text"])
				delta.emit(String(d["text"]))
		"message_delta":
			_count(e.get("usage", {}))
			var why: Variant = (e.get("delta", {}) as Dictionary).get("stop_reason")
			if why != null:
				_stop = String(why)
		"message_stop":
			cancel()
			done.emit({"raw": _raw, "stop": _stop, "usage": _usage})
		"error":
			_fail("busy")

func _count(u: Variant) -> void:
	if not u is Dictionary:
		return
	for k: Array in [["in", "input_tokens"], ["cached", "cache_read_input_tokens"],
			["wrote", "cache_creation_input_tokens"], ["out", "output_tokens"]]:
		if u.get(k[1]) != null:
			_usage[k[0]] = int(u[k[1]])

func _fail(kind: String) -> void:
	cancel()
	failed.emit(kind)
