extends SceneTree
const Game = preload("res://game.tscn")
var g
func _initialize() -> void: call_deferred("run")
func snap(name: String) -> void:
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/shots/"+name+".png")
func run() -> void:
	g = Game.instantiate()
	root.add_child(g)
	for i in 4: await process_frame
	g.dispatch("pick_city",int(OS.get_environment("CITY")))
	g.company_edit.text = "Ekipa znad Odry"
	g.dispatch("save_company")
	var s = g.state
	s.cash = 6400; s.reputation = 24; s.jobs_done = 9
	s.hire()
	for i in 5: s.record_rating([5,4,5,3,4][i])
	s.process_weeks()
	for w in range(5):
		s.week_stats = {"week":w,"start_cash":3000,"end_cash":3000+[900,-300,1500,600,2100][w]}
		s.week_history.append(s.week_stats.duplicate())
	s.week_stats = s.new_week_stats(); s.week_stats.start_cash = 5600
	s.event_id = "boom"
	g.dispatch("base")
	g.dispatch("base_tab",0)
	await snap("b-ekipa")
	g.dispatch("base_tab",2)
	await snap("b-hurtownie")
	g.dispatch("base_tab",5)
	await snap("b-finanse")
	var job: int = int(s.offers()[0])
	g.dispatch("city")
	g.dispatch("start",job)
	for i in range(s.progress.size()): s.progress[i] = 1.0
	g.dispatch("invoice")
	g.coin_t = 1.0
	await snap("b-receipt")
	quit()
