extends Node
## Screens and menus. Everything is driven with the controller:
## A (your PASS button) chooses, B (your LOB button) goes back,
## the left stick or d-pad moves between options.

var screen: Control
var world: Node = null
var hud: CanvasLayer = null
var _hud_refs := {}
var _nav_cool := 0.0
var _back_cb: Callable = Callable()
var _pause_layer: CanvasLayer = null


func _ready() -> void:
	get_tree().root.title = "FC26 Trainer"
	for act in ["ui_accept", "ui_cancel", "ui_select"]:
		for ev in InputMap.action_get_events(act):
			if ev is InputEventJoypadButton:
				InputMap.action_erase_event(act, ev)
	if SteamLaunch.try_handover():
		get_tree().quit()
		return
	await get_tree().process_frame
	_boot()


func _boot() -> void:
	if not Game.data.calibrated:
		show_setup(true)
	else:
		show_menu()


# ------------------------------------------------------------ navigation

func _clear() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
	if world:
		if world.has_method("quit_now"):
			world.quit_now()
		world.queue_free()
		world = null
	if hud:
		hud.queue_free()
		hud = null
	if screen:
		screen.queue_free()
		screen = null
	_back_cb = Callable()
	_setup_steps = []
	_quiz = {}
	_rt = {}
	Sfx.crowd(false)


func _process(delta: float) -> void:
	_nav_cool -= delta
	var focus := get_viewport().gui_get_focus_owner()
	var s := Game.left_stick()
	var dy := 0
	if Game.just_pressed("UP") or (s.y < -0.6 and _nav_cool <= 0.0):
		dy = -1
	elif Game.just_pressed("DOWN") or (s.y > 0.6 and _nav_cool <= 0.0):
		dy = 1
	var menu_open := (screen != null and world == null) or _pause_layer != null
	if menu_open and dy != 0 and focus:
		var nxt := focus.find_prev_valid_focus() if dy < 0 else focus.find_next_valid_focus()
		if nxt:
			nxt.grab_focus()
			Sfx.play("beep", 1.6, -16.0)
		_nav_cool = 0.22
	if abs(s.y) < 0.3 and not Game.down("UP") and not Game.down("DOWN"):
		_nav_cool = min(_nav_cool, 0.0)
	if menu_open:
		if Game.just_pressed("pass") and focus is Button:
			(focus as Button).emit_signal("pressed")
		elif Game.just_pressed("lob") and _back_cb.is_valid():
			_back_cb.call()
	if world and Game.just_pressed("pause") and world.get("state") != "done":
		_toggle_pause()
	if hud:
		_update_hud()
	_quiz_tick(delta)
	_rt_tick(delta)


func _focus_first(c: Node) -> void:
	for ch in c.get_children():
		if ch is Button:
			ch.grab_focus()
			return
		_focus_first(ch)
		var f := get_viewport().gui_get_focus_owner()
		if f:
			return


# ------------------------------------------------------------ main menu

func show_menu() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "FC26 TRAINER", "Practise FC 26 controls on your Switch 2 Pro Controller. Your game time stays for real matches.")
	var col := UI.centre_column(screen, 170, 640, 12)
	UI.button(col, "Tournaments", show_tournaments)
	UI.button(col, "Play a match", func(): show_match_options(false))
	UI.button(col, "Practice match  (pause, slow motion, hints)", func(): show_match_options(true))
	UI.button(col, "Training ground  (skill drills)", show_drills)
	UI.button(col, "Penalties", show_penalties)
	UI.button(col, "Learn the buttons", show_learn)
	UI.button(col, "Reaction speed test", show_reaction_menu)
	UI.button(col, "My stats", show_stats)
	UI.button(col, "Controller setup", func(): show_setup(false))
	UI.button(col, "Sound: " + ("OFF" if Game.data.muted else "ON"), func():
		Game.data.muted = not Game.data.muted
		Game.save()
		show_menu())
	UI.button(col, "Quit", func(): get_tree().quit())
	var status := "Controller: " + (Game.pad_name() if Game.device >= 0 else "not found. Plug it in by USB C.")
	if Game.device >= 0 and not Game.through_steam():
		status += "   (not through Steam: start FC26 Trainer from your Steam library)"
	UI.footer(screen, status + "     A choose   B back")
	_focus_first(col)


# ------------------------------------------------------------ controller setup

var _setup_steps := []
var _setup_i := 0
var _setup_wait := 0.0
var _setup_label: Label
var _setup_info: Label
var _setup_pad: PadView
var _setup_first := false
var _setup_waiting_release := false


func show_setup(first_time: bool) -> void:
	_clear()
	_setup_first = first_time
	screen = UI.screen(self)
	UI.title(screen, "CONTROLLER SETUP", "Plug the Switch 2 Pro Controller into the laptop with the USB C cable. Steam must be running.")
	_setup_pad = PadView.new()
	_setup_pad.position = Vector2(60, 170)
	_setup_pad.size = Vector2(760, 470)
	_setup_pad.show_actions = Game.data.calibrated
	screen.add_child(_setup_pad)
	var right := UI.column(screen, 860, 190, 16)
	_setup_label = UI.label(right, "", 34, Color.WHITE)
	_setup_label.custom_minimum_size = Vector2(680, 0)
	_setup_info = UI.label(right, "", 24, UI.DIM)
	_setup_info.custom_minimum_size = Vector2(680, 0)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	right.add_child(buttons)
	UI.button(buttons, "Redo setup", func(): _start_calibration(), 300)
	UI.button(buttons, "Done", func(): show_menu(), 200)
	_back_cb = func():
		if Game.data.calibrated:
			show_menu()
	if first_time or not Game.data.calibrated:
		_start_calibration()
	else:
		_setup_steps = []
		_setup_label.text = "Press anything: it lights up on the picture."
		_setup_info.text = _setup_summary()
		_focus_first(buttons)


func _setup_summary() -> String:
	var t := "Your FC 26 buttons (Classic):\n"
	for a in Game.ACTIONS:
		t += "  %s  =  %s\n" % [a.label, a.name]
	t += "\nGL, GR and C do nothing in FC 26 unless you map them in Steam. If you do, run setup again so the trainer knows."
	if not Game.through_steam() and Game.device >= 0:
		t += "\n\nThis controller is not coming through Steam, so presses may not register. Start FC26 Trainer from your Steam library."
	if Game.device < 0:
		t += "\n\nNo controller found. Plug it in by USB C and make sure Steam is open."
	return t


func _start_calibration() -> void:
	_setup_steps = []
	for a in Game.ACTIONS:
		_setup_steps.append({"label": a.label, "text": "Press the button you use for %s in FC 26" % a.name.to_upper(), "hint": "On Classic controls that is %s." % a.label, "skip": false})
	for e in Game.EXTRA_BUTTONS:
		_setup_steps.append({"label": e.label, "text": "Press %s" % e.name, "hint": "If nothing lights up after 6 seconds it is skipped (Steam may not pass it on unless you map it).", "skip": true})
	for l in [["UP", "d-pad UP"], ["DOWN", "d-pad DOWN"], ["LEFT", "d-pad LEFT"]]:
		_setup_steps.append({"label": l[0], "text": "Press %s" % l[1], "hint": "Used to change camera, slow motion and hints during play.", "skip": true})
	_setup_i = 0
	_setup_wait = 0.0
	_setup_waiting_release = true
	Game.data.labels = {}
	Game._rebuild_label_map()
	_setup_pad.show_actions = false
	var f := get_viewport().gui_get_focus_owner()
	if f:
		f.release_focus()
	_show_step()


func _show_step() -> void:
	if _setup_i >= _setup_steps.size():
		Game.data.calibrated = true
		Game.save()
		_setup_pad.show_actions = true
		_setup_pad.highlight = ""
		_setup_steps = []
		_setup_label.text = "All set. Press anything to check it lights up."
		_setup_info.text = _setup_summary()
		Sfx.play("whistle", 1.0, -6.0)
		_focus_first(screen)
		return
	var st: Dictionary = _setup_steps[_setup_i]
	_setup_label.text = "%d of %d:  %s" % [_setup_i + 1, _setup_steps.size(), st.text]
	_setup_info.text = st.hint + "\n\nKeyboard: Space skips a step."
	_setup_pad.highlight = st.label
	_setup_wait = 0.0


func _physics_process(delta: float) -> void:
	if _setup_steps.is_empty() or screen == null:
		return
	_setup_wait += delta
	var inp := Game.any_input()
	if _setup_waiting_release:
		if inp.is_empty():
			_setup_waiting_release = false
		return
	var st: Dictionary = _setup_steps[_setup_i]
	if not inp.is_empty():
		Game.set_label_binding(st.label, inp)
		Sfx.play("beep")
		_setup_i += 1
		_setup_waiting_release = true
		_show_step()
	elif Input.is_physical_key_pressed(KEY_SPACE) or (st.skip and _setup_wait > 6.0):
		_setup_i += 1
		_setup_waiting_release = true
		_show_step()


# ------------------------------------------------------------ match

func show_match_options(practice: bool) -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "PRACTICE MATCH" if practice else "MATCH", "Pick the two nations and the options, then Kick off. Squads are made up; nations and kit colours are real.")
	var col := UI.centre_column(screen, 170, 640, 10)
	UI.button(col, "Your nation:  " + Nations.DATA[Game.data.my_nation][0], func():
		show_nation_picker("YOUR NATION", Nations.all_codes_by_rank(), func(c):
			Game.data.my_nation = c
			Game.save()
			show_match_options(practice), func(): show_match_options(practice)))
	UI.button(col, "Opponent:  " + Nations.DATA[Game.data.opp_nation][0], func():
		show_nation_picker("OPPONENT", Nations.all_codes_by_rank(), func(c):
			Game.data.opp_nation = c
			Game.save()
			show_match_options(practice), func(): show_match_options(practice)))
	var sizes := [3, 5, 7]
	var mins := [2, 4, 6, 10]
	var diffs := ["Easy", "Medium", "Hard"]
	var cams := {"broadcast": "Broadcast", "top": "Top down", "first": "First person"}
	var cam_keys := ["broadcast", "top", "first"]
	var b1 := UI.button(col, "", func(): pass)
	var b2 := UI.button(col, "", func(): pass)
	var b3 := UI.button(col, "", func(): pass)
	var b4 := UI.button(col, "", func(): pass)
	var refresh := func():
		b1.text = "Team size:  %d a side" % Game.data.team_size
		b2.text = "Match length:  %d minutes" % Game.data.match_minutes
		b3.text = "Difficulty:  %s" % diffs[int(Game.data.difficulty)]
		b4.text = "Camera:  %s" % cams[Game.data.camera]
	b1.pressed.connect(func():
		Game.data.team_size = sizes[(sizes.find(int(Game.data.team_size)) + 1) % sizes.size()]
		refresh.call())
	b2.pressed.connect(func():
		Game.data.match_minutes = mins[(mins.find(int(Game.data.match_minutes)) + 1) % mins.size()]
		refresh.call())
	b3.pressed.connect(func():
		Game.data.difficulty = (int(Game.data.difficulty) + 1) % 3
		refresh.call())
	b4.pressed.connect(func():
		Game.data.camera = cam_keys[(cam_keys.find(Game.data.camera) + 1) % 3]
		refresh.call())
	refresh.call()
	UI.button(col, "KICK OFF", func():
		Game.save()
		start_match(practice))
	UI.button(col, "Back", show_menu)
	UI.footer(screen, "During play:  + pause    d-pad UP camera    d-pad LEFT hints" + ("    d-pad DOWN slow motion" if practice else ""))
	_back_cb = show_menu
	_focus_first(col)


func _teams_for(me: String, opp: String) -> Array:
	var a = Nations.team_cfg(me)
	var b = Nations.team_cfg(opp)
	if Nations.clash(a.shirt, b.shirt):
		b = Nations.team_cfg(opp, true)
		if Nations.clash(a.shirt, b.shirt):
			a = Nations.team_cfg(me, true)
	return [a, b]


func _difficulty_vs(me: String, opp: String) -> float:
	var gap: float = Nations.DATA[opp][1] - Nations.DATA[me][1]
	return clamp(float(Game.data.difficulty) + gap / 150.0, 0.0, 2.5)


func start_match(practice: bool, me: String = "", opp: String = "", tourn: bool = false) -> void:
	_clear()
	if me == "":
		me = Game.data.my_nation
		opp = Game.data.opp_nation
		if me == opp:
			opp = "ESP" if me != "ESP" else "ARG"
	var f := Footy.new()
	world = f
	add_child(f)
	f.start({"practice": practice, "team_size": int(Game.data.team_size), "minutes": int(Game.data.match_minutes),
		"difficulty": _difficulty_vs(me, opp), "camera": Game.data.camera, "hints": bool(Game.data.hints),
		"teams": _teams_for(me, opp), "tournament": tourn})
	f.finished.connect(_on_finished)
	_build_footy_hud(f)


func start_drill(id: String) -> void:
	_clear()
	var f := Footy.new()
	world = f
	add_child(f)
	f.start({"drill": id, "difficulty": int(Game.data.difficulty), "camera": "broadcast", "hints": true})
	f.finished.connect(_on_finished)
	_build_footy_hud(f)


func _build_footy_hud(f: Footy) -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme()
	hud.add_child(root)
	var top := UI.panel(root, Rect2(20, 16, 560, 64), Color(0.05, 0.09, 0.15, 0.85))
	var sc := UI.label(top, "", 34, Color.WHITE)
	sc.autowrap_mode = TextServer.AUTOWRAP_OFF
	sc.position = Vector2(18, 10)
	var big := UI.label(root, "", 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	big.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	big.offset_top = 150
	big.add_theme_color_override("font_outline_color", Color.BLACK)
	big.add_theme_constant_override("outline_size", 10)
	var msg := UI.label(root, "", 30, Color("#ffd24a"), HORIZONTAL_ALIGNMENT_CENTER)
	msg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	msg.offset_top = 92
	msg.add_theme_color_override("font_outline_color", Color.BLACK)
	msg.add_theme_constant_override("outline_size", 8)
	var hint := UI.label(root, "", 30, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -150
	hint.offset_bottom = -110
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 8)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0, 0, 0, 0.6)
	bar_bg.size = Vector2(320, 26)
	root.add_child(bar_bg)
	var bar := ColorRect.new()
	bar.color = UI.GOOD
	bar.size = Vector2(0, 20)
	bar.position = Vector2(3, 3)
	bar_bg.add_child(bar)
	var bar_lbl := UI.label(bar_bg, "", 20, Color.WHITE)
	bar_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	bar_lbl.position = Vector2(0, -30)
	var keys := UI.label(root, "", 20, Color(1, 1, 1, 0.85))
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	keys.offset_top = -100
	keys.offset_left = 20
	keys.offset_right = 1500
	keys.add_theme_color_override("font_outline_color", Color.BLACK)
	keys.add_theme_constant_override("outline_size", 6)
	_hud_refs = {"kind": "footy", "f": f, "sc": sc, "big": big, "msg": msg, "hint": hint, "bar_bg": bar_bg, "bar": bar, "bar_lbl": bar_lbl, "keys": keys}


func _update_hud() -> void:
	if _hud_refs.get("kind", "") == "footy":
		var f: Footy = _hud_refs.f
		if not is_instance_valid(f):
			return
		var i := f.hud_info()
		var r := _hud_refs
		if f.drill != "":
			var d: Dictionary = i.drill
			r.sc.text = "%s   %d/%d   Score %d" % [Footy.DRILLS[f.drill].name, d.get("round", 0), d.get("rounds", 0), d.get("score", 0)]
			r.msg.text = str(d.get("msg", ""))
		else:
			var left: float = max(0.0, i.duration - i.clock)
			r.sc.text = "%s  %d - %d  %s     %d:%02d" % [f.team_cfgs[0].code, i.score[0], i.score[1], f.team_cfgs[1].code, int(left) / 60, int(left) % 60]
			r.msg.text = ""
		r.big.text = i.flash
		r.big.add_theme_color_override("font_color", i.flash_col)
		r.hint.text = ("Hint: " + Game.prompt(i.hint)) if i.hint != "" else ""
		var vp := get_viewport().get_visible_rect().size
		r.bar_bg.position = Vector2(vp.x / 2.0 - 160, vp.y - 70)
		r.bar_bg.visible = i.charge > 0.0
		r.bar.size.x = 314.0 * i.charge
		r.bar.color = UI.GOOD if i.charge < 0.8 else UI.WARN
		r.bar_lbl.text = "Power  (%s)" % Game.action_name(i.charge_id)
		if i.defending:
			r.keys.text = "DEFENDING   ZL jockey   B tackle   X slide   A contain (hold)   R teammate contain   L switch"
		elif i.has_ball:
			r.keys.text = "ATTACKING   A pass   B lob/cross   Y through   X shoot (tap twice: low driven)   R + X finesse   ZR sprint"
		else:
			r.keys.text = "A pass   B lob   Y through   X shoot   ZR sprint   L switch player"
		r.keys.text += "      + pause"
	elif _hud_refs.get("kind", "") == "pen":
		_update_pen_hud()


func _toggle_pause() -> void:
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
		if world.has_method("set_paused"):
			world.set_paused(false)
		get_tree().paused = false
		_back_cb = Callable()
		return
	if world.has_method("set_paused"):
		world.set_paused(true)
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 10
	add_child(_pause_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme()
	_pause_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	UI.title(root, "PAUSED")
	var col := UI.centre_column(root, 200, 560, 12)
	UI.button(col, "Resume", _toggle_pause)
	if world is Footy:
		var f: Footy = world
		UI.button(col, "Change camera (now %s)" % f.cam_mode, func():
			var order := ["broadcast", "top", "first"]
			f.cam_mode = order[(order.find(f.cam_mode) + 1) % 3]
			if f.user:
				f.user.set_head_visible(f.cam_mode != "first")
			_toggle_pause())
		if f.practice:
			UI.button(col, "Slow motion: " + ("ON" if f.slowmo else "OFF"), func():
				f.slowmo = not f.slowmo
				Engine.time_scale = 0.45 if f.slowmo else 1.0
				_toggle_pause())
			UI.button(col, "Button hints: " + ("ON" if f.hints_on else "OFF"), func():
				f.hints_on = not f.hints_on
				_toggle_pause())
	UI.button(col, "Sound: " + ("OFF" if Game.data.muted else "ON"), func():
		Game.data.muted = not Game.data.muted
		Game.save()
		_toggle_pause())
	UI.button(col, "Quit to menu", show_menu)
	_back_cb = _toggle_pause
	_focus_first(col)


func _on_finished(res: Dictionary) -> void:
	await get_tree().create_timer(1.5).timeout
	if res.get("tournament", false) and res.get("type", "") != "penalties":
		_record_tournament_result(res)
	if res.get("type", "") == "penalties" and _ko_pending:
		_ko_pending = false
		_record_shootout(res)
		return
	show_results(res)


func show_results(res: Dictionary) -> void:
	_clear()
	screen = UI.screen(self)
	var col := UI.centre_column(screen, 150, 900, 10)
	var again := Callable()
	match res.get("type", ""):
		"match", "practice match":
			var s: Array = res.score
			var nm: Array = res.get("names", ["You", "Them"])
			UI.title(screen, "FULL TIME", "%s %d - %d %s" % [nm[0], s[0], s[1], nm[1]])
			var pct := int(round(100.0 * res.passes_done / res.passes)) if int(res.passes) > 0 else 0
			UI.label(col, "Passes completed:  %d of %d  (%d%%)" % [res.passes_done, res.passes, pct], 30)
			UI.label(col, "Shots:  %d      On target:  %d      Goals:  %d" % [res.shots, res.on_target, res.goals], 30)
			UI.label(col, "Tackles won:  %d of %d      Possession:  %d%%" % [res.tackles_won, res.tackles, res.possession], 30)
			UI.label(col, "Buttons you mixed up:", 30, UI.WARN)
			UI.label(col, _mixup_text(res.mixups), 26, UI.DIM)
			var practice: bool = res.type == "practice match"
			if res.get("tournament", false):
				again = Callable()
				UI.button(col, "Continue the tournament", _after_tournament_match, 900)
			else:
				again = func(): start_match(practice)
		"drill":
			UI.title(screen, res.name.to_upper(), "Score %d     Successful %d of %d     Wrong buttons %d" % [res.score, res.made, res.rounds, res.wrong])
			var best: int = Game.data.stats.drills.get(res.drill, {}).get("best", 0)
			UI.label(col, "Your best in this drill: %d" % best, 30)
			UI.label(col, "Buttons you mixed up:", 30, UI.WARN)
			UI.label(col, _mixup_text(res.mixups), 26, UI.DIM)
			var id: String = res.drill
			again = func(): start_drill(id)
		"penalties":
			if res.mode == "practice":
				UI.title(screen, "PENALTY PRACTICE", "Total %d points from 10 kicks" % res.score)
				var scored := 0
				for k in res.log:
					if k.scored:
						scored += 1
				UI.label(col, "Scored %d of %d" % [scored, res.log.size()], 30)
				again = func(): start_penalties("practice")
			else:
				var won: bool = res.you > res.cpu
				UI.title(screen, "YOU WIN THE SHOOTOUT" if won else "SHOOTOUT LOST", "You %d - %d them" % [res.you, res.cpu])
				again = func(): start_penalties("shootout")
			var st: Dictionary = Game.data.stats.penalties
			UI.label(col, _pen_stats_text(st), 26, UI.DIM)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	if again.is_valid():
		UI.button(row, "Go again", again, 300)
	UI.button(row, "Menu", show_menu, 300)
	_back_cb = show_menu
	_focus_first(row)


func _mixup_text(m: Dictionary) -> String:
	if m.is_empty():
		return "None. Nice."
	var rows := []
	for k in m.keys():
		var p: PackedStringArray = k.split("|")
		rows.append([p[0], p[1], int(m[k])])
	rows.sort_custom(func(a, b): return a[2] > b[2])
	var t := ""
	for r in rows.slice(0, 5):
		t += "Needed %s, pressed %s:  %d times\n" % [Game.prompt(r[0]), Game.prompt(r[1]), r[2]]
	return t


# ------------------------------------------------------------ drills

func show_drills() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "TRAINING GROUND", "Short skill games on a full size pitch. Each one is scored and saved.")
	var col := UI.centre_column(screen, 180, 900, 12)
	for id in Footy.DRILLS.keys():
		var d: Dictionary = Footy.DRILLS[id]
		var best: int = Game.data.stats.drills.get(id, {}).get("best", 0)
		var drill_id: String = id
		UI.button(col, "%s     (best %d)" % [d.name, best], func(): _drill_intro(drill_id), 900)
	UI.button(col, "Back", show_menu, 900)
	_back_cb = show_menu
	_focus_first(col)


func _drill_intro(id: String) -> void:
	_clear()
	screen = UI.screen(self)
	var d: Dictionary = Footy.DRILLS[id]
	UI.title(screen, d.name.to_upper())
	var col := UI.centre_column(screen, 170, 900, 18)
	UI.label(col, d.about, 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(col, "%d attempts. Wrong buttons are counted and you will get more practice on them." % d.rounds, 26, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var pad := PadView.new()
	pad.show_actions = true
	pad.custom_minimum_size = Vector2(760, 470)
	col.add_child(pad)
	UI.button(col, "Start", func(): start_drill(id), 900)
	UI.button(col, "Back", show_drills, 900)
	_back_cb = show_drills
	_focus_first(col)


# ------------------------------------------------------------ penalties

func show_penalties() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "PENALTIES", "Aim with the LEFT STICK, hold SHOOT (X) for power, release. In goal, dive with the RIGHT STICK.")
	var col := UI.centre_column(screen, 200, 760, 14)
	UI.button(col, "Practice: 10 kicks at a target", func(): start_penalties("practice"), 760)
	UI.button(col, "Shootout against the computer", func(): start_penalties("shootout"), 760)
	UI.button(col, "Back", show_menu, 760)
	UI.label(col, _pen_stats_text(Game.data.stats.penalties), 24, UI.DIM)
	UI.label(col, "Note: the pulsing timing ring is this trainer's helper. EA's own page does not confirm a penalty timing mechanic for FC 26, so check Button Help in game.", 20, UI.WARN)
	_back_cb = show_menu
	_focus_first(col)


func _pen_stats_text(st: Dictionary) -> String:
	var taken := int(st.taken)
	var rate := int(round(100.0 * int(st.scored) / taken)) if taken > 0 else 0
	var g: Array = st.grid
	var t := "Taken %d, scored %d (%d%%). Saved %d, over %d, wide %d.\n" % [taken, st.scored, rate, st.saved, st.miss_where.get("over", 0), st.miss_where.get("wide", 0)]
	t += "Where you aim (top row is high):\n"
	for row in [2, 1, 0]:
		t += "      %3d   %3d   %3d\n" % [g[row * 3], g[row * 3 + 1], g[row * 3 + 2]]
	t += "In goal: faced %d, stopped %d." % [st.faced, st.stopped]
	return t


func start_penalties(mode: String, teams: Array = []) -> void:
	_clear()
	var p := Penalty.new()
	world = p
	add_child(p)
	if teams.is_empty():
		teams = _teams_for(Game.data.my_nation, Game.data.opp_nation if Game.data.opp_nation != Game.data.my_nation else "ESP")
	p.start(mode, int(Game.data.difficulty), teams)
	p.finished.connect(_on_finished)
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	var draw := Control.new()
	draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(draw)
	draw.draw.connect(func(): _draw_pen(draw, p))
	var top := UI.label(root, "", 32, Color.WHITE)
	top.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.position = Vector2(30, 20)
	top.add_theme_color_override("font_outline_color", Color.BLACK)
	top.add_theme_constant_override("outline_size", 8)
	var msg := UI.label(root, "", 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	msg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	msg.offset_top = 90
	msg.add_theme_color_override("font_outline_color", Color.BLACK)
	msg.add_theme_constant_override("outline_size", 10)
	var help := UI.label(root, "", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -70
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 6)
	_hud_refs = {"kind": "pen", "p": p, "top": top, "msg": msg, "help": help, "draw": draw}


func _update_pen_hud() -> void:
	var p: Penalty = _hud_refs.p
	if not is_instance_valid(p):
		return
	var i := p.hud_info()
	if i.mode == "practice":
		_hud_refs.top.text = "Penalty practice   kick %d of %d   points %d" % [i.kick, i.total, i.points]
	else:
		var marks := ""
		for side in 2:
			marks += ["You:  ", "\nCPU:  "][side]
			for m in i.results[side]:
				marks += "● " if m else "○ "
		_hud_refs.top.text = marks
	_hud_refs.msg.text = i.msg
	_hud_refs.msg.add_theme_color_override("font_color", p.last_msg_col)
	if i.user_turn:
		_hud_refs.help.text = "LEFT STICK aim   hold %s for power, release when the ring is small" % Game.prompt("shoot")
	else:
		_hud_refs.help.text = "YOU ARE IN GOAL: flick the RIGHT STICK left or right to dive (up to stay central). Dive too early and he may go the other way."
	_hud_refs.draw.queue_redraw()


func _draw_pen(c: Control, p: Penalty) -> void:
	if not is_instance_valid(p) or p.cam == null:
		return
	var i := p.hud_info()
	if i.phase != "aim":
		return
	if i.mode == "practice":
		var tp := p.goal_to_screen(i.target)
		c.draw_circle(tp, 26, Color(1, 0.82, 0.29, 0.35))
		c.draw_arc(tp, 26, 0, TAU, 32, Color("#ffd24a"), 4)
	var ap := p.goal_to_screen(i.aim)
	var rr: float = 14.0 + abs(i.ring - 0.5) * 2.0 * 40.0
	var good: bool = abs(i.ring - 0.5) < 0.12
	c.draw_arc(ap, rr, 0, TAU, 40, UI.GOOD if good else Color.WHITE, 3)
	c.draw_line(ap + Vector2(-10, 0), ap + Vector2(10, 0), Color.WHITE, 3)
	c.draw_line(ap + Vector2(0, -10), ap + Vector2(0, 10), Color.WHITE, 3)
	if i.charging or i.power > 0.0:
		var vp := c.size
		var r := Rect2(vp.x / 2.0 - 160, vp.y - 130, 320, 26)
		c.draw_rect(r, Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(314.0 * i.power, 20)), UI.GOOD if i.power < 0.8 else UI.WARN)
		c.draw_string(c.get_theme_default_font(), r.position + Vector2(0, -8), "Power", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


# ------------------------------------------------------------ learn the buttons

func show_learn() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "LEARN THE BUTTONS", "FC 26 Classic controls on your controller. EA does not publish a full list, so check Button Help in game for anything marked (unofficial).")
	var pad := PadView.new()
	pad.position = Vector2(40, 170)
	pad.size = Vector2(760, 470)
	pad.show_actions = true
	screen.add_child(pad)
	var col := UI.column(screen, 860, 180, 12)
	var att := "ATTACKING\n"
	for a in Game.ACTIONS:
		att += "  %s   %s\n" % [a.label, a.name]
	att += "  X X (double tap)   Low driven shot\n  R + X   Finesse shot\n  L + X   Chip shot (unofficial)"
	var dfd := "DEFENDING\n"
	for a in Game.ACTIONS:
		dfd += "  %s   %s\n" % [a.label, a.def]
	var info := UI.label(col, att, 24, Color.WHITE)
	info.custom_minimum_size = Vector2(640, 0)
	var showing := ["att"]
	UI.button(col, "Show defending", func():
		showing[0] = "def" if showing[0] == "att" else "att"
		info.text = dfd if showing[0] == "def" else att, 640)
	UI.button(col, "Learn mode: one action at a time", func(): show_quiz(false), 640)
	UI.button(col, "Quiz: gets faster as you improve", func(): show_quiz(true), 640)
	UI.button(col, "Back", show_menu, 640)
	_back_cb = show_menu
	_focus_first(col)


var _quiz := {}


func show_quiz(timed: bool) -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "QUIZ" if timed else "LEARN MODE", "Press the button for the action shown." + (" Each right answer makes the next one quicker." if timed else " Take your time."))
	var pad := PadView.new()
	pad.position = Vector2(40, 200)
	pad.size = Vector2(760, 470)
	pad.show_actions = not timed
	screen.add_child(pad)
	var col := UI.column(screen, 860, 220, 18)
	var q := UI.label(col, "", 48, Color.WHITE)
	q.custom_minimum_size = Vector2(660, 0)
	var fb := UI.label(col, "", 30, UI.DIM)
	fb.custom_minimum_size = Vector2(660, 0)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(600, 18)
	bar.color = UI.ACCENT
	col.add_child(bar)
	_quiz = {"timed": timed, "q": q, "fb": fb, "bar": bar, "pad": pad, "n": 0, "total": 20 if timed else 12,
		"right": 0, "wrong": 0, "limit": 3.0, "t": 0.0, "cur": "", "wait": 0.6, "defend": false}
	UI.footer(screen, "Press + to stop")
	_quiz_next()


func _quiz_pick() -> Dictionary:
	# weighted towards the actions you keep getting wrong
	var pool := []
	for a in Game.ACTIONS:
		if a.id == "pause":
			continue
		var w := 1
		for m in Game.worst_mixups(10):
			if m[0] == a.id:
				w += m[2]
		for k in w:
			pool.append(a)
	var a: Dictionary = pool[randi() % pool.size()]
	var defend := randf() < 0.35
	return {"a": a, "defend": defend}


func _quiz_next() -> void:
	if _quiz.n >= _quiz.total:
		_quiz_done()
		return
	_quiz.n += 1
	var pick := _quiz_pick()
	var a: Dictionary = pick.a
	_quiz.cur = a.id
	_quiz.defend = pick.defend
	var text: String = a.def if pick.defend else a.name
	_quiz.q.text = "%d/%d\n%s\n%s" % [_quiz.n, _quiz.total, "DEFENDING" if pick.defend else "ATTACKING", text.to_upper()]
	_quiz.pad.highlight = "" if _quiz.timed else a.label
	_quiz.t = 0.0
	_quiz.wait = 0.4


func _quiz_done() -> void:
	var timed: bool = _quiz.timed
	var right: int = _quiz.right
	var wrong: int = _quiz.wrong
	Game.record_drill("quiz" if timed else "learn", right, {"right": right, "wrong": wrong})
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "QUIZ DONE" if timed else "LEARN MODE DONE", "Right %d, wrong %d." % [right, wrong])
	var col := UI.centre_column(screen, 200, 900, 12)
	UI.label(col, "Buttons you mix up most (all time):", 30, UI.WARN)
	var t := ""
	for m in Game.worst_mixups(6):
		t += "Needed %s, pressed %s:  %d times\n" % [Game.prompt(m[0]), Game.prompt(m[1]), m[2]]
	UI.label(col, t if t != "" else "None yet.", 26, UI.DIM)
	UI.button(col, "Again", func(): show_quiz(timed), 900)
	UI.button(col, "Back", show_learn, 900)
	_back_cb = show_learn
	_focus_first(col)


func _quiz_tick(delta: float) -> void:
	if _quiz.is_empty() or not is_instance_valid(_quiz.get("q")):
		return
	if Game.just_pressed("pause"):
		_quiz = {}
		show_learn()
		return
	if _quiz.wait > 0.0:
		_quiz.wait -= delta
		return
	_quiz.t += delta
	if _quiz.timed:
		_quiz.bar.custom_minimum_size.x = 600.0 * max(0.0, 1.0 - _quiz.t / _quiz.limit)
		if _quiz.t > _quiz.limit:
			_quiz.wrong += 1
			_quiz.fb.text = "Too slow: it was %s" % Game.action_label(_quiz.cur)
			_quiz.fb.add_theme_color_override("font_color", UI.BAD)
			_quiz.limit = min(3.0, _quiz.limit + 0.25)
			Sfx.play("buzz")
			_quiz_next()
			return
	var pressed := Game.pressed_actions()
	if pressed.is_empty():
		return
	var got: String = pressed[0]
	if got == _quiz.cur:
		_quiz.right += 1
		_quiz.fb.text = "Right! %.2f s" % _quiz.t
		_quiz.fb.add_theme_color_override("font_color", UI.GOOD)
		_quiz.limit = max(0.8, _quiz.limit - 0.15)
		Sfx.play("beep")
		_quiz_next()
	else:
		_quiz.wrong += 1
		Game.add_mixup(_quiz.cur, got)
		Game.save()
		_quiz.fb.text = "That was %s. You needed %s." % [Game.prompt(got), Game.action_label(_quiz.cur)]
		_quiz.fb.add_theme_color_override("font_color", UI.BAD)
		Sfx.play("buzz")
		if _quiz.timed:
			_quiz.limit = min(3.0, _quiz.limit + 0.25)
			_quiz_next()


# ------------------------------------------------------------ reaction test

var _rt := {}
const SITUATIONS := [
	{"text": "Defender closing in, teammate free beside you", "id": "pass"},
	{"text": "One on one with the keeper, 14 m out", "id": "shoot"},
	{"text": "Your striker is sprinting in behind their defence", "id": "through"},
	{"text": "You are on the wing, striker in the box", "id": "lob"},
	{"text": "Open grass ahead, nobody near you", "id": "sprint"},
	{"text": "Their winger is running at you", "id": "jockey"},
	{"text": "The ball is on the other side of the pitch", "id": "switch"},
	{"text": "Edge of the box, curl it into the far corner", "id": "finesse"},
]


func show_reaction_menu() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "REACTION SPEED TEST", "Wait for the cue, then press the right button as fast as you can. Early and wrong presses are counted separately.")
	var col := UI.centre_column(screen, 210, 760, 12)
	UI.button(col, "Easy: A, B, X, Y only, slow cues", func(): _start_rt("easy"), 760)
	UI.button(col, "Medium: all actions", func(): _start_rt("medium"), 760)
	UI.button(col, "Hard: all actions, short random waits", func(): _start_rt("hard"), 760)
	UI.button(col, "Match situations: read it, then react", func(): _start_rt("situations"), 760)
	UI.button(col, "Back", show_menu, 760)
	UI.label(col, "About accuracy: the app sees your press at the next screen update (about 17 ms at 60 Hz), plus USB and Steam delay of a few milliseconds. Times are shown to the nearest 10 ms, so treat small differences as noise.", 20, UI.DIM)
	_back_cb = show_menu
	_focus_first(col)


func _start_rt(level: String) -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "GET READY", "Level: " + level)
	var cue := UI.label(screen, "", 60, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	cue.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cue.offset_left = -700
	cue.offset_right = 700
	cue.offset_top = -120
	var fb := UI.label(screen, "", 30, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	fb.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	fb.offset_left = -700
	fb.offset_right = 700
	fb.offset_top = 80
	UI.footer(screen, "Press + to stop")
	var ids := []
	match level:
		"easy":
			ids = ["pass", "lob", "shoot", "through"]
		_:
			ids = ["pass", "lob", "shoot", "through", "sprint", "jockey", "switch", "finesse"]
	_rt = {"level": level, "ids": ids, "cue": cue, "fb": fb, "n": 0, "total": 20, "state": "wait", "t": 0.0,
		"wait": 2.0, "cur": "", "times": {}, "early": 0, "wrong": 0}
	_rt_new_wait()


func _rt_new_wait() -> void:
	var lo := 1.5
	var hi := 3.0
	if _rt.level == "hard":
		lo = 0.6
		hi = 2.4
	_rt.wait = randf_range(lo, hi)
	_rt.t = 0.0
	_rt.state = "wait"
	_rt.cue.text = "Wait for it..."
	_rt.cue.add_theme_color_override("font_color", UI.DIM)


func _rt_tick(delta: float) -> void:
	if _rt.is_empty() or not is_instance_valid(_rt.get("cue")):
		return
	if Game.just_pressed("pause"):
		_rt_done()
		return
	_rt.t += delta
	var pressed := Game.pressed_actions()
	pressed.erase("pause")
	if _rt.state == "wait":
		if not pressed.is_empty():
			_rt.early += 1
			_rt.fb.text = "Too early! Wait for the cue."
			Sfx.play("buzz")
			_rt_new_wait()
		elif _rt.t >= _rt.wait:
			_rt.state = "go"
			_rt.t = 0.0
			_rt.n += 1
			if _rt.level == "situations":
				var s: Dictionary = SITUATIONS[randi() % SITUATIONS.size()]
				_rt.cur = s.id
				_rt.cue.text = s.text
			else:
				_rt.cur = _rt.ids[randi() % _rt.ids.size()]
				_rt.cue.text = Game.action_name(_rt.cur).to_upper()
			_rt.cue.add_theme_color_override("font_color", Color.WHITE)
	elif _rt.state == "go":
		if pressed.is_empty():
			if _rt.t > 4.0:
				_rt.fb.text = "Missed it."
				_rt_after()
			return
		var got: String = pressed[0]
		if got == _rt.cur:
			var ms := int(round(_rt.t * 100.0)) * 10
			var arr: Array = _rt.times.get(got, [])
			arr.append(ms)
			_rt.times[got] = arr
			_rt.fb.text = "%d ms" % ms
			Sfx.play("beep")
		else:
			_rt.wrong += 1
			Game.add_mixup(_rt.cur, got)
			_rt.fb.text = "Wrong: that was %s, you needed %s" % [Game.prompt(got), Game.prompt(_rt.cur)]
			Sfx.play("buzz")
		_rt_after()


func _rt_after() -> void:
	if _rt.n >= _rt.total:
		_rt_done()
	else:
		_rt_new_wait()


func _rt_done() -> void:
	var rows := []
	var all := []
	for id in _rt.times.keys():
		var arr: Array = _rt.times[id]
		all += arr
		var avg := 0.0
		for v in arr:
			avg += v
		avg /= arr.size()
		var sd := 0.0
		for v in arr:
			sd += (v - avg) * (v - avg)
		sd = sqrt(sd / arr.size())
		rows.append({"id": id, "avg": int(round(avg / 10.0)) * 10, "best": arr.min(), "sd": int(round(sd / 10.0)) * 10, "n": arr.size()})
	var overall := 0
	if not all.is_empty():
		var s := 0.0
		for v in all:
			s += v
		overall = int(round(s / all.size() / 10.0)) * 10
	var hist: Dictionary = Game.data.stats.get("reaction", {})
	var day := Time.get_date_string_from_system()
	var lvl: String = _rt.level
	if not hist.has(lvl):
		hist[lvl] = {}
	if overall > 0:
		var prev: Array = hist[lvl].get(day, [])
		prev.append(overall)
		hist[lvl][day] = prev
	Game.data.stats.reaction = hist
	Game.save()
	var level: String = _rt.level
	var early: int = _rt.early
	var wrong: int = _rt.wrong
	_rt = {}
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "REACTION RESULTS", "Average %d ms    Early presses %d    Wrong presses %d" % [overall, early, wrong])
	var col := UI.column(screen, 120, 170, 8)
	col.custom_minimum_size = Vector2(1360, 0)
	rows.sort_custom(func(a, b): return a.avg < b.avg)
	var t := "Action                       average   best   spread (lower = more consistent)\n"
	for r in rows:
		t += "%-28s %5d ms  %4d ms   ±%d ms   (%d tries)\n" % [Game.action_name(r.id), r.avg, r.best, r.sd, r.n]
	if not rows.is_empty():
		t += "\nMost consistent: %s" % Game.action_name(rows.reduce(func(a, b): return a if a.sd <= b.sd else b).id)
	var lbl := UI.label(col, t, 24, Color.WHITE)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "monospace"])
	lbl.add_theme_font_override("font", mono)
	var chart := _day_chart(hist.get(level, {}))
	col.add_child(chart)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	UI.button(row, "Again", func(): _start_rt(level), 300)
	UI.button(row, "Back", show_reaction_menu, 300)
	_back_cb = show_reaction_menu
	_focus_first(row)


func _day_chart(days: Dictionary) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(1200, 260)
	var keys := days.keys()
	keys.sort()
	keys = keys.slice(max(0, keys.size() - 14))
	var vals := []
	for k in keys:
		var arr: Array = days[k]
		var s := 0.0
		for v in arr:
			s += v
		vals.append(s / arr.size())
	c.draw.connect(func():
		var f := c.get_theme_default_font()
		c.draw_rect(Rect2(0, 0, 1200, 260), Color("#16243a"))
		c.draw_string(f, Vector2(12, 26), "Average reaction by day (ms, lower is better)", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.DIM)
		if vals.is_empty():
			return
		var hi: float = vals.max() * 1.15
		var lo: float = max(0.0, vals.min() * 0.85)
		var pts := PackedVector2Array()
		for i in vals.size():
			var x: float = 60.0 + (1080.0 * i / max(1, vals.size() - 1))
			var y: float = 230.0 - (vals[i] - lo) / max(1.0, hi - lo) * 180.0
			pts.append(Vector2(x, y))
			c.draw_circle(Vector2(x, y), 6, UI.ACCENT)
			c.draw_string(f, Vector2(x - 30, y - 12), "%d" % int(vals[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
			c.draw_string(f, Vector2(x - 40, 254), str(keys[i]).substr(5), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.DIM)
		if pts.size() > 1:
			c.draw_polyline(pts, UI.ACCENT, 3.0))
	return c


# ------------------------------------------------------------ stats

func show_stats() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "MY STATS", "Saved on this laptop only.")
	var col := UI.column(screen, 120, 160, 10)
	col.custom_minimum_size = Vector2(1360, 0)
	var st: Dictionary = Game.data.stats
	var m: Array = st.matches
	var w := 0
	var d := 0
	var l := 0
	for x in m:
		var s: Array = x.score
		if s[0] > s[1]: w += 1
		elif s[0] == s[1]: d += 1
		else: l += 1
	UI.label(col, "Matches: %d   won %d, drawn %d, lost %d" % [m.size(), w, d, l], 28)
	var dr := "Drills (best):  "
	for id in Footy.DRILLS.keys():
		dr += "%s %d   " % [Footy.DRILLS[id].name, st.drills.get(id, {}).get("best", 0)]
	UI.label(col, dr, 24, UI.DIM).custom_minimum_size = Vector2(1360, 0)
	UI.label(col, "Penalties:\n" + _pen_stats_text(st.penalties), 24, UI.DIM)
	var mt := "Buttons you mix up most:\n"
	for x in Game.worst_mixups(5):
		mt += "  Needed %s, pressed %s:  %d times\n" % [Game.prompt(x[0]), Game.prompt(x[1]), x[2]]
	UI.label(col, mt, 24, UI.WARN)
	UI.button(col, "Back", show_menu, 400)
	_back_cb = show_menu
	_focus_first(col)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.save()


func _input(_e: InputEvent) -> void:
	pass


func _unhandled_input(_e: InputEvent) -> void:
	pass


func _enter_tree() -> void:
	set_process(true)


func _exit_tree() -> void:
	Engine.time_scale = 1.0



# ------------------------------------------------------------ nation picker

func show_nation_picker(title: String, codes: Array, on_pick: Callable, on_back: Callable) -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, title, "Ordered by FIFA men's world ranking points (7 October 2026 edition).")
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 160)
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 160
	sc.offset_bottom = -70
	sc.follow_focus = true
	screen.add_child(sc)
	var holder := CenterContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(holder)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	holder.add_child(col)
	var rank := 0
	for c in codes:
		rank += 1
		var code: String = c
		var b := UI.button(col, "%s     (%d pts)" % [Nations.DATA[code][0], int(Nations.DATA[code][1])], func(): on_pick.call(code), 700)
		var sw := ColorRect.new()
		sw.color = Color(Nations.DATA[code][2])
		sw.size = Vector2(26, 40)
		sw.position = Vector2(14, 13)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sw)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "      " + b.text
	UI.button(col, "Back", on_back, 700)
	UI.footer(screen, "A choose   B back")
	_back_cb = on_back
	_focus_first(col)


# ------------------------------------------------------------ tournaments

var _ko_pending := false
var _custom_picks: Array = []


func show_tournaments() -> void:
	_clear()
	screen = UI.screen(self)
	UI.title(screen, "TOURNAMENTS", "Real nations, made up squads. Play your own matches or simulate them; every other match is simulated from ranking points.")
	var col := UI.centre_column(screen, 170, 900, 10)
	var t: Dictionary = Game.data.tournament
	if not t.is_empty():
		var label := "Continue: %s with %s" % [t.name, Nations.DATA[t.user][0]]
		if t.champion != "":
			label = "Last: %s (won by %s)" % [t.name, Nations.DATA[t.champion][0]]
		UI.button(col, label, show_tournament_hub, 900)
	for tid in Nations.TOURNAMENTS.keys():
		var id: String = tid
		UI.button(col, Nations.TOURNAMENTS[id].name, func(): _tournament_intro(id), 900)
	UI.button(col, "Back", show_menu, 900)
	_back_cb = show_menu
	_focus_first(col)


func _tournament_intro(tid: String) -> void:
	var def: Dictionary = Nations.TOURNAMENTS[tid]
	if typeof(def.teams) == TYPE_STRING and def.teams == "pick":
		_custom_picks = []
		_custom_pick_screen(tid)
		return
	var codes: Array
	if typeof(def.teams) == TYPE_STRING:
		codes = Nations.all_codes_by_rank().slice(0, 32)
	else:
		codes = def.teams.duplicate()
		codes.sort_custom(func(a, b): return Nations.DATA[a][1] > Nations.DATA[b][1])
	show_nation_picker("%s: PICK YOUR NATION" % def.name.to_upper(), codes, func(c): _confirm_new_tournament(tid, c, []), show_tournaments)


func _custom_pick_screen(tid: String) -> void:
	var need: int = Nations.TOURNAMENTS[tid].count
	if _custom_picks.size() >= need:
		show_nation_picker("WHICH ONE ARE YOU?", _custom_picks, func(c): _confirm_new_tournament(tid, c, _custom_picks), show_tournaments)
		return
	var left := []
	for c in Nations.all_codes_by_rank():
		if not (c in _custom_picks):
			left.append(c)
	show_nation_picker("PICK NATION %d OF %d" % [_custom_picks.size() + 1, need], left, func(c):
		_custom_picks.append(c)
		_custom_pick_screen(tid), show_tournaments)


func _confirm_new_tournament(tid: String, me: String, picks: Array) -> void:
	if not Game.data.tournament.is_empty() and Game.data.tournament.champion == "":
		_clear()
		screen = UI.screen(self)
		UI.title(screen, "START A NEW TOURNAMENT?", "Your %s with %s is still going. Starting this one replaces it." % [Game.data.tournament.name, Nations.DATA[Game.data.tournament.user][0]])
		var col := UI.centre_column(screen, 220, 700, 12)
		UI.button(col, "Yes, start %s with %s" % [Nations.TOURNAMENTS[tid].name, Nations.DATA[me][0]], func(): _begin_tournament(tid, me, picks), 700)
		UI.button(col, "No, keep the old one", show_tournaments, 700)
		_back_cb = show_tournaments
		_focus_first(col)
		return
	_begin_tournament(tid, me, picks)


func _begin_tournament(tid: String, me: String, picks: Array) -> void:
	Game.data.tournament = Tournament.create(tid, me, picks)
	Game.save()
	show_tournament_hub()


func show_tournament_hub() -> void:
	_clear()
	var t: Dictionary = Game.data.tournament
	screen = UI.screen(self)
	var me: String = Nations.DATA[t.user][0]
	var col := UI.centre_column(screen, 150, 1100, 10)
	if t.champion != "":
		UI.title(screen, t.name.to_upper(), "Champions: %s" % Nations.DATA[t.champion][0])
		UI.label(col, "You won it!" if t.champion == t.user else "%s were knocked out. The final:" % me, 34, UI.GOOD if t.champion == t.user else UI.WARN, HORIZONTAL_ALIGNMENT_CENTER)
		var fin: Array = Tournament.round_fixtures(t, t.rounds.size() - 1)
		if not fin.is_empty():
			UI.label(col, Tournament.describe(t, fin[0]), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		UI.button(col, "Group tables and results", show_tournament_tables, 1100)
		UI.button(col, "New tournament", show_tournaments, 1100)
		UI.button(col, "Menu", show_menu, 1100)
		_back_cb = show_menu
		_focus_first(col)
		return
	UI.title(screen, t.name.to_upper(), "You are %s.   Now: %s" % [me, t.rounds[t.round]])
	var f = Tournament.user_fixture(t)
	if not f.is_empty():
		var where: String = ("Group " + f.group) if f.group != "" else t.rounds[t.round]
		UI.label(col, "Your next match (%s):" % where, 28, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(col, Tournament.describe(t, f), 44, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var opp: String = f.away if f.home == t.user else f.home
		UI.label(col, "Opponent ranking points %d  (yours %d). Their strength sets the computer's difficulty." % [int(Nations.DATA[opp][1]), int(Nations.DATA[t.user][1])], 22, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		UI.button(col, "Play this match", func(): _play_tournament_match(false), 1100)
		UI.button(col, "Practice style (pause, slow motion, hints)", func(): _play_tournament_match(true), 1100)
		UI.button(col, "Simulate this match", _simulate_user_match, 1100)
	else:
		UI.label(col, "%s are out. You can watch the rest play out." % me if not Tournament.user_still_in(t) else "", 30, UI.WARN, HORIZONTAL_ALIGNMENT_CENTER)
		UI.button(col, "Simulate the next round", func():
			Tournament.finish_round(t)
			Game.save()
			show_round_results(t.round - 1 if t.champion == "" else t.round), 1100)
	UI.button(col, "Group tables and results", show_tournament_tables, 1100)
	UI.button(col, "Simulate to the end", func():
		while t.champion == "":
			Tournament.finish_round(t)
		Game.save()
		show_tournament_hub(), 1100)
	UI.button(col, "Menu (progress is saved)", show_menu, 1100)
	_back_cb = show_menu
	_focus_first(col)


func _play_tournament_match(practice: bool) -> void:
	var t: Dictionary = Game.data.tournament
	var f = Tournament.user_fixture(t)
	var opp: String = f.away if f.home == t.user else f.home
	start_match(practice, t.user, opp, true)


func _simulate_user_match() -> void:
	var t: Dictionary = Game.data.tournament
	var f = Tournament.user_fixture(t)
	Tournament.simulate(t, f)
	var rnd: int = t.round
	Tournament.finish_round(t)
	Game.save()
	show_round_results(rnd)


var _last_res := {}


func _record_tournament_result(res: Dictionary) -> void:
	var t: Dictionary = Game.data.tournament
	var f = Tournament.user_fixture(t)
	if f.is_empty():
		return
	var mine: int = res.score[0]
	var theirs: int = res.score[1]
	if f.home == t.user:
		f.hs = mine
		f["as"] = theirs
	else:
		f.hs = theirs
		f["as"] = mine
	f.by_user = true
	_last_res = res
	Game.save()


func _after_tournament_match() -> void:
	var t: Dictionary = Game.data.tournament
	# the user's fixture of this round is the one marked by_user and not yet resolved
	var f := {}
	for x in Tournament.round_fixtures(t):
		if x.by_user and (x.home == t.user or x.away == t.user):
			f = x
	if not f.is_empty() and Tournament.is_knockout(t) and int(f.hs) == int(f["as"]) and f.pens == "":
		_ko_draw_screen(f)
		return
	var rnd: int = t.round
	Tournament.finish_round(t)
	Game.save()
	show_round_results(rnd)


func _ko_draw_screen(f: Dictionary) -> void:
	_clear()
	var t: Dictionary = Game.data.tournament
	screen = UI.screen(self)
	UI.title(screen, "LEVEL AT FULL TIME", Tournament.describe(t, f) + ".  It goes to penalties.")
	var col := UI.centre_column(screen, 220, 760, 12)
	var opp: String = f.away if f.home == t.user else f.home
	UI.button(col, "Take the shootout yourself", func():
		_ko_pending = true
		start_penalties("shootout", _teams_for(t.user, opp)), 760)
	UI.button(col, "Simulate the shootout", func():
		var you_win = randf() < 0.5 + clamp((Nations.DATA[t.user][1] - Nations.DATA[opp][1]) / 2000.0, -0.1, 0.1)
		f.pens = t.user if you_win else opp
		f.note = "won on penalties"
		var rnd: int = t.round
		Tournament.finish_round(t)
		Game.save()
		show_round_results(rnd), 760)
	_focus_first(col)


func _record_shootout(res: Dictionary) -> void:
	var t: Dictionary = Game.data.tournament
	for f in Tournament.round_fixtures(t):
		if f.by_user and (f.home == t.user or f.away == t.user) and f.pens == "":
			var opp: String = f.away if f.home == t.user else f.home
			f.pens = t.user if res.you > res.cpu else opp
			f.note = "won on penalties"
	var rnd: int = t.round
	Tournament.finish_round(t)
	Game.save()
	show_round_results(rnd)


func show_round_results(rnd: int) -> void:
	_clear()
	var t: Dictionary = Game.data.tournament
	screen = UI.screen(self)
	UI.title(screen, t.rounds[rnd].to_upper() + ": RESULTS", t.name)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 150
	sc.offset_bottom = -60
	sc.follow_focus = true
	screen.add_child(sc)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(1500, 0)
	col.add_theme_constant_override("separation", 6)
	sc.add_child(col)
	for f in Tournament.round_fixtures(t, rnd):
		var mine: bool = f.home == t.user or f.away == t.user
		var line = ("Group %s:  " % f.group if f.group != "" else "") + Tournament.describe(t, f)
		UI.label(col, line, 28 if mine else 24, UI.ACCENT if mine else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if rnd == 2:
		UI.label(col, "Group stage finished. See who made it through in the tables.", 24, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	UI.button(row, "Continue", show_tournament_hub, 360)
	UI.button(row, "Tables", show_tournament_tables, 360)
	_back_cb = show_tournament_hub
	_focus_first(row)


func show_tournament_tables() -> void:
	_clear()
	var t: Dictionary = Game.data.tournament
	screen = UI.screen(self)
	UI.title(screen, t.name.to_upper(), "Groups and knockout results")
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 150
	sc.offset_bottom = -60
	sc.follow_focus = true
	screen.add_child(sc)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(1500, 0)
	col.add_theme_constant_override("separation", 10)
	sc.add_child(col)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 18)
	col.add_child(grid)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "monospace"])
	for g in t.groups.size():
		var txt := "GROUP %s            P  W  D  L   GD  Pts\n" % Tournament.GROUP_LETTERS[g]
		for r in Tournament.table(t, g):
			var nm: String = Nations.DATA[r.code][0]
			var gd: int = r.gf - r.ga
			txt += ("> " if r.code == t.user else "  ") + nm.substr(0, 18).rpad(18) + (" %2d %2d %2d %2d  " % [r.p, r.w, r.d, r.l]) + (("+" if gd > 0 else "") + str(gd)).lpad(3) + ("  %3d\n" % r.pts)
		var l := UI.label(grid, txt, 22, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_font_override("font", mono)
	for rnd in range(3, t.rounds.size()):
		var fx = Tournament.round_fixtures(t, rnd)
		if fx.is_empty():
			continue
		UI.label(col, t.rounds[rnd], 30, UI.ACCENT)
		for f in fx:
			UI.label(col, "   " + Tournament.describe(t, f), 24, Color.WHITE)
	var b := UI.button(col, "Back", show_tournament_hub, 400)
	_back_cb = show_tournament_hub
	b.grab_focus()
