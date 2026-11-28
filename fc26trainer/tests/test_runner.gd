extends Node
## Automated tests with a simulated controller (Game.fake / fake sticks).
## Run: godot --headless --fixed-fps 60 res://tests/test.tscn
## Prints PASS/FAIL lines and quits with exit code 1 on any failure.

var failures := 0
var log_lines := []


func ok(cond: bool, what: String) -> void:
	if cond:
		print("PASS  ", what)
	else:
		print("FAIL  ", what)
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(id: String, hold_frames: int = 3) -> void:
	Game.fake[id] = true
	await frames(hold_frames)
	Game.fake[id] = false
	await frames(2)


func _ready() -> void:
	Game.data = Game.default_data()
	Game.data.calibrated = true
	Game.data.muted = true
	Game._rebuild_label_map()
	await _test_steam_ids()
	await _test_tournaments()
	await _test_match(3)
	await _test_match(5)
	await _test_match(7)
	for id in Footy.DRILLS.keys():
		await _test_drill(id)
	await _test_penalties("practice")
	await _test_penalties("shootout")
	await _test_menus()
	print("\nFAILURES: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _test_steam_ids() -> void:
	ok(SteamLaunch.game_id(0x9a3b2c1d) == "11113525008566059008", "Steam game id maths for a high app id")
	ok(SteamLaunch.game_id(1) == "4328521728", "Steam game id maths for app id 1")
	# a made up shortcuts.vdf with one entry
	var b := PackedByteArray()
	var put_str := func(s: String):
		b.append_array(s.to_utf8_buffer())
		b.append(0)
	b.append(0); put_str.call("shortcuts")
	b.append(0); put_str.call("0")
	b.append(2); put_str.call("appid"); var tmp := PackedByteArray(); tmp.resize(4); tmp.encode_u32(0, 0x9a3b2c1d); b.append_array(tmp)
	b.append(1); put_str.call("AppName"); put_str.call("FC26 Trainer")
	b.append(1); put_str.call("Exe"); put_str.call("\"C:\\Users\\x\\FC26 Trainer.exe\"")
	b.append(0); put_str.call("tags"); b.append(8)
	b.append(8)
	b.append(8); b.append(8)
	var entries := SteamLaunch.parse_shortcuts(b)
	ok(entries.size() == 1 and int(entries[0].appid) == 0x9a3b2c1d and str(entries[0].exe).contains("FC26 Trainer.exe"), "Reads a Steam shortcuts.vdf entry")


func _test_match(size: int) -> void:
	var f := Footy.new()
	add_child(f)
	f.start({"team_size": size, "minutes": 1, "difficulty": 1, "camera": "broadcast", "practice": true, "hints": true})
	ok(f.teams[0].size() == size and f.teams[1].size() == size, "%d a side: both teams on the pitch" % size)
	await frames(80)
	ok(f.state == "play", "%d a side: kick off happened" % size)
	# attack: run right, pass, then shoot when near goal
	var t := 0
	var shots_before: int = f.stats.shots
	while t < 2400 and f.state != "done":
		Game.fake_left = Vector2(1, 0.0)
		Game.fake["sprint"] = true
		if f.holder == f.user and f.user.position.x > f.L * 0.2:
			Game.fake["shoot"] = true
			await frames(20)
			Game.fake["shoot"] = false
			await frames(18)
		elif f.holder == f.user and t % 200 == 100:
			await press("pass", 8)
		elif f.holder != null and f.holder.team == 1 and t % 60 == 0:
			await press("lob")
		elif t % 300 == 150:
			await press("switch")
		else:
			await frames(1)
		if t % 900 == 450:
			Game.fake["UP"] = true
			await frames(2)
			Game.fake["UP"] = false
		t += 1
	Game.fake = {}
	Game.fake_left = Vector2.ZERO
	if f.stats.shots == shots_before and f.state == "play":
		# the simple test bot never got close: put it through on goal
		f.user.position = Vector3(f.L * 0.3, 0, 0)
		f._give(f.user)
		Game.fake_left = Vector2(1, 0)
		await press("shoot", 18)
		await frames(20)
		Game.fake_left = Vector2.ZERO
	print("      %d a side stats: %s  score %s" % [size, JSON.stringify({"passes": f.stats.passes, "done": f.stats.passes_done, "shots": f.stats.shots, "on": f.stats.on_target, "tackles": f.stats.tackles}), str(f.score)])
	ok(f.stats.shots > shots_before, "%d a side: you can shoot" % size)
	ok(f.stats.passes > 0, "%d a side: you can pass" % size)
	ok(f.stats.possession[1] > 0.0, "%d a side: the computer team gets the ball too" % size)
	# finish the match quickly
	f.clock = f.duration - 0.1
	var got := [false]
	f.finished.connect(func(_r): got[0] = true)
	await frames(260)
	ok(got[0] and f.state == "done", "%d a side: full time and stats saved" % size)
	f.queue_free()
	await frames(2)


func _test_drill(id: String) -> void:
	var f := Footy.new()
	add_child(f)
	f.start({"drill": id, "difficulty": 1})
	var done := [false, {}]
	f.finished.connect(func(r): done[0] = true; done[1] = r)
	var t := 0
	while not done[0] and t < 9000:
		var me: Person = f.user
		match id:
			"passing":
				if f.holder == me and f.state == "play":
					var tg: Person = f._drill.target
					var dir := (tg.position - me.position).normalized()
					Game.fake_left = Vector2(dir.x, dir.z)
					await press(f._drill.need, 10)
				else:
					await frames(1)
			"through":
				if f.holder == me and f.state == "play":
					Game.fake_left = Vector2(1, 0)
					await press("through", 12)
				else:
					await frames(1)
			"shooting", "finishing":
				if f.holder == me and f.state == "play":
					var g := Vector3(f.L / 2.0, 0, 0) - me.position
					Game.fake_left = Vector2(0.3, -0.5 if me.position.z > 0 else 0.5)
					var kind: String = f._drill.get("kind", "")
					if kind == "low":
						await press("shoot", 4)
						await press("shoot", 3)
					elif kind == "finesse":
						Game.fake["finesse"] = true
						await press("shoot", 14)
						await frames(14)
						Game.fake["finesse"] = false
					else:
						await press("shoot", 16)
						await frames(14)
				else:
					await frames(1)
			"crossing":
				if f.state == "play" and f._drill.get("stage", "") == "cross" and f.holder == me:
					if me.position.x < f.L / 2.0 - 10:
						Game.fake_left = Vector2(1, 0)
						Game.fake["sprint"] = true
						await frames(1)
					else:
						Game.fake["sprint"] = false
						Game.fake_left = Vector2(0.2, 1)
						await press("lob", 10)
				elif f.state == "play" and f._drill.get("stage", "") in ["finish"]:
					Game.fake_left = Vector2.ZERO
					if f.ball.position.distance_to(f.user.position + Vector3(0, 1, 0)) < 2.2 or f.holder == f.user:
						await press("shoot", 6)
					else:
						await frames(1)
				else:
					await frames(1)
			"defending":
				var att: Person = f.teams[1][0]
				var to := att.position - me.position
				Game.fake_left = Vector2(to.x, to.z).normalized()
				Game.fake["jockey"] = to.length() < 4.0
				if to.length() < 1.8:
					await press("lob", 3)
				else:
					await frames(1)
		t += 1
	Game.fake = {}
	Game.fake_left = Vector2.ZERO
	var r: Dictionary = done[1]
	print("      drill %s: %s" % [id, JSON.stringify({"score": r.get("score"), "made": r.get("made"), "rounds": r.get("rounds"), "wrong": r.get("wrong")})])
	ok(done[0], "Drill %s runs to the end" % id)
	ok(int(r.get("made", 0)) > 0, "Drill %s can be passed with the right buttons" % id)
	f.queue_free()
	await frames(2)


func _test_penalties(mode: String) -> void:
	var p := Penalty.new()
	add_child(p)
	p.start(mode, 1)
	var done := [false, {}]
	p.finished.connect(func(r): done[0] = true; done[1] = r)
	var t := 0
	while not done[0] and t < 20000:
		if p.phase == "aim" and p.phase_t > 0.3:
			Game.fake_left = Vector2(0.8 if t % 2 == 0 else -0.8, -0.3)
			await frames(12)
			Game.fake_left = Vector2.ZERO
			Game.fake["shoot"] = true
			await frames(40)
			Game.fake["shoot"] = false
			await frames(2)
		elif p.phase == "cpu_runup" and p.phase_t > 0.9:
			Game.fake_right = Vector2(1 if randf() < 0.5 else -1, 0)
			await frames(4)
			Game.fake_right = Vector2.ZERO
		else:
			await frames(1)
		t += 1
	Game.fake = {}
	var r: Dictionary = done[1]
	print("      penalties %s: %s" % [mode, JSON.stringify(r).substr(0, 200)])
	ok(done[0], "Penalties %s finish" % mode)
	if mode == "practice":
		ok(int(r.get("score", 0)) > 0 and r.log.size() == 10, "Penalty practice scores 10 kicks")
	else:
		ok(r.marks[0].size() >= 3 and r.marks[1].size() >= 3, "Shootout: both sides took kicks (%d v %d)" % [r.marks[0].size(), r.marks[1].size()])
	p.queue_free()
	await frames(2)


func _test_menus() -> void:
	var main: Node = load("res://scripts/main.gd").new()
	add_child(main)
	await frames(3)
	for fn in ["show_menu", "show_drills", "show_penalties", "show_learn", "show_reaction_menu", "show_stats"]:
		main.call(fn)
		await frames(3)
		ok(main.screen != null, "Screen %s opens" % fn)
	main.show_setup(false)
	await frames(3)
	ok(main.screen != null, "Controller setup opens")
	main.show_quiz(true)
	for i in 40:
		await frames(20)
		var cur: String = main._quiz.get("cur", "")
		if cur != "":
			await press(cur, 2)
	ok(main.screen != null, "Quiz runs")
	main._start_rt("medium")
	for i in 80:
		await frames(15)
		if main._rt.get("state", "") == "go":
			await press(main._rt.cur, 2)
	ok(main.screen != null, "Reaction test runs")
	main.show_match_options(true)
	await frames(3)
	main.show_results({"type": "match", "score": [2, 1], "passes": 10, "passes_done": 7, "shots": 5, "on_target": 3, "goals": 2, "tackles": 4, "tackles_won": 2, "possession": 55, "mixups": {"pass|lob": 2}})
	await frames(3)
	ok(main.screen != null, "Results screen opens")
	main.queue_free()


func _test_tournaments() -> void:
	for tid in Nations.TOURNAMENTS.keys():
		var picks := []
		var def: Dictionary = Nations.TOURNAMENTS[tid]
		if typeof(def.teams) == TYPE_STRING and def.teams == "pick":
			picks = Nations.all_codes_by_rank().slice(10, 10 + int(def.count))
		var me: String = picks[0] if not picks.is_empty() else ("ESP" if tid in ["world", "europe"] else "")
		if me == "":
			me = def.teams[0]
		var t := Tournament.create(tid, me, picks)
		var n_teams := 0
		for g in t.groups:
			n_teams += g.size()
		ok(Tournament.round_fixtures(t, 0).size() == n_teams / 2, "%s: group match day 1 has %d games" % [tid, n_teams / 2])
		var guard := 0
		while t.champion == "" and guard < 20:
			Tournament.finish_round(t)
			guard += 1
		var ko: Array = Tournament.round_fixtures(t, 3)
		var expect: int = 8 if t.groups.size() >= 6 else t.groups.size()
		ok(ko.size() == expect, "%s: first knockout round has %d ties" % [tid, ko.size()])
		var seen := {}
		var dup := false
		for f in ko:
			for c in [f.home, f.away]:
				if seen.has(c): dup = true
				seen[c] = true
		ok(not dup and t.champion != "", "%s: no team twice in a round, champion %s" % [tid, Nations.DATA[t.champion][0] if t.champion != "" else "?"])
	# a played tournament match goes into the fixture
	Game.data.tournament = Tournament.create("americas", "BRA")
	var main: Node = load("res://scripts/main.gd").new()
	add_child(main)
	await frames(2)
	main._play_tournament_match(false)
	await frames(30)
	var f: Footy = main.world
	ok(f.team_cfgs[0].code == "BRA", "Tournament match: you play as Brazil")
	f.score = [2, 1]
	f.clock = f.duration - 0.05
	await frames(150)
	var uf: Dictionary = {}
	for x in Tournament.round_fixtures(Game.data.tournament, 0):
		if x.home == "BRA" or x.away == "BRA":
			uf = x
	var bra_goals: int = uf.hs if uf.home == "BRA" else uf["as"]
	ok(bra_goals == 2, "Tournament match: your score is saved to the fixture")
	main._after_tournament_match()
	await frames(3)
	ok(Game.data.tournament.round == 1, "Tournament moves on to match day 2")
	main.show_tournament_tables()
	await frames(3)
	ok(main.screen != null, "Tournament tables open")
	main.queue_free()
	await frames(2)
