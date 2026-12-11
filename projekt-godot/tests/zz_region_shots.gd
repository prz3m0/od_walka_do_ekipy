extends SceneTree
const Game = preload("res://game.tscn")
func _initialize() -> void: call_deferred("run")
func shot(g, name: String) -> void:
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("WALEK_QA_SHOTS").path_join(name+".png"))
func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	await process_frame
	g.dispatch("profile")
	await shot(g,"picker")
	g.dispatch("city_page",1)
	await shot(g,"picker2")
	g.dispatch("pick_city",3)
	g.company_edit.text = "Stargardzka Ekipa"
	g.dispatch("save_company")
	await shot(g,"stargard_map")
	g.state.firm_level = 3
	g.dispatch("region")
	await shot(g,"region_locked")
	var st = g.state
	st.van = true; st.home_van_level = 1; st.jobs_done = 40; st.cash = 20000; st.firm_level = 5
	g.dispatch("expansion",4)
	st.branch = true
	g.dispatch("region")
	await shot(g,"region_branch")
	g.dispatch("region_back")
	await shot(g,"base_after")
	for c in [6,13]:
		g.dispatch("visit",c) if false else null
	quit(0)
