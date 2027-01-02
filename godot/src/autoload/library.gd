extends Node
## Library — the book house: one new book a day (data/village/books.json), one lesson a day
## with Kaede, and the record of the village, which is written from what has really happened.

const FILE := "res://data/village/books.json"
const LESSON := 18

var _books: Array = []
var _read: Dictionary = {}     # book id -> the day it was read
var _lesson_day: int = -1

func _ready() -> void:
	_books = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	SaveManager.register_savable("library", self)

func books() -> Array:
	return _books

func is_there(b: Dictionary) -> bool:
	return StoryState.matches(b.get("when", {}))

func has_read(id: String) -> bool:
	return _read.has(id)

func read_count() -> int:
	return _read.size()

## Today's new book is still to come.
func can_read_new() -> bool:
	return not _read.values().any(func(d): return int(d) == TimeManager.day_index)

func points(b: Dictionary) -> int:
	return _keen(int(b["points"]))

## Read a book for the first time.
func read(b: Dictionary) -> bool:
	if has_read(b["id"]) or not is_there(b) or not can_read_new():
		return false
	_read[String(b["id"])] = TimeManager.day_index
	StoryState.apply({"set_flag": "read_" + String(b["id"])})
	Skills.gain(b["skill"], points(b))
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("book", true)
	return true

func can_learn() -> bool:
	return _lesson_day != TimeManager.day_index

func teach(skill: String) -> bool:
	if not can_learn():
		return false
	_lesson_day = TimeManager.day_index
	var n := _keen(LESSON)
	Skills.gain(skill, n)
	Goals.count("lessons")
	WorldEvents.notice_posted.emit("ประสบการณ์%s +%d" % [Skills.label_of(skill), n])
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("lesson", true)
	return true

func _keen(n: int) -> int:
	return roundi(n * (1.5 if Meals.is_active("scholar") else 1.0))

## The pages of the village record: [{"title", "text"}]. Empty until Kaede has begun it.
func record() -> Array:
	if StoryState.quest_state("kaede_record") != "done":
		return []
	var met := Villagers.all().filter(func(v): return Villagers.met(v["id"])).map(func(v): return v["name"])
	var out := [
		{"title": "หน้าแรก", "text": "ดอกไม้สองดอก เห็ดหนึ่งดอก หินหนึ่งก้อน เก็บโดยคนในหมู่บ้าน"},
		{"title": "ผู้คน", "text": "ตอนนี้ที่นี่มี %s กับเจ้าของบันทึกหน้าแรก" % ", ".join(met)},
		{"title": "วันเวลา", "text": "วันนี้เป็นวันที่ %d ที่ไฟในหมู่บ้านไม่ดับ" % (TimeManager.day_index + 1)}]
	if Cooking.total() > 0:
		out.append({"title": "ครัว", "text": "ทำอาหารไปแล้ว %d จาน ยังไม่มีจานไหนเหลือ" % Cooking.total()})
	if Fishing.total() > 0:
		out.append({"title": "ลำธาร", "text": "จับปลาได้ %d ตัว รู้จักปลาแล้ว %d ชนิด ส่วน{koi}ไม่มีใครคิดจะจับ"
			% [Fishing.total(), Fishing.all().filter(func(f): return Fishing.caught(f["id"]) > 0).size()]})
	if Village.count_placed() > 0:
		out.append({"title": "ข้าวของ", "text": "มีของวางเพิ่มขึ้นในหมู่บ้าน %d ชิ้น ทุกชิ้นมีคนเลือกที่ให้" % Village.count_placed()})
	if Seasons.kinds_kept() > 0:
		out.append({"title": "เทศกาล", "text": "จัดงานครบ %d ฤดู ทุกครั้งมีคนบอกว่าจะกลับเร็ว แล้วก็ไม่มีใครกลับ" % Seasons.kinds_kept()})
	if read_count() > 0:
		out.append({"title": "บ้านหนังสือ", "text": "มีคนมาอ่านหนังสือแล้ว %d เล่ม และคืนที่เดิมทุกเล่ม" % read_count()})
	if Hall.nights_held() > 0:
		out.append({"title": "ศาลาใหญ่", "text": "กินข้าวด้วยกันในศาลามาแล้ว %d คืน คืนล่าสุดคือ %s" % [Hall.nights_held(), Hall.past()[0]["title"]]})
	for p: Dictionary in out:
		p["text"] = StoryState.fill(p["text"])
	return out

func get_save_data() -> Dictionary:
	return {"read": _read.duplicate(), "lesson_day": _lesson_day}

func load_save_data(data: Dictionary) -> void:
	_read = (data.get("read", {}) as Dictionary).duplicate()
	_lesson_day = int(data.get("lesson_day", -1))
