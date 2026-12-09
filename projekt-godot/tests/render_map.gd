extends SceneTree
const Game = preload("res://game.tscn")

func _initialize() -> void: call_deferred("run")

func capture(path: String) -> void:
	for i in range(7): await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if pic.save_png(path) != OK:
		push_error("Could not save rendering")
		quit(1)

func run() -> void:
	var argv := OS.get_cmdline_user_args()
	var output := argv[argv.find("--shots-to")+1]
	var game := Game.instantiate()
	root.add_child(game)
	await capture(output.path_join("osiedle.png"))
	game.dispatch("overview")
	await capture(output.path_join("cale-miasto.png"))
	game.dispatch("tools")
	await capture(output.path_join("sklep.png"))
	quit()
