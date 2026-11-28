class_name UI
extends RefCounted
## Small helpers so every screen looks the same: big clear text,
## dark background, large buttons.

const BG := Color("#0d1726")
const PANEL := Color("#16243a")
const ACCENT := Color("#4be3ff")
const GOOD := Color("#59ff8a")
const BAD := Color("#ff6b6b")
const WARN := Color("#ffb020")
const TEXT := Color("#eef3fa")
const DIM := Color("#9fb0c8")


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 26
	var b := StyleBoxFlat.new()
	b.bg_color = Color("#1d3150")
	b.corner_radius_top_left = 12
	b.corner_radius_top_right = 12
	b.corner_radius_bottom_left = 12
	b.corner_radius_bottom_right = 12
	b.content_margin_left = 24
	b.content_margin_right = 24
	b.content_margin_top = 12
	b.content_margin_bottom = 12
	var f := b.duplicate() as StyleBoxFlat
	f.bg_color = Color("#2b6cb0")
	f.border_color = ACCENT
	f.border_width_left = 4
	f.border_width_right = 4
	f.border_width_top = 4
	f.border_width_bottom = 4
	var h := b.duplicate() as StyleBoxFlat
	h.bg_color = Color("#25406a")
	t.set_stylebox("normal", "Button", b)
	t.set_stylebox("hover", "Button", h)
	t.set_stylebox("focus", "Button", f)
	t.set_stylebox("pressed", "Button", f)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_color", "Label", TEXT)
	t.set_font_size("font_size", "Button", 28)
	return t


static func screen(parent: Node) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = theme()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	parent.add_child(root)
	return root


static func label(parent: Node, text: String, size: int = 26, col: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, cb: Callable, min_w: float = 520.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 66)
	b.pressed.connect(func():
		Sfx.play("beep", 1.2, -8.0)
		cb.call())
	parent.add_child(b)
	return b


static func column(parent: Node, x: float, y: float, sep: int = 14) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = Vector2(x, y)
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v


static func centre_column(parent: Control, y: float, width: float = 620.0, sep: int = 14) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.offset_left = -width / 2.0
	v.offset_right = width / 2.0
	v.offset_top = y
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v


static func panel(parent: Node, rect: Rect2, col: Color = PANEL) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.corner_radius_top_left = 14
	s.corner_radius_top_right = 14
	s.corner_radius_bottom_left = 14
	s.corner_radius_bottom_right = 14
	p.add_theme_stylebox_override("panel", s)
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


static func title(parent: Control, text: String, sub: String = "") -> void:
	var t := label(parent, text, 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = 36
	if sub != "":
		var s := label(parent, sub, 26, DIM, HORIZONTAL_ALIGNMENT_CENTER)
		s.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		s.offset_top = 108
		s.offset_left = 120
		s.offset_right = -120


static func footer(parent: Control, text: String) -> void:
	var f := label(parent, text, 22, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	f.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	f.offset_top = -56
	f.offset_bottom = -20
