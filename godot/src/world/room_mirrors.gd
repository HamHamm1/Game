class_name RoomMirrors
extends Node3D
## What metal, glaze, lacquer and polished boards reflect indoors: each room, photographed from
## its middle. Taken when one comes in and again as the light changes, never every frame.

const MOST := 6                       # reflection_count in the project settings
var _taken := -1
var _probes: Array[ReflectionProbe] = []

func setup(plan: HousePlan) -> void:
	if GraphicsManager.preset_name() == "LOW":
		return
	for room: Dictionary in plan.rooms.slice(0, MOST):
		var r: Rect2 = room["rect"]
		var p := ReflectionProbe.new()
		p.position = Vector3(r.get_center().x, plan.height * 0.5, r.get_center().y)
		p.size = Vector3(r.size.x + 0.1, plan.height + 0.2, r.size.y + 0.1)
		p.origin_offset = Vector3(0.0, 1.25 - plan.height * 0.5, 0.0)
		p.box_projection = true
		p.interior = true
		p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.max_distance = 16.0
		add_child(p)
		_probes.append(p)

## Another picture every half hour of the day.
func update(minute: int) -> void:
	if minute / 30 == _taken:
		return
	_taken = minute / 30
	for p in _probes:
		p.max_distance = 16.0 + 0.01 * (_taken % 2)      # a change is what makes it look again
