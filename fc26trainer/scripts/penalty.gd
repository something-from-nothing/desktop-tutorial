class_name Penalty
extends Node3D
## Penalties seen from behind the taker. Aim with the left stick, hold
## SHOOT for power, release. The pulsing ring is a timing helper for this
## trainer: FC 26's own penalty timing is not confirmed (check Button Help).
## In a shootout you also go in goal: dive with the right stick.

signal finished(result: Dictionary)

var mode := "practice"   # practice or shootout
var difficulty := 1
var stadium: Stadium
var ball: Ball
var taker: Person
var keeper: Person
var cam: Camera3D
var rng := RandomNumberGenerator.new()
var spot := Vector3.ZERO
var goal_x := 52.5
const GW := 7.32
const GH := 2.44

var phase := "aim"   # aim, flight, done, cpu_runup, cpu_flight, pause
var phase_t := 0.0
var aim := Vector2.ZERO   # x across goal (-1..1), y height (0..1)
var power := 0.0
var charging := false
var ring := 0.0
var kick_no := 0
var practice_total := 10
var target := Vector2.ZERO
var results := [[], []]   # shootout marks: true scored / false missed, [you, cpu]
var user_turn := true
var last_msg := ""
var last_msg_col := Color.WHITE
var practice_points := 0
var practice_log := []
var dive_dir := 0.0
var dive_t := -1.0
var cpu_aim := Vector3.ZERO
var keeper_guess := 0.0
var _shot_info := {}


var team_cfgs: Array = []


func start(p_mode: String, p_difficulty: int, p_teams: Array = []) -> void:
	team_cfgs = p_teams
	rng.randomize()
	mode = p_mode
	difficulty = p_difficulty
	stadium = Stadium.new()
	add_child(stadium)
	stadium.build(105, 68, GW, GH)
	goal_x = 52.5
	spot = Vector3(goal_x - 11.0, 0, 0)
	ball = Ball.new()
	add_child(ball)
	taker = Person.new()
	taker.setup(0, 9, "Okafor", Color("#1e5fbf"), Color.WHITE, Color.WHITE, false, 909)
	add_child(taker)
	keeper = Person.new()
	keeper.setup(1, 1, "Varga", Color("#b3122e"), Color("#111"), Color("#111"), true, 101)
	add_child(keeper)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	Sfx.crowd(true)
	_next_kick()


func _set_sides() -> void:
	# your kick: you are blue, their keeper red. Their kick: swap the kits.
	taker.queue_free()
	keeper.queue_free()
	taker = Person.new()
	keeper = Person.new()
	var tu: Dictionary = team_cfgs[0] if team_cfgs.size() > 0 else {}
	var tc: Dictionary = team_cfgs[1] if team_cfgs.size() > 1 else {}
	if user_turn:
		if tu.is_empty():
			taker.setup(0, 7 + kick_no % 4, ["Okafor", "Mensah", "Doyle", "Hollis", "Kearns"][kick_no % 5], Color("#1e5fbf"), Color.WHITE, Color.WHITE, false, 900 + kick_no)
		else:
			var w: Dictionary = tu.squad[10 - (kick_no % 10)]
			taker.setup(0, int(w.number), str(w.last), tu.shirt, tu.trim, tu.shorts, false, int(w.seed), int(w.skin), str(tu.get("pattern", "plain")))
		if tc.is_empty():
			keeper.setup(1, 1, "Varga", Color("#b3122e"), Color("#111"), Color("#111"), true, 101)
		else:
			var k: Dictionary = tc.squad[0]
			keeper.setup(1, 1, str(k.last), tc.shirt, tc.trim, tc.shorts, true, int(k.seed), int(k.skin), "plain")
	else:
		if tc.is_empty():
			taker.setup(1, 9 + kick_no % 3, ["Novak", "Rosales", "Tunde", "Pryce", "Lindqvist"][kick_no % 5], Color("#b3122e"), Color("#111"), Color("#111"), false, 700 + kick_no)
		else:
			var w2: Dictionary = tc.squad[10 - (kick_no % 10)]
			taker.setup(1, int(w2.number), str(w2.last), tc.shirt, tc.trim, tc.shorts, false, int(w2.seed), int(w2.skin), str(tc.get("pattern", "plain")))
		if tu.is_empty():
			keeper.setup(0, 1, "Whitlock", Color("#1e5fbf"), Color.WHITE, Color.WHITE, true, 11)
		else:
			var k2: Dictionary = tu.squad[0]
			keeper.setup(0, 1, str(k2.last), tu.shirt, tu.trim, tu.shorts, true, int(k2.seed), int(k2.skin), "plain")
		keeper.set_selected(true)
	add_child(taker)
	add_child(keeper)


func _next_kick() -> void:
	if mode == "practice" and kick_no >= practice_total:
		_finish()
		return
	if mode == "shootout" and _shootout_over():
		_finish()
		return
	kick_no += 1
	if mode == "shootout":
		user_turn = results[0].size() <= results[1].size()
	else:
		user_turn = true
	_set_sides()
	ball.position = spot + Vector3(0, Ball.R, 0)
	ball.vel = Vector3.ZERO
	ball.curl = 0
	taker.position = spot - Vector3(2.5, 0, 0.8)
	taker.facing = Vector3(1, 0, 0)
	keeper.position = Vector3(goal_x - 0.4, 0, 0)
	keeper.facing = Vector3(-1, 0, 0)
	keeper.dive_time = 0.0
	power = 0.0
	charging = false
	aim = Vector2.ZERO
	dive_dir = 0.0
	dive_t = -1.0
	phase_t = 0.0
	if mode == "practice":
		target = Vector2(rng.randf_range(-0.85, 0.85), rng.randf_range(0.15, 0.8))
	if user_turn:
		phase = "aim"
	else:
		phase = "cpu_runup"
		# the computer picks a spot; harder levels go for the corners more
		var corner := 0.55 + 0.12 * difficulty
		var z := rng.randf_range(-1.0, 1.0)
		if abs(z) < 0.4 and rng.randf() < corner:
			z = sign(z if z != 0 else 1.0) * rng.randf_range(0.6, 0.95)
		cpu_aim = Vector3(goal_x, rng.randf_range(0.2, 2.0), z * (GW / 2.0 - 0.3))


func _shootout_over() -> bool:
	var a: int = results[0].count(true)
	var b: int = results[1].count(true)
	var na: int = results[0].size()
	var nb: int = results[1].size()
	if na <= 5 and nb <= 5:
		# someone can no longer catch up
		if a + (5 - na) < b or b + (5 - nb) < a:
			return true
		return na == 5 and nb == 5 and a != b
	return na == nb and a != b


func _physics_process(delta: float) -> void:
	phase_t += delta
	ring = fmod(ring + delta * 1.4, 1.0)
	match phase:
		"aim":
			var s := Game.left_stick()
			aim.x = clamp(aim.x + s.x * delta * 1.6, -1.0, 1.0)
			aim.y = clamp(aim.y - s.y * delta * 1.2, 0.0, 1.0)
			if Game.just_pressed("shoot"):
				charging = true
				power = 0.0
			if charging:
				power = min(1.0, power + delta / 1.1)
			if charging and Game.just_released("shoot"):
				charging = false
				_user_shoot()
			for id in Game.pressed_actions():
				if id in ["pass", "lob", "through"]:
					Game.add_mixup("shoot", id)
					_msg("Penalties use %s, not %s" % [Game.prompt("shoot"), Game.prompt(id)], Color("#ff6b6b"))
					Sfx.play("buzz")
		"flight", "cpu_flight":
			ball.step(delta)
			_keeper_motion(delta)
			_check_outcome()
		"cpu_runup":
			var rs := Game.right_stick()
			if rs.length() > 0.5 and dive_t < 0.0:
				dive_t = phase_t
				# you look out from the goal, so screen right is the keeper's -Z
				dive_dir = -sign(rs.x)
				if abs(rs.x) < 0.35:
					dive_dir = 0.0
			taker.position = taker.position.move_toward(spot - Vector3(0.4, 0, 0.3), delta * 2.6)
			taker.vel = Vector3(2.6, 0, 0)
			if phase_t > 1.3:
				taker.vel = Vector3.ZERO
				# dive early and a good taker sends it the other way
				if dive_t >= 0.0 and dive_t < 0.7 and rng.randf() < 0.35 + 0.15 * difficulty:
					cpu_aim.z = -dive_dir * abs(cpu_aim.z) if dive_dir != 0.0 else cpu_aim.z
				_kick_to(cpu_aim, 22.0 + difficulty * 2.0)
				phase = "cpu_flight"
				phase_t = 0.0
		"pause":
			ball.step(delta)
			_keeper_motion(delta)
			if phase_t > 1.8:
				_next_kick()
	if phase == "cpu_flight" and dive_t < 0.0:
		var rs2 := Game.right_stick()
		if rs2.length() > 0.5:
			dive_t = 99.0
			dive_dir = -sign(rs2.x) if abs(rs2.x) > 0.35 else 0.0
	taker.animate(delta)
	keeper.animate(delta)
	_camera(delta)


func _user_shoot() -> void:
	var timing : float = 1.0 - abs(ring - 0.5) * 2.0   # 1 = perfect
	var z := aim.x * (GW / 2.0 - 0.25)
	var y := 0.2 + aim.y * (GH - 0.4)
	var err : float = 0.15 + max(0.0, power - 0.75) * 2.2 + (1.0 - timing) * 0.45
	if power < 0.3:
		err += 0.2
	z += rng.randf_range(-1, 1) * err
	y += rng.randf_range(-0.3, 1.0) * err + max(0.0, power - 0.85) * 2.0
	var speed := 14.0 + power * 16.0
	_shot_info = {"aim": aim, "power": power, "timing": timing, "z": z, "y": y}
	_kick_to(Vector3(goal_x, y, z), speed)
	# their keeper guesses a side
	var guess_right := 0.33 + 0.1 * difficulty
	var real_side : float = sign(z) if abs(z) > 0.9 else 0.0
	if rng.randf() < guess_right:
		keeper_guess = real_side
	else:
		var opts := [-1.0, 0.0, 1.0]
		opts.erase(real_side)
		keeper_guess = opts[rng.randi() % opts.size()]
	phase = "flight"
	phase_t = 0.0


func _kick_to(t: Vector3, speed: float) -> void:
	var flat := t - ball.position
	flat.y = 0
	var tt := flat.length() / speed
	var v := flat.normalized() * speed
	v.y = (t.y - Ball.R) / tt + 0.5 * 9.81 * tt
	ball.kick(v)
	Sfx.play("kick")


func _keeper_motion(delta: float) -> void:
	var dir := keeper_guess if phase in ["flight", "pause"] and user_turn else dive_dir
	var started := phase_t > 0.08 if user_turn else dive_t >= 0.0
	if started and dir != 0.0:
		keeper.dive_time = 1.0
		keeper.dive_dir = dir
		keeper.position.z = move_toward(keeper.position.z, dir * 2.6, delta * 7.0)


func _check_outcome() -> void:
	var crossed := ball.position.x >= goal_x - 0.4
	if not crossed:
		if phase_t > 3.0:
			_resolve(false, "missed")
		return
	var z := ball.position.z
	var y := ball.position.y
	var in_frame: bool = abs(z) < GW / 2.0 and y < GH
	var saved := false
	if in_frame:
		var reach := 1.0 + (1.6 if keeper.dive_time > 0.0 else 0.0)
		var kz := keeper.position.z
		if abs(z - kz) < reach and y < 2.3:
			var chance : float = 0.75 - abs(z) * 0.05
			if not user_turn:
				chance = 0.85
			saved = rng.randf() < chance
	if saved:
		ball.vel = Vector3(-ball.vel.x * 0.3, 3.0, rng.randf_range(-6, 6))
		_resolve(false, "saved")
	elif in_frame:
		_resolve(true, "goal")
	else:
		_resolve(false, "over" if y >= GH else "wide")


func _resolve(scored: bool, how: String) -> void:
	phase = "pause"
	phase_t = 0.0
	var st: Dictionary = Game.data.stats.penalties
	if user_turn:
		st.taken = int(st.taken) + 1
		var zi := clampi(int((_shot_info.get("z", 0.0) / (GW / 2.0) + 1.0) * 1.5), 0, 2)
		var yi := clampi(int(_shot_info.get("y", 0.0) / GH * 3.0), 0, 2)
		var grid: Array = st.grid
		grid[yi * 3 + zi] = int(grid[yi * 3 + zi]) + 1
		if scored:
			st.scored = int(st.scored) + 1
			Sfx.play("net")
			Sfx.play("cheer", 1.0, -4.0)
			stadium.cheer()
		else:
			if how == "saved":
				st.saved = int(st.saved) + 1
			else:
				st.missed = int(st.missed) + 1
			st.miss_where[how if how != "missed" else "wide"] = int(st.miss_where.get(how if how != "missed" else "wide", 0)) + 1
		if mode == "practice":
			var aim_score := 0
			var ad := Vector2(_shot_info.get("aim", Vector2.ZERO).x - target.x, _shot_info.get("aim", Vector2.ZERO).y - target.y).length()
			aim_score = int(round(clamp(1.0 - ad, 0.0, 1.0) * 40))
			var p: float = _shot_info.get("power", 0.0)
			var power_score := int(round(clamp(1.0 - abs(p - 0.62) / 0.4, 0.0, 1.0) * 30))
			var timing_score := int(round(float(_shot_info.get("timing", 0.0)) * 30))
			var total := aim_score + power_score + timing_score + (20 if scored else 0)
			practice_points += total
			practice_log.append({"scored": scored, "how": how, "aim": aim_score, "power": power_score, "timing": timing_score})
			_msg("%s   aim %d/40  power %d/30  timing %d/30" % [how.to_upper(), aim_score, power_score, timing_score], Color("#59ff8a") if scored else Color("#ffb020"))
		else:
			results[0].append(scored)
			_msg("GOAL!" if scored else how.to_upper() + "!", Color("#59ff8a") if scored else Color("#ff6b6b"))
	else:
		st.faced = int(st.faced) + 1
		if not scored:
			st.stopped = int(st.stopped) + 1
			if how == "saved":
				stadium.cheer()
				Sfx.play("cheer", 1.1, -4.0)
		else:
			Sfx.play("net")
		results[1].append(scored)
		_msg("They scored" if scored else ("YOU SAVED IT!" if how == "saved" else "They missed: " + how), Color("#ff6b6b") if scored else Color("#59ff8a"))
	Game.save()


func _msg(t: String, c: Color) -> void:
	last_msg = t
	last_msg_col = c


func _finish() -> void:
	phase = "done"
	Sfx.crowd(false)
	var res := {"type": "penalties", "mode": mode}
	if mode == "practice":
		res.score = practice_points
		res.log = practice_log
		Game.record_drill("penalty_practice", practice_points, {"kicks": practice_log.size()})
	else:
		res.you = results[0].count(true)
		res.cpu = results[1].count(true)
		res.marks = results
		Game.record_drill("penalty_shootout", 1 if res.you > res.cpu else 0, {"you": res.you, "cpu": res.cpu})
	finished.emit(res)


func _camera(delta: float) -> void:
	var want: Vector3
	var look: Vector3
	if user_turn:
		want = spot + Vector3(-6.5, 2.1, 0)
		look = Vector3(goal_x, 1.0, 0)
	else:
		want = Vector3(goal_x + 3.5, 2.0, 0)
		look = spot + Vector3(0, 0.8, 0)
	cam.position = cam.position.lerp(want, clamp(delta * 5.0, 0, 1)) if cam.position != Vector3.ZERO else want
	cam.look_at(look, Vector3.UP)


func hud_info() -> Dictionary:
	return {"phase": phase, "aim": aim, "power": power, "charging": charging, "ring": ring, "msg": last_msg,
		"msg_col": last_msg_col, "mode": mode, "kick": kick_no, "total": practice_total, "results": results,
		"user_turn": user_turn, "target": target, "points": practice_points}


## Where a point on the goal face lands on screen, for the aim reticle.
func goal_to_screen(a: Vector2) -> Vector2:
	var p := Vector3(goal_x, 0.2 + a.y * (GH - 0.4), a.x * (GW / 2.0 - 0.25))
	return cam.unproject_position(p)
