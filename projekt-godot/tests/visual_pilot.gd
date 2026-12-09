extends SceneTree

const Game = preload("res://game.tscn")
var failed := false
var capture := false

func _initialize() -> void: call_deferred("run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func show_case(g: Node2D, name: String) -> void:
	g.queue_redraw()
	if capture:
		await RenderingServer.frame_post_draw
		var folder := OS.get_environment("WALEK_QA_SHOTS")
		require(root.get_texture().get_image().save_png(folder.path_join(name+".png")) == OK, "Save "+name)
	else:
		await process_frame
		await process_frame

func run() -> void:
	capture = DisplayServer.get_name() != "headless" and not OS.get_environment("WALEK_QA_SHOTS").is_empty()
	var g := Game.instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	for city in range(2):
		g.state.city_id = city
		g.state.layout = load(g.Cities.PLAYABLE[city].layout)
		g.reload_map()
		require(g.traffic.size() >= 15, "Widespread traffic in city "+str(city))
		require(g.state.layout.SERVICE_ROUTES.size() == g.state.lot_count(), "One road approach per lot")
		for i in range(g.state.lot_count()):
			var r: Array = g.state.layout.SERVICE_ROUTES[i]
			var trace: Array = g.road_trace(r)
			require(trace[0]>0 and trace[1].size()>0,"Driveway for lot "+str(i))
			var first: Array = g.road_sample(trace,0)
			var last: Array = g.road_sample(trace,trace[0])
			var middle: Array = g.road_sample(trace,float(trace[0])/2)
			require(first[0].is_equal_approx(r[0]) and last[0].is_equal_approx(r[-1]) and middle[1].is_normalized(),"Valid car pose")
			var site: Dictionary = g.state.layout.LOTS[i]
			require(last[0].distance_to(Vector2(site.x,site.y))<40,"Road near lot")
		await show_case(g,"01-%d-start"%city)
		g.zoom = 1.57
		for z in range(g.state.zone_count()):
			g.cam = g.state.layout.ZONE_POINTS[z]
			g.clamp_map()
			await show_case(g,"01-%d-district-%d"%[city,z])
		var active_id := 0
		g.state.open_job(active_id)
		g.cam = g.lot_world(active_id)
		g.clamp_map()
		await show_case(g,"01-%d-service"%city)
		require(not g.service_trace.is_empty(),"Van has a road in city "+str(city))
		g.state.active = false
	g.state.city_id = 0
	g.state.layout = load(g.Cities.PLAYABLE[0].layout)
	g.reload_map()
	for sample in [["Pomaluj pokój","paint"],["Nałóż i wyrównaj tynk","plaster"],
			["Dotnij i ułóż panele","planks"],["Zafuguj narożniki","grout"],
			["Ułóż nowe pokrycie","shingles"],["Wylej fundament","pour"],["Wymuruj ściany","masonry"]]:
		require(g.work_phase(sample[0]) == sample[1], "Instruction: "+sample[0])
	g.zoom = 1.53
	g.cam = Vector2(280,421)
	g.clamp_map()
	g.elapsed = 8.6
	await show_case(g,"01-kolobrzeska")
	var expected := 0.0
	for trade in range(5):
		var id: int = 0 if trade == 0 else 4+g.state.lot_count()*trade+(32 if trade == 4 else 9)
		var quote: Dictionary = g.state.details(id).duplicate(true)
		# Independent fixture quotes exercise exact stages without relying on a given market seed.
		if trade == 1:
			quote["rooms"] = ["Salon","Sypialnia"]
			quote["room_trades"] = [1,0]
			quote["tasks"] = [["Zerwij starą podłogę",0,6.0,3],["Dotnij i ułóż panele",0,10.0,3],
				["Załóż listwy",0,4.8,3],["Nałóż tynk",1,5.0,0],["Pomaluj pokój",1,6.0,0]]
		g.state.open_job(id, quote)
		g.screen = "play"
		var task := 1
		var tasks: Array = g.state.details(id).tasks
		g.state.progress[0] = 1.0
		g.state.progress[task] = .57
		g.working = task
		g.pos = g.STATIONS[int(tasks[task][1])]+Vector2(12,6)
		g.destination = g.pos
		g.state.helper = trade == 1
		g.crew_task = 3 if trade == 1 else -1
		if trade == 1:
			g.state.progress[3] = .73
			g.worker = g.STATIONS[1]+Vector2(-24,0)
		if trade == 3:
			g.state.progress[1] = 1.0
			g.state.progress[2] = .58
			g.working = 2
			g.pos = g.STATIONS[1]+Vector2(12,6)
			g.destination = g.pos
		if trade == 4:
			g.state.progress[1] = .79
			g.state.progress[2] = .52
		expected = float(g.state.progress[task])
		await show_case(g,"02-roboty-%d"%trade)
		require(is_equal_approx(g.state.progress[task],expected),"Rendering must not change job progress")
		require(g.hits.any(func(hit): return hit[1] == "task" and int(hit[2]) == g.working),"Job still has its touch target")
		if trade == 0:
			g.screen = "city"
			await show_case(g,"03-dojazd")
			g.elapsed += 2.8
			await show_case(g,"04-na-miejscu")
			require(absf(g.map_work_progress()-(1.0+.57)/2.0)<.01,"On-map progress reflects the job")
		g.state.active = false
	print("VISUAL_PILOT ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
