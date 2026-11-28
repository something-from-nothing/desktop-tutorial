class_name Footy
extends Node3D
## The football itself: matches against the computer and the training
## drills. You are the blue team (Enfield Rovers) attacking to the right (+X).
## Buttons follow FC 26 Classic controls through Game.

signal finished(result: Dictionary)

const TEAM_NAMES := ["Enfield Rovers", "Northgate Athletic"]
const SHORT := ["ENF", "NGA"]
const FIRST := ["Ade", "Ben", "Cal", "Dev", "Eli", "Finn", "Gio", "Hal", "Ike", "Jed", "Kai", "Leo", "Max", "Nico", "Ollie", "Raf", "Sami", "Theo", "Uri", "Vik", "Wes", "Zak"]
const LAST := ["Okafor", "Brennan", "Castell", "Doyle", "Ekwueme", "Farrow", "Grieve", "Hollis", "Ibe", "Jessop", "Kearns", "Lindqvist", "Mensah", "Novak", "Osei", "Pryce", "Quinlan", "Rosales", "Sallow", "Tunde", "Varga", "Whitlock"]
const FORMATIONS := {
	3: [Vector2(-0.95, 0), Vector2(-0.3, -0.4), Vector2(0.25, 0.35)],
	5: [Vector2(-0.95, 0), Vector2(-0.5, -0.45), Vector2(-0.5, 0.45), Vector2(0.2, -0.35), Vector2(0.3, 0.3)],
	7: [Vector2(-0.95, 0), Vector2(-0.55, -0.55), Vector2(-0.6, 0.0), Vector2(-0.55, 0.55), Vector2(-0.1, -0.35), Vector2(-0.1, 0.35), Vector2(0.35, 0.0)],
}

var cfg := {}
var practice := false
var drill := ""
var stadium: Stadium
var ball: Ball
var cam: Camera3D
var players: Array = []          # every Person on the pitch
var teams := [[], []]
var keepers := [null, null]
var user: Person = null
var holder: Person = null          # who has the ball
var last_touch: Person = null
var last_pass_from: Person = null
var L := 60.0
var W := 40.0
var GW := 5.0
var GH := 2.0
var difficulty := 1.0
var team_cfgs: Array = []
var state := "kickoff"
var state_time := 0.0
var clock := 0.0
var duration := 240.0
var score := [0, 0]
var cam_mode := "broadcast"
var slowmo := false
var hints_on := true
var rng := RandomNumberGenerator.new()
var stats := {}
var hint := ""
var hint_time := 0.0
var _charge := {"id": "", "t": 0.0}
var _pending_shot := -1.0
var _pending_power := 0.0
var _last_shot_release := -10.0
var _keeper_hold := 0.0
var _restart_owner: Person = null
var _ui: Node
var _paused := false
var _drill := {}
var _flash := ""
var _flash_t := 0.0
var _flash_col := Color.WHITE
var _targets: Array = []
var _target_meshes: Array = []
var _beaten_keeper: Person = null


func _init() -> void:
	rng.randomize()


func start(p_cfg: Dictionary) -> void:
	cfg = p_cfg
	drill = cfg.get("drill", "")
	practice = cfg.get("practice", false) or drill != ""
	difficulty = float(cfg.get("difficulty", 1))
	team_cfgs = cfg.get("teams", [])
	if team_cfgs.is_empty():
		team_cfgs = [_club(0), _club(1)]
	hints_on = bool(cfg.get("hints", true))
	cam_mode = str(cfg.get("camera", "broadcast"))
	var size := int(cfg.get("team_size", 5))
	if drill != "":
		L = 105.0
		W = 68.0
		GW = 7.32
		GH = 2.44
	elif size <= 3:
		L = 46.0; W = 30.0; GW = 4.0; GH = 1.8
	elif size <= 5:
		L = 60.0; W = 40.0; GW = 5.0; GH = 2.0
	else:
		L = 80.0; W = 52.0; GW = 6.0; GH = 2.2
	duration = float(cfg.get("minutes", 4)) * 60.0
	stats = {"passes": 0, "passes_done": 0, "shots": 0, "on_target": 0, "goals": 0, "tackles": 0, "tackles_won": 0,
		"opp_shots": 0, "possession": [0.0, 0.0], "mixups": {}, "presses": {}}
	stadium = Stadium.new()
	add_child(stadium)
	stadium.build(L, W, GW, GH)
	ball = Ball.new()
	add_child(ball)
	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 600
	add_child(cam)
	cam.current = true
	if drill == "":
		_make_teams(size)
		_kickoff(0)
	else:
		_drill_setup()
	Sfx.crowd(true)


# ------------------------------------------------------------ people

func _club(team: int) -> Dictionary:
	var squad := []
	var nums := [1, 2, 4, 5, 3, 6, 8, 10, 7, 9, 11]
	for i in 11:
		squad.append({"first": FIRST[(i * 5 + team * 3) % FIRST.size()], "last": LAST[(i * 7 + team * 11) % LAST.size()],
			"number": nums[i], "skin": -1, "seed": 100 + team * 100 + i})
	if team == 0:
		return {"code": "ENF", "name": TEAM_NAMES[0], "shirt": Color("#1e5fbf"), "trim": Color.WHITE, "shorts": Color.WHITE, "squad": squad, "pattern": "pinstripe"}
	return {"code": "NGA", "name": TEAM_NAMES[1], "shirt": Color("#b3122e"), "trim": Color("#111111"), "shorts": Color("#111111"), "squad": squad, "pattern": "hoops"}


func _new_person(team: int, idx: int, keeper: bool) -> Person:
	var p := Person.new()
	var tc: Dictionary = team_cfgs[team]
	var sq: Array = tc.squad
	var who: Dictionary = sq[0] if keeper else sq[clampi(idx, 1, 10)]
	p.setup(team, int(who.number), str(who.last), tc.shirt, tc.trim, tc.shorts, keeper, int(who.seed), int(who.skin), str(tc.get("pattern", "plain")))
	p.set_meta("first", who.first)
	add_child(p)
	players.append(p)
	teams[team].append(p)
	if keeper:
		keepers[team] = p
	p.top_speed = 7.3 + rng.randf_range(-0.3, 0.3)
	if team == 1:
		p.top_speed += (difficulty - 1) * 0.35
	return p


func _make_teams(size: int) -> void:
	var form: Array = FORMATIONS.get(size, FORMATIONS[5])
	for team in 2:
		var squad_map: Array = {3: [0, 2, 9], 5: [0, 2, 3, 7, 9], 7: [0, 1, 2, 4, 5, 6, 9]}.get(size, [0, 2, 3, 7, 9])
		for i in form.size():
			var p := _new_person(team, squad_map[i], i == 0)
			var f: Vector2 = form[i]
			var dir := 1.0 if team == 0 else -1.0
			p.home = Vector3(f.x * L / 2.0 * dir, 0, f.y * W / 2.0 * (1.0 if team == 0 else -1.0))
			p.position = p.home
	user = teams[0][form.size() - 1]
	_select(user)


func _select(p: Person) -> void:
	if user:
		user.set_selected(false)
		user.set_head_visible(true)
	user = p
	if user:
		user.set_selected(true)
		user.set_head_visible(cam_mode != "first")


func attack_dir(team: int) -> float:
	return 1.0 if team == 0 else -1.0


func goal_pos(team_attacking: int) -> Vector3:
	return Vector3(attack_dir(team_attacking) * L / 2.0, 0, 0)


# ------------------------------------------------------------ kick offs

func _kickoff(team: int) -> void:
	state = "kickoff"
	state_time = 0.0
	ball.position = Vector3(0, Ball.R, 0)
	ball.vel = Vector3.ZERO
	holder = null
	for p in players:
		p.position = Vector3(min(p.home.x, -1.5), 0, p.home.z) if p.team == 0 else Vector3(max(p.home.x, 1.5), 0, p.home.z)
		p.vel = Vector3.ZERO
		p.facing = Vector3(attack_dir(p.team), 0, 0)
		p.slide_time = 0.0
		p.dive_time = 0.0
	var taker: Person = _nearest(teams[team], ball.position, true)
	taker.position = Vector3(-attack_dir(team) * 0.6, 0, 0)
	_give(taker)
	if team == 0:
		_select(taker)


func _give(p: Person) -> void:
	if holder != null and holder.team != p.team and holder != p:
		pass
	holder = p
	last_touch = p
	ball.vel = Vector3.ZERO
	ball.curl = 0.0
	if last_pass_from != null and last_pass_from.team == p.team and last_pass_from != p:
		if p.team == 0:
			stats.passes_done += 1
		_drill_on_receive(p)
	last_pass_from = null
	if p.team == 0 and p != user and not p.is_keeper and drill == "":
		_select(p)
	if drill == "" and p.team == 1 and user and user.team == 0:
		# FC style auto switch: you take the player nearest the ball
		var near: Person = _nearest(teams[0], p.position, true)
		if near and near != user and near.position.distance_to(p.position) + 4.0 < user.position.distance_to(p.position):
			_select(near)


func _nearest(group: Array, at: Vector3, skip_keeper: bool) -> Person:
	var best: Person = null
	var bd := 1e9
	for p in group:
		if skip_keeper and p.is_keeper:
			continue
		var d: float = p.position.distance_to(at)
		if d < bd:
			bd = d
			best = p
	return best


# ------------------------------------------------------------ kicking

func _kick(p: Person, v: Vector3, curl: float = 0.0) -> void:
	holder = null
	last_touch = p
	_beaten_keeper = null
	ball.position = p.position + p.facing * 0.6 + Vector3(0, Ball.R, 0)
	ball.kick(v, curl)
	p.kick_cooldown = 0.35
	Sfx.play("kick", rng.randf_range(0.9, 1.1))


func _aim_dir(p: Person) -> Vector3:
	var s := _stick_world()
	if s.length() > 0.2 and p == user:
		return s.normalized()
	return p.facing


func _best_receiver(p: Person, dir: Vector3, through: bool) -> Person:
	var best: Person = null
	var bs := -1e9
	for t in teams[p.team]:
		if t == p:
			continue
		var to: Vector3 = t.position - p.position
		var d := to.length()
		if d < 3.0 or d > 45.0:
			continue
		var c := to.normalized().dot(dir)
		if c < 0.35:
			continue
		var open := _openness(t)
		var s := c * 3.0 + open * 0.15 - d * 0.03
		if through:
			s += (t.position.x - p.position.x) * attack_dir(p.team) * 0.05
		if t.is_keeper:
			s -= 2.0
		if s > bs:
			bs = s
			best = t
	return best


func _openness(t: Person) -> float:
	var near := 99.0
	for o in teams[1 - t.team]:
		near = min(near, o.position.distance_to(t.position))
	return near


func do_pass(p: Person, power: float, kind: String) -> void:
	var dir := _aim_dir(p)
	var tgt := _best_receiver(p, dir, kind == "through")
	var point: Vector3
	if tgt:
		var lead := 0.5
		point = tgt.position + tgt.vel * lead
		if kind == "through":
			point = tgt.position + Vector3(attack_dir(p.team) * (7.0 + power * 6.0), 0, 0) + Vector3(0, 0, tgt.vel.z * 0.6)
			point.x = clamp(point.x, -L / 2.0 + 2, L / 2.0 - 2)
			point.z = clamp(point.z, -W / 2.0 + 2, W / 2.0 - 2)
			tgt.set_meta("run_to", point)
			tgt.set_meta("run_time", 2.5)
	else:
		point = p.position + dir * (10.0 + power * 20.0)
	var flat := point - p.position
	flat.y = 0
	var d := flat.length()
	if p.team == 0:
		stats.passes += 1
	last_pass_from = p
	if kind == "lob":
		var t := 0.9 + d / 28.0
		var hv := flat / t
		_kick(p, Vector3(hv.x, 9.81 * t / 2.0, hv.z))
	else:
		var sp: float = clamp(d * 0.9 + 7.0, 9.0, 26.0) * (0.85 + power * 0.35)
		var err := rng.randf_range(-0.04, 0.04) * (1.0 if p.team == 0 else 1.6 - difficulty * 0.3)
		var v := flat.normalized().rotated(Vector3.UP, err) * sp
		_kick(p, v)


func do_shot(p: Person, power: float, kind: String) -> void:
	var gp := goal_pos(p.team)
	var s := _stick_world() if p == user else Vector3.ZERO
	var aim_z: float
	if s.length() > 0.25:
		aim_z = clamp(s.z, -1.0, 1.0) * (GW / 2.0 - 0.3)
	else:
		aim_z = (GW / 2.0 - 0.5) * (1.0 if rng.randf() < 0.5 else -1.0) * 0.8
	var aim_y: float
	var speed: float
	var curl := 0.0
	match kind:
		"low":
			speed = 27.0 + power * 3.0
			aim_y = 0.25
		"finesse":
			speed = 18.0 + power * 5.0
			aim_y = 0.6 + power * 1.0
			curl = -sign(aim_z) * 3.0 if aim_z != 0 else 0.0
		_:
			speed = 17.0 + power * 15.0
			aim_y = 0.4 + pow(power, 2.2) * (GH + 1.3)
	var dist := Vector2(gp.x - p.position.x, aim_z - p.position.z).length()
	var spread : float = 0.02 + dist * 0.0025 + max(0.0, power - 0.8) * 0.15
	if kind == "finesse":
		spread *= 0.6
	if p.team == 1:
		spread *= 1.5 - difficulty * 0.2
	var pressure := 0.0
	for o in teams[1 - p.team]:
		if o.position.distance_to(p.position) < 2.5:
			pressure += 0.04
	spread += pressure
	aim_z += rng.randf_range(-1, 1) * spread * dist
	aim_y += rng.randf_range(-0.5, 1.0) * spread * dist * 0.5
	var target := Vector3(gp.x, max(0.15, aim_y), aim_z)
	var flat := target - p.position
	flat.y = 0
	var hd := flat.length()
	var t := hd / speed
	var vy := (target.y - Ball.R) / t + 0.5 * 9.81 * t
	if kind == "finesse":
		# curl takes the ball away first, so aim a little to the near side
		flat = flat.rotated(Vector3.UP, sign(aim_z) * 0.05)
	var v := flat.normalized() * speed
	v.y = vy
	if p.team == 0:
		stats.shots += 1
		if abs(target.z) < GW / 2.0 and target.y < GH:
			stats.on_target += 1
	else:
		stats.opp_shots += 1
	last_pass_from = null
	_kick(p, v, curl)
	_drill_on_shot(p, kind, target)


# ------------------------------------------------------------ main loop

func _physics_process(delta: float) -> void:
	if _paused:
		return
	state_time += delta
	_flash_t = max(0.0, _flash_t - delta)
	_handle_global_buttons()
	match state:
		"kickoff":
			_move_all(delta, true)
			if state_time > 1.0:
				state = "play"
		"play":
			if drill == "":
				clock += delta
				if clock >= duration:
					_end_match()
					return
			_user_control(delta)
			_ai(delta)
			_move_all(delta, false)
			_ball_update(delta)
			_drill_tick(delta)
			if holder:
				stats.possession[holder.team] += delta
		"goal":
			ball.step(delta)
			_net_hold()
			_move_all(delta, true)
			if state_time > 3.0:
				if drill != "":
					_drill_next()
				else:
					_kickoff(_drill.get("concede", 0))
		"restart":
			_move_all(delta, true)
			if state_time > 0.9:
				state = "play"
		"drill_pause":
			_move_all(delta, true)
			ball.step(delta)
			if state_time > 1.3:
				_drill_next()
		"done":
			pass
	_update_camera(delta)
	for p in players:
		p.animate(delta)


func _handle_global_buttons() -> void:
	if Game.just_pressed("UP"):
		var order := ["broadcast", "top", "first"]
		cam_mode = order[(order.find(cam_mode) + 1) % order.size()]
		if user:
			user.set_head_visible(cam_mode != "first")
		flash("Camera: " + {"broadcast": "Broadcast", "top": "Top down", "first": "First person"}[cam_mode], Color.WHITE)
	if practice and Game.just_pressed("DOWN"):
		slowmo = not slowmo
		Engine.time_scale = 0.45 if slowmo else 1.0
		flash("Slow motion " + ("ON" if slowmo else "OFF"), Color.WHITE)
	if Game.just_pressed("LEFT"):
		hints_on = not hints_on
		flash("Button hints " + ("ON" if hints_on else "OFF"), Color.WHITE)


func set_paused(on: bool) -> void:
	_paused = on


func flash(text: String, col: Color, secs: float = 1.6) -> void:
	_flash = text
	_flash_col = col
	_flash_t = secs


# ------------------------------------------------------------ you

func _stick_world() -> Vector3:
	var s := Game.left_stick()
	if cam_mode == "first" and user:
		var fwd := user.facing.normalized()
		var right := Vector3(-fwd.z, 0, fwd.x)
		return (fwd * -s.y + right * s.x)
	return Vector3(s.x, 0, s.y)


func _user_control(delta: float) -> void:
	if user == null:
		return
	var p := user
	var mv := _stick_world()
	var has := holder == p
	var defending := holder != null and holder.team != p.team
	var sprint := Game.down("sprint")
	var jockey := Game.down("jockey")
	var spd := 5.2
	if sprint:
		spd = p.top_speed
	if has:
		spd *= 0.9
	if jockey and not has:
		spd = 3.2
	if cam_mode == "first":
		var rs := Game.right_stick()
		if abs(rs.x) > 0.2:
			p.facing = p.facing.rotated(Vector3.UP, -rs.x * 2.6 * delta)
	# contain (A held) and teammate contain (R held) while defending
	if defending and Game.down("pass") and mv.length() < 0.2:
		mv = (holder.position - p.position).normalized() * 0.8
	if defending and Game.down("finesse"):
		var helper: Person = null
		var hd := 1e9
		for t in teams[p.team]:
			if t != p and not t.is_keeper and t.position.distance_to(holder.position) < hd:
				hd = t.position.distance_to(holder.position)
				helper = t
		if helper:
			helper.set_meta("press", 0.3)
	if p.slide_time <= 0.0 and p.stunned <= 0.0:
		var want := mv * spd
		p.vel = p.vel.lerp(want, clamp(delta * 8.0, 0, 1))
		if jockey and holder and holder != p:
			p.facing = (holder.position - p.position).normalized()
		elif mv.length() > 0.2 and cam_mode != "first":
			p.facing = _turn(p.facing, mv.normalized(), clamp(delta * 10.0, 0, 1))
		elif mv.length() > 0.2 and cam_mode == "first" and -Game.left_stick().y > 0.3:
			pass
	_track_presses()
	_hints(delta)
	# FC: hold to power up, release to kick
	for id in ["pass", "lob", "through", "shoot"]:
		if Game.just_pressed(id):
			_charge = {"id": id, "t": 0.0}
			if id == "shoot" and _pending_shot >= 0.0:
				# second tap of shoot = low driven shot
				_pending_shot = -1.0
				if holder == p:
					do_shot(p, _pending_power, "low")
					_charge = {"id": "", "t": 0.0}
	if _charge.id != "":
		_charge.t += delta
	if _pending_shot >= 0.0:
		_pending_shot += delta
		if _pending_shot > 0.2:
			_pending_shot = -1.0
			if holder == p:
				do_shot(p, _pending_power, "finesse" if Game.down("finesse") else "normal")
	if has:
		for id in ["pass", "lob", "through", "shoot"]:
			if Game.just_released(id) and _charge.id == id:
				var power: float = clamp(_charge.t / 0.9, 0.1, 1.0)
				_charge = {"id": "", "t": 0.0}
				match id:
					"pass": do_pass(p, power, "ground")
					"lob": do_pass(p, power, "lob")
					"through": do_pass(p, power, "through")
					"shoot":
						_pending_shot = 0.0
						_pending_power = power
				break
	elif holder == null or defending:
		if Game.just_released("shoot") and _charge.id == "shoot":
			_charge = {"id": "", "t": 0.0}
		if defending and Game.just_pressed("lob"):
			_try_tackle(p, false)
		if defending and Game.just_pressed("shoot"):
			_try_tackle(p, true)
		# first time shot or volley when the ball arrives in the air
		if holder == null and Game.just_pressed("shoot") and ball.position.distance_to(p.position + Vector3(0, 1, 0)) < 2.2 and last_touch and last_touch.team == p.team:
			_pending_shot = -1.0
			do_shot(p, 0.6, "normal")
	if Game.just_pressed("switch"):
		_manual_switch()
	if not has and _charge.id != "" and not Game.down(_charge.id):
		_charge = {"id": "", "t": 0.0}


func _track_presses() -> void:
	for id in Game.pressed_actions():
		stats.presses[id] = int(stats.presses.get(id, 0)) + 1
		if hint != "" and hint_time < 1.2 and id != hint and id in ["pass", "lob", "shoot", "through"] and hint in ["pass", "lob", "shoot", "through"]:
			var key := "%s|%s" % [hint, id]
			stats.mixups[key] = int(stats.mixups.get(key, 0)) + 1
			Game.add_mixup(hint, id)
			if practice:
				flash("Hint was %s, you pressed %s" % [Game.prompt(hint), Game.prompt(id)], Color("#ffb020"))
			hint = ""


func _hints(delta: float) -> void:
	hint_time += delta
	if drill != "":
		return
	var p := user
	var new_hint := ""
	if holder == p:
		var gp := goal_pos(0)
		var d := p.position.distance_to(gp)
		var near := _openness(p)
		if d < L * 0.33 and abs(p.position.z) < W * 0.35:
			new_hint = "shoot"
		elif near < 3.0:
			var r := _best_receiver(p, p.facing, false)
			if r and _openness(r) > 4.0:
				new_hint = "pass"
		else:
			for t in teams[0]:
				if t != p and not t.is_keeper and (t.position.x - p.position.x) > 6.0 and _openness(t) > 5.0:
					new_hint = "through"
					break
	elif holder and holder.team == 1:
		var d := p.position.distance_to(holder.position)
		if d < 1.8:
			new_hint = "lob"
		elif d < 7.0:
			new_hint = "jockey"
	if new_hint != hint:
		hint = new_hint
		hint_time = 0.0


func _manual_switch() -> void:
	var dir := _stick_world()
	var best: Person = null
	var bs := 1e9
	for t in teams[0]:
		if t == user or t.is_keeper:
			continue
		var d: float = t.position.distance_to(ball.position)
		if dir.length() > 0.3:
			d -= (t.position - user.position).normalized().dot(dir.normalized()) * 15.0
		if d < bs:
			bs = d
			best = t
	if best:
		_select(best)


func _try_tackle(p: Person, slide: bool) -> void:
	if p.tackle_cooldown > 0.0 or holder == null:
		return
	stats.tackles += 1 if p.team == 0 else 0
	if slide:
		p.slide_time = 0.7
		p.vel = p.facing * 9.0
	p.tackle_cooldown = 0.9 if not slide else 1.6
	var d := p.position.distance_to(holder.position)
	var reach := 3.2 if slide else 1.9
	var chance := 0.55 if not slide else 0.65
	if Game.down("jockey") and p == user:
		chance += 0.1
	if holder.team == 1:
		chance -= difficulty * 0.08
	if d < reach and rng.randf() < chance:
		var victim := holder
		victim.stunned = 0.7
		if p.team == 0:
			stats.tackles_won += 1
		if slide:
			holder = null
			ball.kick((p.facing + Vector3(0, 0.1, 0)) * 6.0)
			last_touch = p
		else:
			_give(p)
		Sfx.play("kick", 0.8)
		_drill_on_tackle(true)
	else:
		_drill_on_tackle(false)


# ------------------------------------------------------------ computer players

func _ai(delta: float) -> void:
	for p in players:
		p.kick_cooldown = max(0.0, p.kick_cooldown - delta)
		p.tackle_cooldown = max(0.0, p.tackle_cooldown - delta)
		p.stunned = max(0.0, p.stunned - delta)
		p.slide_time = max(0.0, p.slide_time - delta)
		p.dive_time = max(0.0, p.dive_time - delta)
		if p.has_meta("press"):
			var pt: float = p.get_meta("press") - delta
			if pt <= 0.0:
				p.remove_meta("press")
			else:
				p.set_meta("press", pt)
		if p.has_meta("run_time"):
			var rt: float = p.get_meta("run_time") - delta
			if rt <= 0.0:
				p.remove_meta("run_time")
				p.remove_meta("run_to")
			else:
				p.set_meta("run_time", rt)
		if p == user or p.stunned > 0.0 or p.slide_time > 0.0:
			continue
		if p.get_meta("frozen", false):
			p.vel = p.vel.lerp(Vector3.ZERO, 0.2)
			continue
		if p.is_keeper:
			_keeper_ai(p, delta)
		elif holder == p:
			_carrier_ai(p, delta)
		else:
			_offball_ai(p, delta)


func _steer(p: Person, target: Vector3, speed: float) -> void:
	var to := target - p.position
	to.y = 0
	var want := Vector3.ZERO
	if to.length() > 0.4:
		want = to.normalized() * min(speed, to.length() * 2.0)
	p.vel = p.vel.lerp(want, 0.12)
	if p.vel.length() > 0.5:
		p.facing = _turn(p.facing, p.vel.normalized(), 0.2)


func _carrier_ai(p: Person, delta: float) -> void:
	var dir := attack_dir(p.team)
	var gp := goal_pos(p.team)
	var d := p.position.distance_to(gp)
	var nearest_opp := _openness(p)
	var skill := 0.6 + difficulty * 0.15 if p.team == 1 else 0.85
	if p.kick_cooldown > 0.0:
		_steer(p, p.position + Vector3(dir * 4, 0, 0), 5.0)
		return
	# shoot when close and roughly central
	if d < L * 0.28 and abs(p.position.z) < W * 0.32 and rng.randf() < delta * 2.5 * skill:
		p.facing = (gp - p.position).normalized()
		do_shot(p, rng.randf_range(0.45, 0.8), "finesse" if rng.randf() < 0.3 else "normal")
		return
	# pass when pressed
	if nearest_opp < 3.2 and rng.randf() < delta * 3.0 * skill:
		var fwd := Vector3(dir, 0, 0)
		var r := _best_receiver(p, (fwd + Vector3(0, 0, rng.randf_range(-0.8, 0.8))).normalized(), false)
		if r == null:
			r = _best_receiver(p, -fwd, false)
		if r and _openness(r) > 2.5:
			p.facing = (r.position - p.position).normalized()
			do_pass(p, rng.randf_range(0.3, 0.7), "lob" if p.position.distance_to(r.position) > 25.0 else "ground")
			return
	# dribble towards goal, away from the nearest opponent
	var away := Vector3.ZERO
	for o in teams[1 - p.team]:
		var od: float = o.position.distance_to(p.position)
		if od < 5.0:
			away += (p.position - o.position).normalized() * (5.0 - od)
	var target := gp + Vector3(0, 0, -p.position.z * 0.2)
	var want := (target - p.position).normalized() + away * 0.25
	want.y = 0
	_steer(p, p.position + want.normalized() * 5.0, p.top_speed * (0.72 + 0.06 * difficulty if p.team == 1 else 0.8))


func _offball_ai(p: Person, _delta: float) -> void:
	var dir := attack_dir(p.team)
	var my_ball := holder != null and holder.team == p.team
	var their_ball := holder != null and holder.team != p.team
	var bx: float = ball.position.x
	var shift: float = clamp(bx * 0.55, -L * 0.3, L * 0.3)
	var target := Vector3(p.home.x + shift + (dir * L * 0.12 if my_ball else 0.0), 0, p.home.z * 0.85 + ball.position.z * 0.15)
	var speed := 5.0
	if p.has_meta("run_to"):
		target = p.get_meta("run_to")
		speed = p.top_speed
	elif their_ball or holder == null:
		var chasers := _chasers(p.team)
		if p in chasers:
			var i := chasers.find(p)
			if i == 0 or p.has_meta("press"):
				var aim := ball.position + ball.vel * 0.3
				target = aim
				speed = p.top_speed * (0.85 if p.team == 0 else 0.75 + difficulty * 0.08)
				if their_ball and p.position.distance_to(holder.position) < 1.4 and p.tackle_cooldown <= 0.0:
					var chance := 0.18 + difficulty * 0.08 if p.team == 1 else 0.3
					p.tackle_cooldown = 1.1
					if rng.randf() < chance:
						var victim := holder
						victim.stunned = 0.6
						_give(p)
						Sfx.play("kick", 0.8)
						if p.team == 1:
							_drill_on_tackle(false)
						return
			elif i == 1:
				var g := goal_pos(1 - p.team)
				target = ball.position + (g - ball.position).normalized() * 7.0
				speed = 6.0
	target.x = clamp(target.x, -L / 2.0 + 1.0, L / 2.0 - 1.0)
	target.z = clamp(target.z, -W / 2.0 + 1.0, W / 2.0 - 1.0)
	_steer(p, target, speed)
	if holder == null and ball.on_ground() and p.position.distance_to(ball.position) < 8.0:
		p.facing = (ball.position - p.position).normalized()


func _chasers(team: int) -> Array:
	var list := []
	for t in teams[team]:
		if t != user and not t.is_keeper:
			list.append(t)
	list.sort_custom(func(a, b): return a.position.distance_to(ball.position) < b.position.distance_to(ball.position))
	if user and user.team == team and list.size() > 0:
		# if you are already closest, the next player covers instead of chasing
		if user.position.distance_to(ball.position) < list[0].position.distance_to(ball.position):
			list.push_front(user)
	return list


func _keeper_ai(k: Person, delta: float) -> void:
	var own_goal := goal_pos(1 - k.team)
	var line_x := own_goal.x - attack_dir(k.team) * 0.9
	if holder == k:
		_keeper_hold += delta
		k.vel = Vector3.ZERO
		if _keeper_hold > 1.2:
			_keeper_hold = 0.0
			var r := _best_receiver(k, Vector3(attack_dir(k.team), 0, 0), false)
			if r:
				k.facing = (r.position - k.position).normalized()
				do_pass(k, 0.6, "lob" if k.position.distance_to(r.position) > 22.0 else "ground")
			else:
				k.facing = Vector3(attack_dir(k.team), 0, 0)
				_kick(k, Vector3(attack_dir(k.team) * 18.0, 8.0, rng.randf_range(-4, 4)))
		return
	var zt: float = clamp(ball.position.z * 0.35, -GW / 2.0 + 0.4, GW / 2.0 - 0.4)
	var target := Vector3(line_x, 0, zt)
	# shot coming: move to where it will cross the line
	if holder == null and sign(ball.vel.x) == -attack_dir(k.team) and abs(ball.vel.x) > 6.0:
		var t: float = (line_x - ball.position.x) / ball.vel.x
		if t > 0.0 and t < 1.6:
			var cross_z: float = ball.position.z + ball.vel.z * t
			var react := 0.55 + 0.12 * difficulty if k.team == 1 else 0.75
			target.z = lerp(k.position.z, cross_z, react)
			if abs(cross_z - k.position.z) > 1.0 and k.dive_time <= 0.0 and t < 0.6:
				k.dive_time = 0.8
				k.dive_dir = sign(cross_z - k.position.z)
	var spd := 7.5 if k.dive_time > 0.0 else 5.0
	_steer(k, target, spd)
	# come out for a loose ball in the six yard area
	if holder == null and ball.on_ground() and ball.speed() < 6.0 and abs(ball.position.x - own_goal.x) < 7.0 and abs(ball.position.z) < GW:
		_steer(k, ball.position, 6.5)


# ------------------------------------------------------------ movement and ball

func _move_all(delta: float, settle: bool) -> void:
	for p in players:
		if settle and p != user:
			p.vel = p.vel.lerp(Vector3.ZERO, 0.1)
		if p.slide_time > 0.0:
			p.vel = p.vel.lerp(Vector3.ZERO, delta * 1.5)
		p.position += p.vel * delta
		p.position.x = clamp(p.position.x, -L / 2.0 - 3.0, L / 2.0 + 3.0)
		p.position.z = clamp(p.position.z, -W / 2.0 - 2.0, W / 2.0 + 2.0)
		p.position.y = 0.0
	# keep players from standing inside each other
	for i in players.size():
		for j in range(i + 1, players.size()):
			var a: Person = players[i]
			var b: Person = players[j]
			var d := a.position - b.position
			d.y = 0
			var len := d.length()
			if len < 0.7 and len > 0.001:
				var push := d.normalized() * (0.7 - len) * 0.5
				a.position += push
				b.position -= push


func _ball_update(delta: float) -> void:
	if holder:
		var p := holder
		var f := p.facing.normalized()
		ball.position = p.position + f * 0.55 + Vector3(0, Ball.R, 0)
		ball.vel = p.vel
		if p.stunned > 0.0:
			holder = null
		return
	ball.step(delta)
	# goals
	for team in 2:
		var gx := goal_pos(team).x
		if (gx > 0 and ball.position.x > gx) or (gx < 0 and ball.position.x < gx):
			if abs(ball.position.z) < GW / 2.0 - Ball.R and ball.position.y < GH - Ball.R:
				_goal_scored(team)
				return
	# keeper saves
	for k in keepers:
		if k == null or holder != null or k == _beaten_keeper:
			continue
		var kp: Vector3 = k.position + Vector3(0, 1.0, 0)
		var reach := 1.3 if k.dive_time <= 0.0 else 2.2
		var flat_d := Vector2(ball.position.x - kp.x, ball.position.z - kp.z).length()
		if flat_d < reach and ball.position.y < 2.6 and ball.speed() > 2.0 and last_touch and last_touch.team != k.team:
			var sp := ball.speed()
			var chance := 0.92 - sp * 0.012
			if k.team == 1:
				chance += (difficulty - 1) * 0.08
			chance -= max(0.0, abs(ball.position.z) - GW * 0.3) * 0.15
			if rng.randf() < chance:
				if sp < 22.0:
					_give(k)
					_keeper_hold = 0.0
				else:
					ball.vel = Vector3(-ball.vel.x * 0.35, abs(ball.vel.y) * 0.5 + 2.0, rng.randf_range(-8, 8))
					last_touch = k
				_drill_on_save()
				flash("Saved!", Color("#ffd24a"), 1.0)
				return
			else:
				# beaten: stop checking this shot
				_beaten_keeper = k
	# out of play
	var out : bool = abs(ball.position.x) > L / 2.0 + 0.3 or abs(ball.position.z) > W / 2.0 + 0.3
	if out:
		_out_of_play()
		return
	# picking the ball up
	if ball.position.y < 1.0 and ball.speed() < 22.0:
		var best: Person = null
		var bd := 0.9
		for p in players:
			if p.kick_cooldown > 0.0 or p.stunned > 0.0 or p.dive_time > 0.0:
				continue
			var d := Vector2(p.position.x - ball.position.x, p.position.z - ball.position.z).length()
			if d < bd:
				bd = d
				best = p
		if best:
			_give(best)


func _goal_scored(team: int) -> void:
	score[team] += 1
	if team == 0:
		stats.goals += 1
	state = "goal"
	state_time = 0.0
	_drill["concede"] = 1 - team
	Sfx.play("net")
	Sfx.play("cheer", 1.0, -3.0)
	Sfx.play("whistle")
	stadium.cheer()
	flash("GOAL!  " + str(team_cfgs[team].name), Color("#59ff8a") if team == 0 else Color("#ff6b6b"), 2.6)
	_drill_on_goal(team)


func _net_hold() -> void:
	var lim := L / 2.0 + 1.8
	if abs(ball.position.x) > lim:
		ball.position.x = sign(ball.position.x) * lim
		ball.vel *= Vector3(-0.2, 0.5, 0.5)


func _out_of_play() -> void:
	if drill != "":
		state = "drill_pause"
		state_time = 0.0
		ball.vel = Vector3.ZERO
		flash("Out of play", Color("#ffb020"), 1.0)
		_drill_result(false, "out")
		return
	var lt: int = last_touch.team if last_touch else 0
	var restart_team := 1 - lt
	var pos := ball.position
	var taker: Person
	if abs(pos.x) > L / 2.0:
		var defending_team := 1 if pos.x > 0 else 0
		if restart_team == defending_team:
			taker = keepers[defending_team]
			pos = Vector3(sign(pos.x) * (L / 2.0 - 2.0), 0, 0)
			flash("Goal kick", Color.WHITE, 1.0)
		else:
			taker = _nearest(teams[restart_team], pos, true)
			pos = Vector3(sign(pos.x) * (L / 2.0 - 0.3), 0, sign(pos.z) * (W / 2.0 - 0.3))
			flash("Corner", Color.WHITE, 1.0)
	else:
		taker = _nearest(teams[restart_team], pos, true)
		pos = Vector3(clamp(pos.x, -L / 2.0 + 1, L / 2.0 - 1), 0, sign(pos.z) * (W / 2.0 - 0.3))
		flash("Throw in", Color.WHITE, 1.0)
	taker.position = Vector3(pos.x, 0, pos.z)
	taker.vel = Vector3.ZERO
	taker.facing = (Vector3(0, 0, 0) - taker.position).normalized()
	_give(taker)
	if restart_team == 0:
		_select(taker)
	state = "restart"
	state_time = 0.0
	Sfx.play("whistle", 1.1, -6.0)


func _end_match() -> void:
	state = "done"
	Sfx.play("whistle")
	Sfx.play("whistle", 0.95)
	Sfx.crowd(false)
	Engine.time_scale = 1.0
	var tot: float = stats.possession[0] + stats.possession[1]
	var summary := {
		"type": "practice match" if practice else "match",
		"names": [team_cfgs[0].name, team_cfgs[1].name],
		"codes": [team_cfgs[0].code, team_cfgs[1].code],
		"tournament": cfg.get("tournament", false),
		"team_size": cfg.get("team_size", 5),
		"difficulty": difficulty,
		"score": score.duplicate(),
		"passes": stats.passes,
		"passes_done": stats.passes_done,
		"shots": stats.shots,
		"on_target": stats.on_target,
		"goals": score[0],
		"tackles": stats.tackles,
		"tackles_won": stats.tackles_won,
		"possession": int(round(100.0 * stats.possession[0] / tot)) if tot > 0 else 50,
		"mixups": stats.mixups.duplicate(),
		"presses": stats.presses.duplicate(),
	}
	Game.record_match(summary)
	finished.emit(summary)


func quit_now() -> void:
	Engine.time_scale = 1.0
	Sfx.crowd(false)


# ------------------------------------------------------------ camera

func _update_camera(delta: float) -> void:
	var focus := ball.position
	match cam_mode:
		"top":
			var want := Vector3(focus.x, 24.0 * clamp(L / 70.0, 0.8, 1.3), focus.z * 0.6 + 7.0)
			cam.position = cam.position.lerp(want, clamp(delta * 4.0, 0, 1))
			cam.look_at(Vector3(cam.position.x, 0, cam.position.z - 7.0), Vector3.UP)
		"first":
			if user:
				var eye := user.position + Vector3(0, 1.72, 0) + user.facing.normalized() * 0.15
				cam.position = cam.position.lerp(eye, clamp(delta * 14.0, 0, 1))
				var look := eye + user.facing.normalized() * 10.0 + Vector3(0, -1.2, 0)
				cam.look_at(look, Vector3.UP)
		_:
			var dist: float = 15.0 if drill != "" else 19.0 * clamp(L / 80.0, 0.8, 1.2)
			var want2 := Vector3(clamp(focus.x, -L / 2.0 + 6, L / 2.0 - 6), dist * 0.7, min(focus.z * 0.6 + dist * 1.05, W / 2.0 + 5.0))
			cam.position = cam.position.lerp(want2, clamp(delta * 3.0, 0, 1))
			cam.look_at(Vector3(cam.position.x, 0, focus.z * 0.6 - 2.0), Vector3.UP)


# ------------------------------------------------------------ HUD helpers

func hud_info() -> Dictionary:
	var charge := 0.0
	if _charge.id != "" and holder == user:
		charge = clamp(_charge.t / 0.9, 0.0, 1.0)
	return {
		"score": score, "clock": clock, "duration": duration, "state": state,
		"charge": charge, "charge_id": _charge.id,
		"hint": hint if (hints_on and practice and drill == "") else "",
		"flash": _flash if _flash_t > 0.0 else "", "flash_col": _flash_col,
		"drill": _drill, "cam": cam_mode, "slowmo": slowmo, "has_ball": holder == user and user != null,
		"defending": holder != null and user != null and holder.team != user.team,
	}


# ============================================================ drills

const DRILLS := {
	"passing": {"name": "Passing", "rounds": 12, "about": "Pass to the teammate who is showing. Ground pass with PASS (A), long ones with LOB (B)."},
	"through": {"name": "Through balls", "rounds": 8, "about": "Your striker makes a run. Play it into space ahead of him with THROUGH BALL (Y)."},
	"shooting": {"name": "Shooting", "rounds": 10, "about": "Beat the keeper. Hold SHOOT (X) for power, aim with the left stick. Hit the lit target for bonus points."},
	"finishing": {"name": "Shot types", "rounds": 9, "about": "Do the shot it asks for: normal SHOOT (X), FINESSE (R + X) or LOW DRIVEN (double tap X)."},
	"crossing": {"name": "Crossing and finishing", "rounds": 8, "about": "Run down the wing, CROSS with LOB (B), then SHOOT (X) as the ball reaches your striker."},
	"defending": {"name": "Defending", "rounds": 8, "about": "Stop the attacker. JOCKEY (ZL) to stay in front, TACKLE with B, SLIDE with X."},
}


func _drill_setup() -> void:
	_drill = {"id": drill, "round": 0, "rounds": DRILLS[drill].rounds, "score": 0, "made": 0, "log": [], "need": "", "msg": "", "wrong": 0}
	match drill:
		"passing":
			var me := _new_person(0, 9, false)
			for i in 4:
				_new_person(0, i + 1, false)
			_select(me)
		"through":
			_select(_new_person(0, 6, false))
			_new_person(0, 8, false)
			_new_person(1, 1, false)
			_new_person(1, 2, false)
		"shooting", "finishing":
			_select(_new_person(0, 9, false))
			_new_person(1, 0, true)
			_target_meshes_build()
		"crossing":
			_select(_new_person(0, 7, false))
			_new_person(0, 9, false)
			_new_person(1, 0, true)
			_new_person(1, 3, false)
		"defending":
			_select(_new_person(0, 3, false))
			_new_person(1, 9, false)
			_new_person(0, 0, true)
	for p in players:
		p.set_meta("frozen", false)
	_drill.me = user
	_drill_next()


func _target_meshes_build() -> void:
	var gx := L / 2.0 + 0.05
	for z in [-1.0, 1.0]:
		for y in [0.0, 1.0]:
			var mi := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.42
			t.outer_radius = 0.55
			mi.mesh = t
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("#ffd24a")
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = m
			mi.rotation_degrees = Vector3(0, 0, 90)
			mi.position = Vector3(gx, 0.55 + y * (GH - 1.15), z * (GW / 2.0 - 0.7))
			mi.visible = false
			add_child(mi)
			_target_meshes.append(mi)


func _drill_next() -> void:
	if state == "done":
		return
	if _drill.round >= _drill.rounds:
		_drill_finish()
		return
	_drill.round += 1
	_drill.need = ""
	_drill.msg = ""
	_drill.t = 0.0
	state = "kickoff"
	state_time = 0.0
	holder = null
	ball.vel = Vector3.ZERO
	for p in players:
		p.vel = Vector3.ZERO
		p.slide_time = 0.0
		p.dive_time = 0.0
		p.stunned = 0.0
		if p.has_meta("run_to"):
			p.remove_meta("run_to")
			p.remove_meta("run_time")
	var me: Person = _drill.me
	_select(me)
	match drill:
		"passing":
			me.position = Vector3(10, 0, 0)
			me.facing = Vector3(1, 0, 0)
			var mates := []
			for p in teams[0]:
				if p != me:
					mates.append(p)
			var spots := [Vector3(24, 0, -10), Vector3(30, 0, 12), Vector3(-6, 0, 14), Vector3(2, 0, -20)]
			for i in mates.size():
				var s: Vector3 = spots[(i + _drill.round) % spots.size()]
				mates[i].position = s + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
				mates[i].facing = (me.position - mates[i].position).normalized()
				mates[i].set_meta("frozen", true)
				mates[i].set_selected(false)
			var tgt: Person = mates[rng.randi() % mates.size()]
			_drill.target = tgt
			tgt.set_selected(true, Color("#ffd24a"))
			var far := tgt.position.distance_to(me.position) > 22.0
			_drill.need = "lob" if far else "pass"
			_drill.msg = "Pass to number %d with %s" % [tgt.number, Game.prompt(_drill.need)]
			_give(me)
		"through":
			me.position = Vector3(5, 0, rng.randf_range(-10, 10))
			me.facing = Vector3(1, 0, 0)
			var st: Person = teams[0][1]
			st.position = Vector3(18, 0, rng.randf_range(-12, 12))
			st.set_meta("frozen", false)
			st.set_meta("run_to", Vector3(L / 2.0 - 8, 0, st.position.z * 0.6))
			st.set_meta("run_time", 6.0)
			for i in teams[1].size():
				var d: Person = teams[1][i]
				d.position = Vector3(24 + i * 3, 0, st.position.z + (4 if i == 0 else -6))
				d.set_meta("frozen", true)
			_drill.need = "through"
			_drill.target = st
			_drill.msg = "Your striker is running: %s now" % Game.prompt("through")
			_give(me)
		"shooting", "finishing":
			me.position = Vector3(L / 2.0 - rng.randf_range(15, 24), 0, rng.randf_range(-10, 10))
			me.facing = (goal_pos(0) - me.position).normalized()
			keepers[1].position = Vector3(L / 2.0 - 0.9, 0, 0)
			var idx := rng.randi() % 4
			for i in _target_meshes.size():
				_target_meshes[i].visible = i == idx
			_drill.target_pos = _target_meshes[idx].position
			if drill == "finishing":
				var kinds := ["normal", "finesse", "low"]
				_drill.kind = kinds[(_drill.round - 1) % 3]
				_drill.msg = {"normal": "SHOOT: hold X for power, release", "finesse": "FINESSE: hold R, then press X", "low": "LOW DRIVEN: tap X twice quickly"}[_drill.kind]
			else:
				_drill.kind = ""
				_drill.msg = "%s: hold for power, aim at the lit target" % Game.prompt("shoot")
			_drill.need = "shoot"
			_give(me)
		"crossing":
			me.position = Vector3(18, 0, -W / 2.0 + 5)
			me.facing = Vector3(1, 0, 0)
			var st2: Person = teams[0][1]
			st2.position = Vector3(30, 0, 4)
			st2.set_meta("run_to", Vector3(L / 2.0 - 9, 0, rng.randf_range(-3, 4)))
			st2.set_meta("run_time", 12.0)
			keepers[1].position = Vector3(L / 2.0 - 0.9, 0, 0)
			var dfd: Person = teams[1][1]
			dfd.position = Vector3(L / 2.0 - 12, 0, 6)
			_drill.need = "lob"
			_drill.stage = "cross"
			_drill.striker = st2
			_drill.winger = me
			_drill.msg = "Run to the byline, then CROSS with %s" % Game.prompt("lob")
			_select(me)
			_give(me)
		"defending":
			var att: Person = teams[1][0]
			att.position = Vector3(-10, 0, rng.randf_range(-12, 12))
			att.facing = Vector3(-1, 0, 0)
			me.position = Vector3(-28, 0, att.position.z * 0.5)
			me.facing = Vector3(1, 0, 0)
			keepers[0].position = Vector3(-L / 2.0 + 0.9, 0, 0)
			_drill.need = "lob"
			_drill.msg = "Stop him: %s to stay close, %s to tackle" % [Game.prompt("jockey"), Game.prompt("lob")]
			_give(att)
			_select(me)


func _drill_tick(delta: float) -> void:
	if drill == "":
		return
	_drill.t = _drill.get("t", 0.0) + delta
	# wrong buttons: anything that is not part of this drill's job
	for id in Game.pressed_actions():
		stats.presses[id] = int(stats.presses.get(id, 0)) + 1
		var allowed := ["sprint", "jockey", "finesse", "switch", "pause"]
		var need: String = _drill.get("need", "")
		if drill == "defending":
			allowed += ["lob", "shoot", "pass"]
		if drill == "crossing" and _drill.get("stage", "") == "finish":
			need = "shoot"
		if need != "" and id != need and not (id in allowed):
			_drill.wrong += 1
			Game.add_mixup(need, id)
			stats.mixups["%s|%s" % [need, id]] = int(stats.mixups.get("%s|%s" % [need, id], 0)) + 1
			flash("Wrong button: that was %s. You need %s" % [Game.prompt(id), Game.prompt(need)], Color("#ff6b6b"), 2.0)
			Sfx.play("buzz")
	match drill:
		"crossing":
			if _drill.stage == "finish" and holder == null:
				var st: Person = _drill.striker
				if st.position.distance_to(ball.position) > 3.5 and ball.on_ground() and _drill.t > 4.0:
					_drill_result(false, "missed the cross")
		"defending":
			var att: Person = teams[1][0]
			if holder == att and att.position.x < -L / 2.0 + 18.0 and _drill.t > 0.5 and not _drill.get("shot", false):
				_drill.shot = true
				do_shot(att, 0.6, "normal")
			if _drill.t > 14.0:
				_drill_result(true, "held him up")
		"through":
			if _drill.t > 9.0 and state == "play":
				_drill_result(false, "too slow")
		"passing":
			if _drill.t > 8.0 and holder == user:
				_drill_result(false, "too slow")
	if holder == null and ball.speed() < 0.3 and _drill.t > 1.5 and state == "play" and drill in ["passing", "through", "shooting", "finishing"]:
		_drill_result(false, "the ball stopped")


func _drill_on_receive(p: Person) -> void:
	if drill == "":
		return
	match drill:
		"passing":
			if p == _drill.get("target"):
				_drill_result(true, "good pass")
			else:
				_drill_result(false, "wrong teammate")
		"through":
			if p == _drill.get("target") and p.position.x > 22.0:
				_drill_result(true, "into his run")
		"defending":
			if p.team == 0:
				_drill_result(true, "ball won", 2)
		"crossing":
			if p == _drill.get("striker") and _drill.stage == "finish":
				# trapped it instead of finishing first time: still allow a shot
				_drill.msg = "Now %s!" % Game.prompt("shoot")
				_select(p)


func _drill_on_shot(p: Person, kind: String, target: Vector3) -> void:
	if drill == "":
		return
	if drill == "crossing" and p == _drill.get("striker"):
		_drill.stage = "shot"
	if drill in ["shooting", "finishing"] and p == user:
		_drill.shot_kind = kind
		var tp: Vector3 = _drill.get("target_pos", Vector3.ZERO)
		_drill.on_target_spot = Vector2(target.z - tp.z, target.y - tp.y).length() < 0.9
		_drill.t = 0.0
	if drill == "crossing" and p == _drill.get("winger"):
		pass


func _drill_on_goal(team: int) -> void:
	if drill == "":
		return
	match drill:
		"shooting", "finishing":
			var pts := 2
			var note := "goal"
			if _drill.get("on_target_spot", false):
				pts += 2
				note = "goal in the target!"
			if drill == "finishing":
				if _drill.get("shot_kind", "") == _drill.kind:
					pts += 2
					note += " right shot type"
				else:
					note += " (wrong shot type)"
					Game.add_mixup({"normal": "shoot", "finesse": "finesse", "low": "shoot"}[_drill.kind], "shoot")
			_drill_result(true, note, pts)
		"crossing":
			_drill_result(true, "great finish", 3)
		"defending":
			_drill_result(false, "he scored")


func _drill_on_save() -> void:
	if drill in ["shooting", "finishing", "crossing"]:
		_drill_result(false, "saved")
	elif drill == "defending":
		_drill_result(true, "keeper saved it")


func _drill_on_tackle(won: bool) -> void:
	if drill == "defending" and won:
		_drill_result(true, "tackle won", 2)


func _drill_result(ok: bool, note: String, pts: int = 1) -> void:
	if drill == "" or state in ["drill_pause", "goal", "done"]:
		if state == "goal" and drill != "":
			_drill.log.append({"ok": ok, "note": note})
			if ok:
				_drill.score += pts
				_drill.made += 1
		return
	_drill.log.append({"ok": ok, "note": note})
	if ok:
		_drill.score += pts
		_drill.made += 1
		flash("✔ " + note.capitalize(), Color("#59ff8a"), 1.2)
		Sfx.play("beep")
	else:
		flash("✘ " + note.capitalize(), Color("#ff6b6b"), 1.2)
	state = "drill_pause"
	state_time = 0.0
	for p in players:
		p.set_selected(p == user)


func _drill_finish() -> void:
	state = "done"
	Sfx.crowd(false)
	Engine.time_scale = 1.0
	var res := {"type": "drill", "drill": drill, "name": DRILLS[drill].name, "score": _drill.score,
		"made": _drill.made, "rounds": _drill.rounds, "wrong": _drill.wrong, "mixups": stats.mixups.duplicate()}
	Game.record_drill(drill, int(_drill.score), {"made": _drill.made, "rounds": _drill.rounds, "wrong": _drill.wrong})
	finished.emit(res)


func _process(_delta: float) -> void:
	# crossing drill: once the cross is away, you control the striker
	if drill == "crossing" and state == "play" and _drill.get("stage", "") == "cross" and holder == null and last_touch == _drill.get("winger") and ball.position.y > 0.5:
		_drill.stage = "finish"
		_drill.need = "shoot"
		_drill.msg = "Ball's coming: %s as it arrives" % Game.prompt("shoot")
		_select(_drill.striker)
		_drill.t = 0.0


func _turn(from: Vector3, to: Vector3, t: float) -> Vector3:
	var v := from.lerp(to, clamp(t, 0.0, 1.0))
	v.y = 0.0
	if v.length() < 0.01:
		return to if to.length() > 0.01 else Vector3(1, 0, 0)
	return v.normalized()
