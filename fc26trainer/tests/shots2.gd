extends Node

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	Game.data = Game.default_data()
	Game.data.calibrated = true
	Game.data.muted = true
	var main: Node = load("res://scripts/main.gd").new()
	add_child(main)
	await frames(5)
	main.show_tournaments(); await frames(5); await snap("t_list")
	main._tournament_intro("world"); await frames(5); await snap("t_picker")
	Game.data.tournament = Tournament.create("world", "ENG")
	Tournament.finish_round(Game.data.tournament)
	main.show_tournament_hub(); await frames(5); await snap("t_hub")
	main.show_tournament_tables(); await frames(5); await snap("t_tables")
	Game.data.my_nation = "BRA"; Game.data.opp_nation = "ARG"
	main.start_match(false); await frames(160); await snap("m_bra_arg")
	var f = main.world
	var p = f.teams[1][2]
	f.set_paused(true)
	f.cam.position = p.position + p.facing.normalized() * 1.2 + Vector3(0, 1.8, 0.3)
	f.cam.look_at(p.position + Vector3(0, 1.7, 0), Vector3.UP)
	await frames(3); await snap("m_face_arg")
	var q = f.teams[0][3]
	f.cam.position = q.position + q.facing.normalized() * 1.2 + Vector3(0, 1.8, -0.3)
	f.cam.look_at(q.position + Vector3(0, 1.7, 0), Vector3.UP)
	await frames(3); await snap("m_face_bra")
	get_tree().quit()
