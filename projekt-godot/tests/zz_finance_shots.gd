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
	g.dispatch("pick_city",0)
	g.company_edit.text = "HHH"
	g.dispatch("save_company")
	var st = g.state
	st.firm_level = 6; st.cash = 30346; st.reputation = 1178; st.loan_left = 78212; st.loan_rate = 9777
	st.jobs_done = 50
	g.coach_skip = true
	g.dispatch("base")
	g.dispatch("base_tab",5)
	await shot(g,"finance")
	g.dispatch("take_loan",1)
	await shot(g,"finance_confirm")
	g.coach_on = true
	st.new_claim()
	g.coach_key = ""
	g.coach_seen["base"] = true
	g.coach_update()
	await shot(g,"claim")
	quit(0)
