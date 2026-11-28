class_name Tournament
extends RefCounted
## Tournament rules and simulation. The state is a plain Dictionary saved in
## Game.data.tournament so it survives closing the app.
## Simulated scores come from each nation's ranking points (Nations.expected_goals)
## with random (Poisson) goals, so upsets happen.

const GROUP_LETTERS := "ABCDEFGH"


static func create(tid: String, user_code: String, picks: Array = []) -> Dictionary:
	var def: Dictionary = Nations.TOURNAMENTS[tid]
	var teams: Array
	if typeof(def.teams) == TYPE_STRING and def.teams == "top32":
		teams = Nations.all_codes_by_rank().slice(0, 32)
	elif typeof(def.teams) == TYPE_STRING and def.teams == "pick":
		teams = picks.duplicate()
	else:
		teams = def.teams.duplicate()
	var groups_n: int = def.groups
	# seeded draw: pots by ranking, one team from each pot per group
	teams.sort_custom(func(a, b): return Nations.DATA[a][1] > Nations.DATA[b][1])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var groups := []
	for g in groups_n:
		groups.append([])
	for pot in 4:
		var pot_teams: Array = teams.slice(pot * groups_n, (pot + 1) * groups_n)
		pot_teams.shuffle()
		for g in groups_n:
			groups[g].append(pot_teams[g])
	var rounds := ["Group stage, match 1", "Group stage, match 2", "Group stage, match 3"]
	var ko_teams := 16 if groups_n >= 6 else groups_n * 2
	var ko_names := {16: "Round of 16", 8: "Quarter finals", 4: "Semi finals", 2: "Final"}
	var n := ko_teams
	while n >= 2:
		rounds.append(ko_names[n])
		n /= 2
	var t := {"id": tid, "name": def.name, "user": user_code, "groups": groups, "rounds": rounds,
		"round": 0, "fixtures": [], "champion": "", "started": Time.get_date_string_from_system()}
	# group fixtures: three match days
	var pattern := [[[0, 1], [2, 3]], [[0, 2], [3, 1]], [[3, 0], [1, 2]]]
	for md in 3:
		for g in groups_n:
			for pair in pattern[md]:
				t.fixtures.append(_fixture(md, groups[g][pair[0]], groups[g][pair[1]], GROUP_LETTERS[g]))
	return t


static func _fixture(rnd: int, home: String, away: String, group: String) -> Dictionary:
	return {"round": rnd, "home": home, "away": away, "hs": -1, "as": -1, "pens": "", "group": group, "by_user": false, "note": ""}


static func round_fixtures(t: Dictionary, rnd: int = -1) -> Array:
	if rnd < 0:
		rnd = t.round
	var out := []
	for f in t.fixtures:
		if int(f.round) == rnd:
			out.append(f)
	return out


static func is_knockout(t: Dictionary, rnd: int = -1) -> bool:
	return (t.round if rnd < 0 else rnd) >= 3


static func user_fixture(t: Dictionary) -> Dictionary:
	if t.champion != "":
		return {}
	for f in round_fixtures(t):
		if (f.home == t.user or f.away == t.user) and int(f.hs) < 0:
			return f
	return {}


static func user_still_in(t: Dictionary) -> bool:
	if t.round < 3:
		return true
	for f in round_fixtures(t):
		if f.home == t.user or f.away == t.user:
			return true
	return false


static func _poisson(lam: float, rng: RandomNumberGenerator) -> int:
	var l := exp(-lam)
	var k := 0
	var p := 1.0
	while true:
		p *= rng.randf()
		if p <= l:
			return k
		k += 1
	return k


static func simulate(t: Dictionary, f: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var ph: float = Nations.DATA[f.home][1]
	var pa: float = Nations.DATA[f.away][1]
	f.hs = _poisson(Nations.expected_goals(ph, pa), rng)
	f["as"] = _poisson(Nations.expected_goals(pa, ph), rng)
	if is_knockout(t, int(f.round)) and f.hs == f["as"]:
		# extra time is a third of a match
		f.hs += _poisson(Nations.expected_goals(ph, pa) / 3.0, rng)
		f["as"] += _poisson(Nations.expected_goals(pa, ph) / 3.0, rng)
		if f.hs != f["as"]:
			f.note = "after extra time"
		else:
			var home_wins = rng.randf() < 0.5 + clamp((ph - pa) / 2000.0, -0.1, 0.1)
			f.pens = f.home if home_wins else f.away
			f.note = "won on penalties"


static func winner(f: Dictionary) -> String:
	if f.pens != "":
		return f.pens
	if int(f.hs) > int(f["as"]):
		return f.home
	if int(f["as"]) > int(f.hs):
		return f.away
	return ""


## Simulate whatever is left in this round, then set up the next one.
static func finish_round(t: Dictionary) -> void:
	for f in round_fixtures(t):
		if int(f.hs) < 0:
			simulate(t, f)
	t.round += 1
	if t.round == 3:
		_build_first_knockout(t)
	elif t.round > 3 and t.round < t.rounds.size():
		var prev := round_fixtures(t, t.round - 1)
		for i in range(0, prev.size(), 2):
			t.fixtures.append(_fixture(t.round, winner(prev[i]), winner(prev[i + 1]), ""))
	elif t.round >= t.rounds.size():
		var final_f: Array = round_fixtures(t, t.rounds.size() - 1)
		t.champion = winner(final_f[0])
		t.round = t.rounds.size() - 1


static func table(t: Dictionary, g: int) -> Array:
	var rows := {}
	for code in t.groups[g]:
		rows[code] = {"code": code, "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0}
	for f in t.fixtures:
		if f.group != GROUP_LETTERS[g] or int(f.hs) < 0:
			continue
		var h: Dictionary = rows[f.home]
		var a: Dictionary = rows[f.away]
		var hs := int(f.hs)
		var as_ := int(f["as"])
		h.p += 1; a.p += 1
		h.gf += hs; h.ga += as_; a.gf += as_; a.ga += hs
		if hs > as_:
			h.w += 1; a.l += 1; h.pts += 3
		elif hs < as_:
			a.w += 1; h.l += 1; a.pts += 3
		else:
			h.d += 1; a.d += 1; h.pts += 1; a.pts += 1
	var list := rows.values()
	list.sort_custom(func(x, y):
		if x.pts != y.pts: return x.pts > y.pts
		if (x.gf - x.ga) != (y.gf - y.ga): return (x.gf - x.ga) > (y.gf - y.ga)
		if x.gf != y.gf: return x.gf > y.gf
		return Nations.DATA[x.code][1] > Nations.DATA[y.code][1])
	return list


static func _better(x: Dictionary, y: Dictionary) -> bool:
	if x.pts != y.pts: return x.pts > y.pts
	if (x.gf - x.ga) != (y.gf - y.ga): return (x.gf - x.ga) > (y.gf - y.ga)
	return x.gf > y.gf


static func _build_first_knockout(t: Dictionary) -> void:
	var gn: int = t.groups.size()
	var firsts := []
	var seconds := []
	var thirds := []
	for g in gn:
		var tb := table(t, g)
		var r1: Dictionary = tb[0].duplicate(); r1["g"] = g
		var r2: Dictionary = tb[1].duplicate(); r2["g"] = g
		var r3: Dictionary = tb[2].duplicate(); r3["g"] = g
		firsts.append(r1); seconds.append(r2); thirds.append(r3)
	var pairs := []
	if gn == 6:
		# 6 group winners, 6 runners up and the 4 best third placed teams
		thirds.sort_custom(_better)
		var q := []
		firsts.sort_custom(_better)
		seconds.sort_custom(_better)
		q += firsts
		q += seconds
		q += thirds.slice(0, 4)
		for i in 8:
			pairs.append([q[i], q[15 - i]])
		# avoid teams from the same group meeting straight away
		for i in pairs.size():
			if pairs[i][0].g == pairs[i][1].g:
				var j := (i + 1) % pairs.size()
				var tmp = pairs[i][1]
				pairs[i][1] = pairs[j][1]
				pairs[j][1] = tmp
	else:
		# winner of one group plays the runner up of its neighbour
		for g in range(0, gn, 2):
			pairs.append([firsts[g], seconds[g + 1]])
			pairs.append([firsts[g + 1], seconds[g]])
		if gn >= 4:
			# keep the two halves of the draw apart: A/B winners can only meet in the final
			var reordered := []
			for i in range(0, pairs.size(), 4):
				reordered.append(pairs[i])
				if i + 2 < pairs.size():
					reordered.append(pairs[i + 2])
			for i in range(1, pairs.size(), 4):
				reordered.append(pairs[i])
				if i + 2 < pairs.size():
					reordered.append(pairs[i + 2])
			pairs = reordered
	for p in pairs:
		t.fixtures.append(_fixture(3, p[0].code, p[1].code, ""))


static func describe(t: Dictionary, f: Dictionary) -> String:
	var hn: String = Nations.DATA[f.home][0]
	var an: String = Nations.DATA[f.away][0]
	if int(f.hs) < 0:
		return "%s  v  %s" % [hn, an]
	var s := "%s  %d - %d  %s" % [hn, f.hs, f["as"], an]
	if f.pens != "":
		s += "   (%s won on penalties)" % Nations.DATA[f.pens][0]
	elif f.note != "":
		s += "   (" + f.note + ")"
	return s
