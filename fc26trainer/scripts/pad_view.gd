class_name PadView
extends Control
## A drawing of the Switch 2 Pro Controller that lights up each button,
## trigger and stick as you press it. GL and GR sit on the back, so they are
## drawn as two paddles below the grips, labelled "back".

var show_actions := false   # write the FC 26 action next to each button
var highlight := ""         # a label to pulse (used in learn mode and setup)
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(760, 470)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _lit(label: String) -> bool:
	return Game.label_down(label)


func _col(label: String) -> Color:
	if _lit(label):
		return UI.ACCENT
	if highlight == label and fmod(_t, 0.8) < 0.45:
		return Color("#ffd24a")
	return Color("#2a3a52")


func _action_for(label: String) -> String:
	for a in Game.ACTIONS:
		if a.label == label:
			return a.name
	return ""


func _btn(c: Vector2, r: float, label: String, text: String = "") -> void:
	draw_circle(c, r, _col(label))
	draw_arc(c, r, 0, TAU, 32, Color("#8fa6c4"), 2.0)
	var f := get_theme_default_font()
	var t := text if text != "" else label
	var fs := int(r * 0.95)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string(f, c + Vector2(-w / 2.0, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _tag(at: Vector2, label: String, right_side: bool) -> void:
	if not show_actions:
		return
	var a := _action_for(label)
	if a == "":
		return
	var f := get_theme_default_font()
	var w := f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var p := at + (Vector2(10, 6) if right_side else Vector2(-10 - w, 6))
	draw_string(f, p, a, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffd24a"))


func _draw() -> void:
	var s: float = min(size.x / 760.0, size.y / 470.0)
	draw_set_transform(Vector2((size.x - 760.0 * s) / 2.0, 0), 0, Vector2(s, s))
	var body := Color("#1a2333")
	var edge := Color("#6d86a8")
	# shoulder buttons and triggers (top)
	_shoulder(Rect2(150, 30, 130, 34), "ZL")
	_shoulder(Rect2(480, 30, 130, 34), "ZR")
	_shoulder(Rect2(165, 70, 120, 26), "L")
	_shoulder(Rect2(475, 70, 120, 26), "R")
	_tag(Vector2(150, 46), "ZL", false)
	_tag(Vector2(610, 46), "ZR", true)
	_tag(Vector2(165, 85), "L", false)
	_tag(Vector2(595, 85), "R", true)
	# body: two grips and a middle
	var pts := PackedVector2Array([
		Vector2(180, 100), Vector2(580, 100), Vector2(650, 140), Vector2(690, 260), Vector2(690, 360),
		Vector2(640, 420), Vector2(580, 410), Vector2(520, 320), Vector2(240, 320), Vector2(180, 410),
		Vector2(120, 420), Vector2(70, 360), Vector2(70, 260), Vector2(110, 140)])
	draw_colored_polygon(pts, body)
	pts.append(pts[0])
	draw_polyline(pts, edge, 3.0, true)
	# back paddles GL / GR (drawn under the grips)
	_paddle(Rect2(105, 430, 90, 30), "GL")
	_paddle(Rect2(565, 430, 90, 30), "GR")
	_tag(Vector2(105, 445), "GL", false)
	_tag(Vector2(655, 445), "GR", true)
	# sticks
	_stick(Vector2(215, 185), Game.left_stick(), "LS")
	_stick(Vector2(470, 280), Game.right_stick(), "RS")
	# d-pad
	var d := Vector2(290, 280)
	draw_rect(Rect2(d + Vector2(-14, -48), Vector2(28, 96)), Color("#2a3a52"))
	draw_rect(Rect2(d + Vector2(-48, -14), Vector2(96, 28)), Color("#2a3a52"))
	for k in [["UP", Vector2(0, -32)], ["DOWN", Vector2(0, 32)], ["LEFT", Vector2(-32, 0)], ["RIGHT", Vector2(32, 0)]]:
		draw_circle(d + k[1], 11, UI.ACCENT if _lit(k[0]) else Color("#3c4e6a"))
	# face buttons, Nintendo positions: X top, A right, B bottom, Y left
	var f := Vector2(560, 185)
	_btn(f + Vector2(0, -44), 24, "X")
	_btn(f + Vector2(44, 0), 24, "A")
	_btn(f + Vector2(0, 44), 24, "B")
	_btn(f + Vector2(-44, 0), 24, "Y")
	_tag(f + Vector2(28, -44), "X", true)
	_tag(f + Vector2(72, 0), "A", true)
	_tag(f + Vector2(28, 50), "B", true)
	_tag(f + Vector2(-72, 0), "Y", false)
	# middle: minus, plus, capture, home, C
	_btn(Vector2(320, 135), 14, "-", "−")
	_btn(Vector2(440, 135), 14, "+")
	_btn(Vector2(335, 195), 13, "CAPTURE", "●")
	_btn(Vector2(425, 195), 15, "HOME", "⌂")
	_btn(Vector2(380, 240), 15, "C")
	var fnt := get_theme_default_font()
	draw_string(fnt, Vector2(318, 470), "GL and GR are on the back", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.DIM)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _shoulder(r: Rect2, label: String) -> void:
	draw_rect(r, _col(label))
	draw_rect(r, Color("#8fa6c4"), false, 2.0)
	var f := get_theme_default_font()
	var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(f, r.get_center() + Vector2(-w / 2.0, 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


func _paddle(r: Rect2, label: String) -> void:
	draw_rect(r, _col(label))
	draw_rect(r, Color("#8fa6c4"), false, 2.0)
	var f := get_theme_default_font()
	draw_string(f, r.position + Vector2(10, 22), label + " back", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


func _stick(c: Vector2, v: Vector2, label: String) -> void:
	draw_circle(c, 44, Color("#111827"))
	draw_arc(c, 44, 0, TAU, 40, Color("#8fa6c4"), 2.0)
	var moved := v.length() > 0.2
	draw_circle(c + v * 22.0, 28, UI.ACCENT if (moved or _lit(label)) else Color("#3c4e6a"))
