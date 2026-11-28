extends Node
## Everything the whole app shares: saved settings, the button setup,
## stats, and one place to ask "is PASS pressed right now?".
## Nothing here talks to FC 26 or Steam's files; it only reads the controller.

const SAVE_PATH := "user://fc26trainer_save.json"

## FC 26 Classic controls, as the letters printed on a Nintendo controller
## with Steam's "Use Nintendo Button Layout" ON (letters match FC 26 prompts).
const ACTIONS := [
	{"id": "pass", "name": "Pass", "label": "A", "def": "Contain (hold)"},
	{"id": "lob", "name": "Lob pass / Cross", "label": "B", "def": "Tackle / Push"},
	{"id": "shoot", "name": "Shoot", "label": "X", "def": "Slide tackle"},
	{"id": "through", "name": "Through ball", "label": "Y", "def": "Goalkeeper rush out"},
	{"id": "sprint", "name": "Sprint", "label": "ZR", "def": "Sprint"},
	{"id": "jockey", "name": "Jockey / Shield", "label": "ZL", "def": "Jockey"},
	{"id": "switch", "name": "Switch player", "label": "L", "def": "Switch player"},
	{"id": "finesse", "name": "Finesse shot modifier", "label": "R", "def": "Teammate contain (hold)"},
	{"id": "pause", "name": "Pause", "label": "+", "def": "Pause"},
]

## Buttons with no FC 26 action of their own that the setup still learns,
## so the controller picture can light them up.
const EXTRA_BUTTONS := [
	{"id": "gl", "name": "GL (back left)", "label": "GL"},
	{"id": "gr", "name": "GR (back right)", "label": "GR"},
	{"id": "c", "name": "C button", "label": "C"},
]

## Where each printed letter usually lands in Godot's numbering when Steam
## passes the pad through. The setup screen overrides these with what you press.
const DEFAULT_LABEL_MAP := {
	"B": {"t": "b", "i": 0}, "A": {"t": "b", "i": 1}, "Y": {"t": "b", "i": 2}, "X": {"t": "b", "i": 3},
	"-": {"t": "b", "i": 4}, "HOME": {"t": "b", "i": 5}, "+": {"t": "b", "i": 6},
	"LS": {"t": "b", "i": 7}, "RS": {"t": "b", "i": 8}, "L": {"t": "b", "i": 9}, "R": {"t": "b", "i": 10},
	"UP": {"t": "b", "i": 11}, "DOWN": {"t": "b", "i": 12}, "LEFT": {"t": "b", "i": 13}, "RIGHT": {"t": "b", "i": 14},
	"CAPTURE": {"t": "b", "i": 15}, "GR": {"t": "b", "i": 16}, "GL": {"t": "b", "i": 17},
	"ZL": {"t": "a", "i": 4}, "ZR": {"t": "a", "i": 5},
}

## Keyboard stand ins so the app can be tested without a controller.
const KEYS := {
	"pass": KEY_J, "lob": KEY_L, "shoot": KEY_K, "through": KEY_I, "sprint": KEY_SHIFT,
	"jockey": KEY_CTRL, "switch": KEY_Q, "finesse": KEY_E, "pause": KEY_ESCAPE,
	"UP": KEY_1, "DOWN": KEY_2, "LEFT": KEY_3, "RIGHT": KEY_4,
}

var data := {}
var label_map := {}
var device := 0
var _now := {}
var _before := {}
var _press_time := {}
## Test hooks: the automated tests drive the game through these.
var fake := {}
var fake_left := Vector2.ZERO
var fake_right := Vector2.ZERO
var time_scale_user := 1.0

signal settings_changed


func _ready() -> void:
	process_priority = -100
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()


func default_data() -> Dictionary:
	return {
		"version": 1,
		"calibrated": false,
		"labels": {},
		"muted": false,
		"volume": 0.8,
		"difficulty": 1,
		"team_size": 5,
		"match_minutes": 4,
		"camera": "broadcast",
		"hints": true,
		"my_nation": "ENG",
		"opp_nation": "ESP",
		"tournament": {},
		"stats": {
			"matches": [],
			"drills": {},
			"penalties": {"taken": 0, "scored": 0, "saved": 0, "missed": 0, "grid": [0, 0, 0, 0, 0, 0, 0, 0, 0], "miss_where": {"over": 0, "wide": 0, "saved": 0}, "faced": 0, "stopped": 0},
			"mixups": {},
		},
	}


func load_data() -> void:
	data = default_data()
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			_merge(data, parsed)
	_rebuild_label_map()


func _merge(into: Dictionary, from: Dictionary) -> void:
	for k in from.keys():
		if into.has(k) and into[k] is Dictionary and from[k] is Dictionary:
			_merge(into[k], from[k])
		else:
			into[k] = from[k]


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
	settings_changed.emit()


func _rebuild_label_map() -> void:
	label_map = DEFAULT_LABEL_MAP.duplicate(true)
	for k in data.labels.keys():
		label_map[k] = data.labels[k]


func set_label_binding(label: String, binding: Dictionary) -> void:
	# One physical input can only mean one letter: drop it from any other letter.
	for k in data.labels.keys():
		var b: Dictionary = data.labels[k]
		if k != label and b.t == binding.t and int(b.i) == int(binding.i):
			data.labels.erase(k)
	data.labels[label] = binding
	_rebuild_label_map()


func reset_setup() -> void:
	data.labels = {}
	data.calibrated = false
	_rebuild_label_map()
	save()


func action_label(id: String) -> String:
	for a in ACTIONS:
		if a.id == id:
			return a.label
	return "?"


func action_name(id: String) -> String:
	for a in ACTIONS:
		if a.id == id:
			return a.name
	return id


func prompt(id: String) -> String:
	return "%s (%s)" % [action_name(id).to_upper(), action_label(id)]


# ---------------------------------------------------------------- input

func _pad() -> int:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return -1
	# Prefer the pad Steam hands us (the real one stays silent without Steam).
	for p in pads:
		if Input.get_joy_info(p).has("steam_input_index"):
			return p
	return pads[0]


func binding_down(b: Dictionary) -> bool:
	var p := device
	if p < 0:
		return false
	if b.t == "b":
		return Input.is_joy_button_pressed(p, int(b.i))
	return Input.get_joy_axis(p, int(b.i)) > 0.5


func label_down(label: String) -> bool:
	if fake.get(label, false):
		return true
	if KEYS.has(label) and Input.is_physical_key_pressed(KEYS[label]):
		return true
	if label_map.has(label):
		return binding_down(label_map[label])
	return false


func _action_raw(id: String) -> bool:
	if fake.get(id, false):
		return true
	if KEYS.has(id) and Input.is_physical_key_pressed(KEYS[id]):
		return true
	return label_down(action_label(id))


func _process(_d: float) -> void:
	device = _pad()
	_before = _now.duplicate()
	for a in ACTIONS:
		_now[a.id] = _action_raw(a.id)
		if _now[a.id] and not _before.get(a.id, false):
			_press_time[a.id] = Time.get_ticks_msec()
	for l in ["UP", "DOWN", "LEFT", "RIGHT"]:
		_now[l] = label_down(l)


func down(id: String) -> bool:
	return _now.get(id, false)


func just_pressed(id: String) -> bool:
	return _now.get(id, false) and not _before.get(id, false)


func just_released(id: String) -> bool:
	return _before.get(id, false) and not _now.get(id, false)


## Which of the nine actions went down this frame (for "you pressed the wrong one").
func pressed_actions() -> Array:
	var out := []
	for a in ACTIONS:
		if just_pressed(a.id):
			out.append(a.id)
	return out


func held_seconds(id: String) -> float:
	if not down(id):
		return 0.0
	return (Time.get_ticks_msec() - _press_time.get(id, Time.get_ticks_msec())) / 1000.0


func _stick(ax: int, ay: int, keys: Array, fake_v: Vector2) -> Vector2:
	var v := Vector2.ZERO
	if device >= 0:
		v = Vector2(Input.get_joy_axis(device, ax), Input.get_joy_axis(device, ay))
	var k := Vector2.ZERO
	if Input.is_physical_key_pressed(keys[0]): k.y -= 1
	if Input.is_physical_key_pressed(keys[1]): k.y += 1
	if Input.is_physical_key_pressed(keys[2]): k.x -= 1
	if Input.is_physical_key_pressed(keys[3]): k.x += 1
	if k != Vector2.ZERO:
		v = k.normalized()
	if fake_v != Vector2.ZERO:
		v = fake_v
	if v.length() < 0.18:
		return Vector2.ZERO
	return v.limit_length(1.0)


func left_stick() -> Vector2:
	return _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, [KEY_W, KEY_S, KEY_A, KEY_D], fake_left)


func right_stick() -> Vector2:
	return _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT], fake_right)


## Anything at all pressed on the pad, for the setup screen.
## Returns {"t": "b"/"a", "i": n} or {}.
func any_input() -> Dictionary:
	var p := device
	if p < 0:
		return {}
	for i in range(0, 21):
		if Input.is_joy_button_pressed(p, i):
			return {"t": "b", "i": i}
	for ax in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		if Input.get_joy_axis(p, ax) > 0.6:
			return {"t": "a", "i": ax}
	return {}


func pad_name() -> String:
	if device < 0:
		return ""
	return Input.get_joy_name(device)


func through_steam() -> bool:
	return device >= 0 and Input.get_joy_info(device).has("steam_input_index")


# ---------------------------------------------------------------- stats

func add_mixup(expected: String, got: String) -> void:
	var key := "%s|%s" % [expected, got]
	data.stats.mixups[key] = int(data.stats.mixups.get(key, 0)) + 1


## The actions you most often get wrong, worst first: [[expected, got, count], ...]
func worst_mixups(n: int = 5) -> Array:
	var rows := []
	for k in data.stats.mixups.keys():
		var parts: PackedStringArray = k.split("|")
		rows.append([parts[0], parts[1], int(data.stats.mixups[k])])
	rows.sort_custom(func(a, b): return a[2] > b[2])
	return rows.slice(0, n)


func record_drill(id: String, score: int, detail: Dictionary) -> void:
	var d: Dictionary = data.stats.drills.get(id, {"best": 0, "plays": 0, "history": []})
	d.plays = int(d.plays) + 1
	d.best = max(int(d.best), score)
	var h: Array = d.history
	h.append({"date": Time.get_date_string_from_system(), "score": score, "detail": detail})
	if h.size() > 60:
		h.pop_front()
	data.stats.drills[id] = d
	save()


func record_match(summary: Dictionary) -> void:
	var m: Array = data.stats.matches
	summary["date"] = Time.get_datetime_string_from_system()
	m.append(summary)
	if m.size() > 50:
		m.pop_front()
	save()
