extends Node
## Takes screenshots of the main views for a visual check (needs a display).

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Game.data = Game.default_data()
	Game.data.calibrated = true
	Game.data.muted = true
	var main: Node = load("res://scripts/main.gd").new()
	add_child(main)
	await frames(5)
	main.show_menu(); await frames(5); await snap("menu")
	main.show_setup(false); await frames(5); await snap("setup")
	main.show_learn(); await frames(5); await snap("learn")
	main.start_match(true); await frames(150); await snap("match_broadcast")
	main.world.cam_mode = "top"; await frames(60); await snap("match_top")
	main.world.cam_mode = "first"; main.world.user.set_head_visible(false); await frames(60); await snap("match_first")
	# close up of players to check faces
	var f = main.world
	var p: Person = f.teams[1][1]
	f.cam_mode = "none"
	f.cam.position = p.position + p.facing.normalized() * 1.3 + Vector3(0, 1.8, 0.35)
	f.cam.look_at(p.position + Vector3(0, 1.72, 0), Vector3.UP)
	f.set_paused(true)
	await frames(3); await snap("face")
	var q: Person = f.teams[0][2]
	f.cam.position = q.position + Vector3(-2.5, 1.6, 0.3)
	f.cam.look_at(q.position + Vector3(0, 1.3, 0), Vector3.UP)
	await frames(3); await snap("back")
	for k in 4:
		var r: Person = f.teams[k % 2][k + 1]
		f.cam.position = r.position + r.facing.normalized() * 1.0 + Vector3(0, 1.78, 0.2)
		f.cam.look_at(r.position + Vector3(0, 1.75, 0), Vector3.UP)
		await frames(3); await snap("face%d" % k)
	main.start_drill("shooting"); await frames(120); await snap("drill_shooting")
	main.start_penalties("practice"); await frames(90); await snap("penalty")
	get_tree().quit()
