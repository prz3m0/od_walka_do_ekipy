extends SceneTree
# Records scripted states from the game renderer, isolated from real saves.
const Game = preload("res://game.tscn")

func _initialize() -> void: call_deferred("run")

func live_frames(g: Node2D, frames: int, step: Callable) -> void:
	for i in range(frames):
		g.elapsed += 1.0/25
		step.call(float(i)/maxi(1,frames-1))
		g.queue_redraw()
		await RenderingServer.frame_post_draw

func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.cam = Vector2(280,421)
	g.zoom = 1.38
	g.clamp_map()
	g.elapsed = 9.0
	await live_frames(g,50,func(p:float):
		g.zoom = lerpf(1.38,1.95,p)
		g.cam = Vector2(280,421).lerp(Vector2(276,422),p)
		g.clamp_map()
	)
	g.state.open_job(0)
	g.screen = "play"
	g.state.progress[0] = 1.0
	g.working = 1
	g.pos = g.STATIONS[0]+Vector2(10,5)
	g.destination = g.pos
	await live_frames(g,56,func(p:float):
		g.state.progress[1] = minf(.98,p)
	)
	var id: int = 4+g.state.lot_count()+9
	var quote: Dictionary = g.state.details(id).duplicate(true)
	quote["name"] = "Podłoga, tynk i malowanie"
	quote["rooms"] = ["Salon","Sypialnia"]
	quote["room_trades"] = [1,0]
	quote["tasks"] = [["Zerwij starą podłogę",0,6.0,3],["Dotnij i ułóż panele",0,10.0,3],
		["Załóż listwy",0,4.8,3],["Nałóż tynk",1,5.0,0],["Pomaluj pokój",1,6.0,0]]
	g.state.open_job(id,quote)
	g.state.progress[0] = 1.0
	g.state.helper = true
	g.crew_task = 3
	g.worker = g.STATIONS[1]+Vector2(-24,0)
	await live_frames(g,57,func(p:float):
		g.state.progress[1] = lerpf(.04,.97,p)
		g.state.progress[3] = lerpf(.08,.98,p)
	)
	g.screen = "city"
	g.zoom = 1.74
	g.cam = Vector2(300,443)
	await live_frames(g,75,func(_p:float): pass)
	quit()
