extends Node
## Sound — plays one-shot effects and owns the volume. All files are synthesised by
## tools/make_sounds.py. Ambience (src/audio/ambience.gd) and Footsteps use `stream()`.

const DIR := "res://assets/audio/"
const VOICES := 8

## Effect -> [number of variants (0 = a single file), volume dB, pitch wobble].
const EFFECTS := {
	"tap": [0, -14.0, 0.03], "pickup": [0, -10.0, 0.0], "dish": [0, -8.0, 0.0],
	"sizzle": [0, -9.0, 0.06], "thud": [0, -6.0, 0.05], "splash": [0, -8.0, 0.08], "plop": [0, -8.0, 0.08],
	"door": [0, -10.0, 0.04], "shave": [0, -10.0, 0.08], "page": [0, -12.0, 0.08], "taiko": [0, -6.0, 0.03], "sweep": [0, -12.0, 0.08],
	"step_dirt": [4, -14.0, 0.08], "step_wood": [4, -13.0, 0.06], "bird": [4, -20.0, 0.05],
}

var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menus make sounds too
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)
	Settings.changed.connect(func(_key: String): _apply_volume())
	_apply_volume()

func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.sound_volume, 0.0001)))
	AudioServer.set_bus_mute(0, Settings.sound_volume <= 0.001)

func stream(file: String) -> AudioStream:
	return load(DIR + file) as AudioStream

## A seamless loop.
func loop(file: String) -> AudioStream:
	var s := stream(file + ".ogg") as AudioStreamOggVorbis
	s.loop = true
	return s

## A variant of an effect, picked at random.
func effect(id: String) -> AudioStream:
	var n: int = EFFECTS[id][0]
	return stream(id + ("_%d" % (randi() % n + 1) if n > 0 else "") + ".wav")

func play(id: String, extra_db: float = 0.0) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = effect(id)
	v.volume_db = float(EFFECTS[id][1]) + extra_db
	v.pitch_scale = 1.0 + randf_range(-1.0, 1.0) * float(EFFECTS[id][2])
	v.play()
