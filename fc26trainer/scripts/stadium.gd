class_name Stadium
extends Node3D
## The pitch, its markings, two goals with nets, stands full of fans,
## floodlights and sky. Length runs along X, width along Z.

var length := 105.0
var width := 68.0
var goal_w := 7.32
var goal_h := 2.44
var _crowd: MultiMeshInstance3D
var _crowd_base: PackedFloat32Array
var _cheer := 0.0
var _t := 0.0


func build(p_length: float, p_width: float, p_goal_w: float, p_goal_h: float) -> void:
	length = p_length
	width = p_width
	goal_w = p_goal_w
	goal_h = p_goal_h
	_environment()
	_grass()
	_lines()
	for side in [-1.0, 1.0]:
		_goal(side)
	_stands()


func _mat(c: Color, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#2a4c86")
	sm.sky_horizon_color = Color("#9db6d8")
	sm.ground_horizon_color = Color("#4a5a48")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


func _grass() -> void:
	# striped grass: alternate shades every 6 m
	var run := length + 16.0
	var stripes := int(ceil(run / 6.0))
	for i in stripes:
		var mi := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(6.0, width + 14.0)
		mi.mesh = p
		mi.material_override = Tex.grass_material(Color("#3a8a35") if i % 2 == 0 else Color("#47993f"))
		mi.position = Vector3(-run / 2.0 + 3.0 + i * 6.0, 0, 0)
		add_child(mi)
	# surround
	var outer := MeshInstance3D.new()
	var po := PlaneMesh.new()
	po.size = Vector2(length + 60, width + 60)
	outer.mesh = po
	outer.material_override = Tex.grass_material(Color("#2f6b2b"))
	outer.position.y = -0.02
	add_child(outer)


func _line(a: Vector3, b: Vector3, w: float = 0.12) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var d := b - a
	bm.size = Vector3(d.length() + w, 0.01, w)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.95, 0.95, 0.95), true)
	mi.position = (a + b) / 2.0 + Vector3(0, 0.006, 0)
	mi.rotation.y = -atan2(d.z, d.x)
	add_child(mi)


func _circle(c: Vector3, r: float, from_a: float = 0.0, to_a: float = TAU, segs: int = 40) -> void:
	for i in segs:
		var a1 := from_a + (to_a - from_a) * i / segs
		var a2 := from_a + (to_a - from_a) * (i + 1) / segs
		_line(c + Vector3(cos(a1) * r, 0, sin(a1) * r), c + Vector3(cos(a2) * r, 0, sin(a2) * r))


func _lines() -> void:
	var hl := length / 2.0
	var hw := width / 2.0
	_line(Vector3(-hl, 0, -hw), Vector3(hl, 0, -hw))
	_line(Vector3(-hl, 0, hw), Vector3(hl, 0, hw))
	_line(Vector3(-hl, 0, -hw), Vector3(-hl, 0, hw))
	_line(Vector3(hl, 0, -hw), Vector3(hl, 0, hw))
	_line(Vector3(0, 0, -hw), Vector3(0, 0, hw))
	var scale_f: float = clamp(length / 105.0, 0.5, 1.0)
	_circle(Vector3.ZERO, 9.15 * scale_f)
	for s in [-1.0, 1.0]:
		var box_d := 16.5 * scale_f
		var box_w: float = min(40.3 * scale_f, width - 4.0) / 2.0
		var six_d := 5.5 * scale_f
		var six_w := goal_w / 2.0 + 5.5 * scale_f
		var gx: float = s * hl
		_line(Vector3(gx, 0, -box_w), Vector3(gx - s * box_d, 0, -box_w))
		_line(Vector3(gx, 0, box_w), Vector3(gx - s * box_d, 0, box_w))
		_line(Vector3(gx - s * box_d, 0, -box_w), Vector3(gx - s * box_d, 0, box_w))
		_line(Vector3(gx, 0, -six_w), Vector3(gx - s * six_d, 0, -six_w))
		_line(Vector3(gx, 0, six_w), Vector3(gx - s * six_d, 0, six_w))
		_line(Vector3(gx - s * six_d, 0, -six_w), Vector3(gx - s * six_d, 0, six_w))
		var spot := Vector3(gx - s * 11.0 * scale_f, 0, 0)
		_circle(spot, 0.15, 0, TAU, 8)


func _goal(side: float) -> void:
	var gx := side * length / 2.0
	var post_m := _mat(Color.WHITE)
	var depth := 2.0
	for z in [-goal_w / 2.0, goal_w / 2.0]:
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.06
		cm.height = goal_h
		post.mesh = cm
		post.material_override = post_m
		post.position = Vector3(gx, goal_h / 2.0, z)
		add_child(post)
	var bar := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.06
	bm.bottom_radius = 0.06
	bm.height = goal_w
	bar.mesh = bm
	bar.material_override = post_m
	bar.rotation_degrees = Vector3(90, 0, 0)
	bar.position = Vector3(gx, goal_h, 0)
	add_child(bar)
	# net: see through white panels
	var net_m := StandardMaterial3D.new()
	net_m.albedo_color = Color(1, 1, 1, 0.28)
	net_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	net_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var panels := [
		[Vector3(gx + side * depth, goal_h / 2.0, 0), Vector3(0.02, goal_h, goal_w)],
		[Vector3(gx + side * depth / 2.0, goal_h, 0), Vector3(depth, 0.02, goal_w)],
		[Vector3(gx + side * depth / 2.0, goal_h / 2.0, -goal_w / 2.0), Vector3(depth, goal_h, 0.02)],
		[Vector3(gx + side * depth / 2.0, goal_h / 2.0, goal_w / 2.0), Vector3(depth, goal_h, 0.02)],
	]
	for p in panels:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[1]
		mi.mesh = b
		mi.material_override = net_m
		mi.position = p[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _stands() -> void:
	var hl := length / 2.0 + 7.0
	var hw := width / 2.0 + 7.0
	var stand_m := Tex.concrete_material()
	var rows := 9
	# a stand on each side, stepped
	var sides := [
		{"c": Vector3(0, 0, hw), "len": length + 14.0, "dir": Vector3(0, 0, 1), "rot": 0.0},
		{"c": Vector3(0, 0, -hw), "len": length + 14.0, "dir": Vector3(0, 0, -1), "rot": 0.0},
		{"c": Vector3(hl, 0, 0), "len": width + 14.0, "dir": Vector3(1, 0, 0), "rot": PI / 2.0},
		{"c": Vector3(-hl, 0, 0), "len": width + 14.0, "dir": Vector3(-1, 0, 0), "rot": PI / 2.0},
	]
	var seats: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	for s in sides:
		for r in rows:
			var step := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(s.len, 0.5 + r * 0.6, 1.2)
			step.mesh = b
			step.material_override = stand_m
			step.rotation.y = s.rot
			step.position = s.c + s.dir * (r * 1.2) + Vector3(0, (0.5 + r * 0.6) / 2.0, 0)
			step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(step)
			var count := int(s.len / 0.9)
			for k in count:
				if rng.randf() < 0.18:
					continue
				var along = -s.len / 2.0 + 0.45 + k * 0.9 + rng.randf_range(-0.15, 0.15)
				var across: Vector3 = Vector3(along, 0, 0) if s.rot == 0.0 else Vector3(0, 0, along)
				var pos: Vector3 = s.c + s.dir * (r * 1.2) + across + Vector3(0, 0.5 + r * 0.6 + 0.45, 0)
				var basis := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.1))
				seats.append(Transform3D(basis, pos))
	# fans: a body and a head in one mesh, many coloured copies
	var fan := CapsuleMesh.new()
	fan.radius = 0.22
	fan.height = 0.95
	fan.radial_segments = 6
	fan.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = fan
	mm.instance_count = seats.size()
	var shirt_cols := [Color("#c8102e"), Color("#1d4ed8"), Color("#f5f5f5"), Color("#111827"), Color("#facc15"), Color("#16a34a"), Color("#9333ea"), Color("#f97316")]
	for i in seats.size():
		mm.set_instance_transform(i, seats[i])
		var c: Color = shirt_cols[rng.randi() % shirt_cols.size()]
		mm.set_instance_color(i, c.darkened(rng.randf_range(0.0, 0.35)))
	_crowd = MultiMeshInstance3D.new()
	_crowd.multimesh = mm
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 1.0
	_crowd.material_override = cm
	_crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crowd)
	# heads as a second multimesh
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.28
	head.radial_segments = 6
	head.rings = 4
	var mh := MultiMesh.new()
	mh.transform_format = MultiMesh.TRANSFORM_3D
	mh.use_colors = true
	mh.mesh = head
	mh.instance_count = seats.size()
	for i in seats.size():
		var t := seats[i]
		t.origin.y += 0.62
		mh.set_instance_transform(i, t)
		mh.set_instance_color(i, Person.SKINS[rng.randi() % Person.SKINS.size()])
	var heads := MultiMeshInstance3D.new()
	heads.multimesh = mh
	heads.material_override = cm
	heads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(heads)
	# advertising boards (made up sponsors)
	var board_names := ["PITCHSIDE", "NORTHGATE", "VOLTA FIZZ", "KICKLAB", "ENFIELD RUN", "BLUE LINE"]
	for side in [-1.0, 1.0]:
		var n := int(length / 12.0)
		for i in n:
			var x := -length / 2.0 + 6.0 + i * 12.0
			var bd := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(11.6, 0.9, 0.15)
			bd.mesh = bb
			bd.material_override = _mat(Color("#0f2747") if i % 2 == 0 else Color("#7a1424"))
			bd.position = Vector3(x, 0.45, side * (width / 2.0 + 3.5))
			add_child(bd)
			var lb := Label3D.new()
			lb.text = board_names[(i + (1 if side > 0 else 0)) % board_names.size()]
			lb.font_size = 72
			lb.pixel_size = 0.008
			lb.position = bd.position + Vector3(0, 0, -side * 0.09)
			lb.rotation_degrees = Vector3(0, 180 if side > 0 else 0, 0)
			add_child(lb)


func cheer() -> void:
	_cheer = 2.5


func _process(delta: float) -> void:
	_t += delta
	if _cheer > 0.0 and _crowd:
		_cheer -= delta
		_crowd.position.y = abs(sin(_t * 14.0)) * 0.12 * min(1.0, _cheer)
	elif _crowd:
		_crowd.position.y = 0.0
