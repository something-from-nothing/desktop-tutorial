class_name Person
extends Node3D
## A footballer drawn from simple shapes: legs, kit, arms, a head with
## eyes, nose, mouth, ears, a hairstyle, and sometimes a beard or stubble.
## Name and number are printed on the back of the shirt.

const SKINS := [Color("#f1c8a5"), Color("#e0ac84"), Color("#c68863"), Color("#9c6440"), Color("#6f4529"), Color("#4b2f1d")]
const HAIRS := [Color("#1b1410"), Color("#3b2516"), Color("#6b4423"), Color("#a8763e"), Color("#d8b56a"), Color("#8a8a8a"), Color("#b24a1f")]

var team := 0
var number := 0
var player_name := ""
var is_keeper := false
var kit_main := Color.RED
var kit_second := Color.WHITE
var kit_shorts := Color.WHITE

# movement state, owned by the match code
var vel := Vector3.ZERO
var facing := Vector3(1, 0, 0)
var home := Vector3.ZERO
var top_speed := 7.4
var kick_cooldown := 0.0
var tackle_cooldown := 0.0
var stunned := 0.0
var slide_time := 0.0
var dive_time := 0.0
var dive_dir := 0.0

var _phase := 0.0
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _body: Node3D
var _marker: MeshInstance3D
var _arrow: Label3D
var _rng := RandomNumberGenerator.new()


var skin_idx := -1
var pattern := ""


func setup(p_team: int, p_number: int, p_name: String, main: Color, second: Color, shorts: Color, keeper: bool, seed_value: int, p_skin: int = -1, p_pattern: String = "") -> void:
	skin_idx = p_skin
	pattern = p_pattern
	team = p_team
	number = p_number
	player_name = p_name
	kit_main = main
	kit_second = second
	kit_shorts = shorts
	is_keeper = keeper
	_rng.seed = seed_value
	_build()


func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _part(mesh: Mesh, c: Color, pos: Vector3, parent: Node3D, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat if mat != null else _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 4
	return c


func _sphere(r: float, h: float = -1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 if h < 0 else h
	s.radial_segments = 14
	s.rings = 8
	return s


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _build() -> void:
	var skin: Color = SKINS[_rng.randi() % SKINS.size()]
	if skin_idx >= 0:
		skin = SKINS[clampi(skin_idx, 0, SKINS.size() - 1)].lerp(SKINS[clampi(skin_idx + 1, 0, SKINS.size() - 1)], _rng.randf() * 0.4)
	var hair: Color = HAIRS[_rng.randi() % HAIRS.size()]
	var eye: Color = [Color("#4a2e1a"), Color("#2f5d8a"), Color("#3f6b3a"), Color("#7a5a2a"), Color("#1e1510")][_rng.randi() % 5]
	var beard := _rng.randi() % 4
	var skin_m := Tex.skin_material(skin)
	var hair_m := Tex.hair_material(hair)
	var shirt_m: Material = Tex.kit_material(kit_main, kit_second, pattern if pattern != "" else ("pinstripe" if team == 0 else "hoops"))
	var shirt := kit_main
	var sleeve := kit_main
	if is_keeper:
		shirt = Color("#e7e13a") if team == 0 else Color("#2fd27a")
		sleeve = shirt
	var sock := kit_second
	var scale_h := _rng.randf_range(0.94, 1.06)
	_body = Node3D.new()
	_body.scale = Vector3(1, scale_h, 1)
	add_child(_body)

	# legs swing from the hip
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0, 0.92, side * 0.11)
		_body.add_child(hip)
		_part(_caps(0.085, 0.5), kit_shorts if not is_keeper else Color("#222"), Vector3(0, -0.2, 0), hip)
		_part(_caps(0.07, 0.5), sock, Vector3(0, -0.6, 0), hip)
		_part(_box(0.22, 0.08, 0.11), Color("#111"), Vector3(0.05, -0.88, 0), hip)
		_legs.append(hip)

	# shorts and shirt
	_part(_box(0.28, 0.22, 0.36), kit_shorts if not is_keeper else Color("#222"), Vector3(0, 0.95, 0), _body)
	if is_keeper:
		shirt_m = Tex.kit_material(shirt, shirt.darkened(0.3), "plain")
	var torso := _part(_caps(0.19, 0.62), shirt, Vector3(0, 1.28, 0), _body, shirt_m)
	torso.scale = Vector3(0.8, 1, 1.25)
	# collar trim
	_part(_box(0.16, 0.04, 0.2), kit_second, Vector3(0.05, 1.56, 0), _body)

	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(0, 1.5, side * 0.27)
		_body.add_child(sh)
		_part(_caps(0.065, 0.32), sleeve, Vector3(0, -0.12, 0), sh, shirt_m)
		_part(_caps(0.055, 0.32), skin, Vector3(0, -0.4, 0), sh, skin_m if not is_keeper else _mat(Color("#ddd")))
		_part(_sphere(0.055), skin, Vector3(0, -0.6, 0), sh, skin_m)
		_arms.append(sh)

	# neck and head
	_part(_caps(0.06, 0.16), skin, Vector3(0, 1.62, 0), _body, skin_m)
	var head := Node3D.new()
	head.position = Vector3(0, 1.79, 0)
	_body.add_child(head)
	var hs := SphereMesh.new()
	hs.radius = 0.125
	hs.height = 0.25
	hs.radial_segments = 28
	hs.rings = 18
	var skull := _part(hs, skin, Vector3.ZERO, head, Tex.face_material(skin, hair, eye, beard, _rng.randi()))
	skull.scale = Vector3(1.0, 1.12, 0.92)
	# ears
	for side in [-1.0, 1.0]:
		var ear := _part(_sphere(0.032), skin, Vector3(-0.01, 0.0, side * 0.113), head, skin_m)
		ear.scale = Vector3(0.7, 1.2, 0.45)
	# nose: a soft wedge sticking out of the face
	var nm_mesh := PrismMesh.new()
	nm_mesh.size = Vector3(0.045, 0.06, 0.03)
	var nose := _part(nm_mesh, skin, Vector3(0.117, -0.012, 0), head, skin_m)
	nose.rotation = Vector3(0, PI / 2.0, 0)
	nose.rotation_degrees.z = 0
	nose.scale = Vector3(1, 1, 1.4)
	var tip := _part(_sphere(0.016), skin, Vector3(0.128, -0.04, 0), head, skin_m)
	tip.scale = Vector3(1, 0.8, 1.3)
	# a little 3D brow ridge and lips so the face reads from a distance
	var lips := _part(_caps(0.012, 0.07), skin.darkened(0.25).lerp(Color("#b5544e"), 0.45), Vector3(0.108, -0.074, 0), head)
	lips.rotation = Vector3(PI / 2.0, 0, 0)
	lips.scale = Vector3(0.6, 1, 0.6)
	if beard == 2:
		var bd := _part(_sphere(0.1, 0.12), hair, Vector3(0.04, -0.085, 0), head, hair_m)
		bd.scale = Vector3(1.0, 1.0, 1.05)

	# hairstyle
	var style := _rng.randi() % 6
	match style:
		0: # short crop
			var h := _part(_sphere(0.132, 0.16), hair, Vector3(-0.03, 0.06, 0), head, hair_m)
			h.scale = Vector3(1, 1, 0.95)
		1: # buzz cut (thin cap)
			var h := _part(_sphere(0.128, 0.13), hair, Vector3(-0.025, 0.07, 0), head, hair_m)
			h.scale = Vector3(0.98, 1, 0.93)
		2: # quiff on top
			_part(_sphere(0.13, 0.15), hair, Vector3(-0.03, 0.06, 0), head, hair_m)
			_part(_box(0.12, 0.07, 0.17), hair, Vector3(0.02, 0.125, 0), head, hair_m)
		3: # long hair to the neck
			_part(_sphere(0.138, 0.2), hair, Vector3(-0.035, 0.05, 0), head, hair_m)
			var back := _part(_caps(0.1, 0.32), hair, Vector3(-0.075, -0.06, 0), head, hair_m)
			back.scale = Vector3(0.75, 1, 1.15)
		4: # afro
			_part(_sphere(0.17), hair, Vector3(-0.06, 0.08, 0), head, hair_m)
		5: # bald with a little at the sides
			_part(_box(0.12, 0.05, 0.25), hair, Vector3(-0.05, -0.02, 0), head, hair_m)
	if is_keeper:
		for side in [-1.0, 1.0]:
			_part(_sphere(0.07), Color("#f4f4f4"), Vector3(0, -0.6, 0), _arms[0 if side < 0 else 1])

	# name and number on the back (back of the shirt faces -X)
	var num := Label3D.new()
	num.text = str(number)
	num.font_size = 96
	num.pixel_size = 0.0028
	num.modulate = kit_second if not is_keeper else Color.BLACK
	num.outline_size = 0
	num.double_sided = false
	num.position = Vector3(-0.2, 1.3, 0)
	num.rotation_degrees = Vector3(0, -90, 0)
	_body.add_child(num)
	var nm := Label3D.new()
	nm.text = player_name.to_upper()
	nm.font_size = 40
	nm.pixel_size = 0.0028
	nm.modulate = num.modulate
	nm.outline_size = 0
	nm.double_sided = false
	nm.position = Vector3(-0.2, 1.48, 0)
	nm.rotation_degrees = Vector3(0, -90, 0)
	_body.add_child(nm)
	# front number, small
	var fnum := num.duplicate() as Label3D
	fnum.font_size = 40
	fnum.position = Vector3(0.18, 1.38, 0.08)
	fnum.rotation_degrees = Vector3(0, 90, 0)
	_body.add_child(fnum)

	# "this is you" ring and arrow, hidden until needed
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.55
	_marker.mesh = ring
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color("#4be3ff")
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = mm
	_marker.position.y = 0.03
	_marker.scale = Vector3(1, 0.2, 1)
	_marker.visible = false
	add_child(_marker)
	_arrow = Label3D.new()
	_arrow.text = "▼"
	_arrow.font_size = 64
	_arrow.pixel_size = 0.006
	_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_arrow.modulate = Color("#4be3ff")
	_arrow.position.y = 2.35
	_arrow.no_depth_test = true
	_arrow.visible = false
	add_child(_arrow)


func set_selected(on: bool, colour: Color = Color("#4be3ff")) -> void:
	_marker.visible = on
	_arrow.visible = on
	(_marker.material_override as StandardMaterial3D).albedo_color = colour
	_arrow.modulate = colour


func set_head_visible(on: bool) -> void:
	# first person: hide your own head so the camera isn't inside it
	for c in _body.get_children():
		if c is Node3D and c.position.y > 1.7:
			c.visible = on


func animate(delta: float) -> void:
	var speed := Vector2(vel.x, vel.z).length()
	if facing.length() > 0.01:
		rotation.y = atan2(-facing.z, facing.x)
	_phase += delta * (4.0 + speed * 1.6)
	var swing: float = clamp(speed / 7.0, 0.0, 1.0) * 0.75
	if slide_time > 0.0:
		_body.rotation.z = lerp(_body.rotation.z, 1.2, 0.3)
		_body.position.y = lerp(_body.position.y, -0.45, 0.3)
		return
	if dive_time > 0.0:
		_body.rotation.x = lerp(_body.rotation.x, -dive_dir * 1.3, 0.25)
		_body.position.y = lerp(_body.position.y, 0.4, 0.2)
		return
	_body.rotation.z = lerp(_body.rotation.z, -speed * 0.02, 0.2)
	_body.rotation.x = lerp(_body.rotation.x, 0.0, 0.2)
	_body.position.y = lerp(_body.position.y, abs(sin(_phase)) * swing * 0.05, 0.3)
	for i in _legs.size():
		var s := sin(_phase + PI * i) * swing
		_legs[i].rotation.z = s
	for i in _arms.size():
		var s := sin(_phase + PI * (1 - i)) * swing * 0.8
		_arms[i].rotation.z = s
