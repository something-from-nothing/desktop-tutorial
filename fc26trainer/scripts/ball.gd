class_name Ball
extends Node3D
## A football with simple, predictable physics: gravity, bounce, grass
## friction, and a little curl for finesse shots.

const R := 0.11
var vel := Vector3.ZERO
var curl := 0.0
var _mesh: MeshInstance3D
var _spin := Vector3.ZERO


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = R
	s.height = R * 2.0
	s.radial_segments = 16
	s.rings = 10
	_mesh.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#fafafa")
	m.roughness = 0.5
	_mesh.material_override = m
	add_child(_mesh)
	# a few dark patches so you can see it spin
	for i in 6:
		var p := MeshInstance3D.new()
		var ps := SphereMesh.new()
		ps.radius = R * 0.35
		ps.height = R * 0.7
		p.mesh = ps
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color("#1f2937")
		p.material_override = pm
		var dir := Vector3(cos(i * 1.1), sin(i * 2.3), sin(i * 0.7)).normalized()
		p.position = dir * R * 0.75
		_mesh.add_child(p)
	position.y = R


func kick(v: Vector3, p_curl: float = 0.0) -> void:
	vel = v
	curl = p_curl


func step(delta: float) -> void:
	if curl != 0.0:
		var side := Vector3(-vel.z, 0, vel.x).normalized()
		vel += side * curl * delta
		curl = move_toward(curl, 0.0, delta * 3.0)
	vel.y -= 9.81 * delta
	position += vel * delta
	if position.y <= R:
		position.y = R
		if vel.y < -1.2:
			vel.y = -vel.y * 0.5
			vel.x *= 0.85
			vel.z *= 0.85
		else:
			vel.y = 0.0
			var flat := Vector3(vel.x, 0, vel.z)
			var sp := flat.length()
			sp = max(0.0, sp - (1.1 + sp * 0.45) * delta)
			flat = flat.normalized() * sp if sp > 0.0 else Vector3.ZERO
			vel.x = flat.x
			vel.z = flat.z
	else:
		vel.x *= 1.0 - 0.06 * delta
		vel.z *= 1.0 - 0.06 * delta
	var flat_v := Vector3(vel.x, 0, vel.z)
	if flat_v.length() > 0.05:
		var axis := Vector3.UP.cross(flat_v.normalized())
		_mesh.rotate(axis.normalized(), flat_v.length() * delta / R)


func speed() -> float:
	return vel.length()


func on_ground() -> bool:
	return position.y < R + 0.05
