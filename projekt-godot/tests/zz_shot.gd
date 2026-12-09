extends SceneTree
const Game = preload("res://game.tscn")
func _initialize() -> void: call_deferred("run")
func snap(name: String) -> void:
	for n in root.get_children(): if n is Node2D: n.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/shots/"+name+".png")
func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	for i in 4: await process_frame
	g.dispatch("pick_city",int(OS.get_environment("CITY")))
	g.company_edit.text = "Test"
	g.dispatch("save_company")
	print("SCREEN ",g.screen," ",g.state.city_id)

	for i in 3: await process_frame
	await snap("c-start")
	g.dispatch("overview")
	for i in 3: await process_frame
	await snap("c-overview")
	g.dispatch("base")
	g.dispatch("base_tab",4)
	for i in 3: await process_frame
	await snap("c-districts")
	g.dispatch("base_tab",2)
	for i in 3: await process_frame
	await snap("c-suppliers")
	quit()
