extends SceneTree

const State = preload("res://state.gd")
const Game = preload("res://game.tscn")
var fails := 0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, desc: String) -> void:
	if not ok:
		fails += 1
		push_error(desc)

func wait_for_draw() -> void:
	for i in range(7): await process_frame

func tap(g: Node2D, action: String, id: int) -> void:
	await wait_for_draw()
	for hit in g.hits:
		if hit[1] != action or hit[2] != id: continue
		for press in [true,false]:
			var e := InputEventScreenTouch.new()
			e.pressed = press
			e.index = 0
			e.position = g.get_global_transform_with_canvas()*hit[0].get_center()
			g._input(e)
		await wait_for_draw()
		return
	check(false,"missing touch target: %s %d" % [action,id])

func verify_state() -> void:
	var s := State.new()
	s.cash = 40000
	s.reputation = 8
	var original := s.cash
	check(not s.upgrade_tool(3) and s.cash == original,"unowned tool cannot be upgraded")
	check(s.hire() and s.buy_gear(3) and s.tool_level(3) == 1,"hire and use standard company saw")
	check(s.tool_level(0) == 1 and s.crew_kit == 0,"starter roller, no crew kit")
	var q := {"name":"Mieszkanie","client":"Test","rooms":["Salon","Sypialnia"],"pay":1750,"rep":2,
		"room_scopes":["Podłoga","Malowanie"],"tasks":[["Ułóż panele",0,10.0,3],["Pomaluj",1,10.0,0]]}
	var id := State.LOT_START+s.lot_count()+2
	s.open_job(id,q)
	check(s.crew_can_do(0) and not s.crew_can_do(1),"floor uses shared saw; paint needs own kit")
	s.step(1,-1,0)
	check(is_equal_approx(s.progress[0],.08/State.WORK_TIME_SCALE*s.crew_speed()),"helper can do floors alone")
	s.progress[0] = 0.0
	s.step(1,0,-1)
	var solo := s.progress[0]
	s.progress[0] = 0.0
	s.step(1,0,0)
	check(s.progress[0] > solo and s.parallel_time > 0,"one floor task progresses faster together")
	check(s.equip_crew() and s.crew_can_do(1),"base crew painting kit")
	s.step(1,0,1)
	check(s.progress[1] > 0,"floor and paint can proceed in parallel")
	var before := s.cash
	var saw_cost: int = s.tool_upgrade_cost(3)
	check(s.upgrade_tool(3) and before-s.cash == saw_cost and s.tool_level(3) == 2 and s.tool_upgrade_cost(3) > saw_cost,"one paid saw level-up, next level costs more")
	s.progress[0] = 0.0
	s.step(1,0,-1)
	check(is_equal_approx(s.progress[0],solo*1.45),"level-two saw accelerates floor")
	check(s.upgrade_tool(0) and s.tool_level(0) == 2,"roller reaches level two")
	var persisted := State.new()
	persisted.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	check(persisted.active and persisted.cash == s.cash and persisted.tool_level(3) == 2 and persisted.tool_level(0) == 2 and persisted.progress.size() == s.progress.size() and is_equal_approx(persisted.progress[0],s.progress[0]) and is_equal_approx(persisted.progress[1],s.progress[1]) and persisted.task_tool(0) == 3,"levels and active-job progress persist")
	for gear in [1,2,4,5,6,7]:
		check(s.buy_gear(gear) and s.tool_level(gear) == 1 and s.upgrade_tool(gear) and s.tool_level(gear) == 2,"gear purchase and upgrade: "+str(gear))
	var v6 := s.snapshot()
	v6.version = 6
	v6.erase("pro_tools")
	v6.active_quote = s.previous_details(id)
	v6.progress = [.33,0,0]
	persisted.restore(JSON.parse_string(JSON.stringify(v6)))
	check(persisted.active and persisted.details(id).name == "Wymiana podłogi" and persisted.progress[0] == .33 and persisted.tool_level(3) == 1 and persisted.tool_level(0) == 2,"migrate active v0.7 with existing roller upgrade")
	s.open_job(id,{"name":"Dwie podłogi","client":"Test","rooms":["Salon","Sypialnia"],"pay":1800,"rep":2,
		"tasks":[["Ułóż podłogę",0,10.0,3],["Ułóż podłogę",1,10.0,3]]})
	check(not s.shared_tool_busy(0,1),"second saw available with specialty kit")
	s.gear.erase(7)
	check(s.shared_tool_busy(0,1),"one saw reserved for one station")
	s.step(1,0,1)
	check(s.progress[0] > 0 and s.progress[1] == 0,"worker waits for shared saw in different room")

func run() -> void:
	verify_state()
	var g := Game.instantiate()
	root.add_child(g)
	g.state.cash = 8000
	g.state.reputation = 12
	g.state.jobs_done = 5
	check(g.state.hire(),"hire for UI path")
	await tap(g,"tools",-1)
	await tap(g,"gear",3)
	check(g.state.tool_level(3) == 1,"purchase saw using touch")
	await tap(g,"gear_pro",3)
	check(g.state.tool_level(3) == 2,"upgrade saw using touch")
	await tap(g,"city",-1)
	var id := -1
	for wave in range(1,12):
		g.state.market_time = wave*State.WINDOW+.1
		for candidate in g.state.offers():
			if g.state.trade_id(candidate) == 1 and g.state.can_begin(candidate):
				id = candidate
				break
		if id >= 0: break
	check(id >= 0,"floor quote on actual market")
	if id >= 0:
		await tap(g,"board",-1)
		await tap(g,"locate_offer",id)
		await tap(g,"start",id)
		var floor := -1
		for i in range(g.state.progress.size()):
			if g.state.available(i) and g.state.task_tool(i) == 3:
				floor = i
				break
		check(floor >= 0,"floor task available and associated with saw")
		if floor >= 0:
			await tap(g,"assign",floor)
			check(g.crew_task == floor,"worker receives floor task via real button without buying a second kit")
			g.select_task(floor)
			for frame in range(120): g._process(1.0/60)
			check(g.state.parallel_time > 0 and g.state.progress[floor] > 0,"crew and player work together at same floor station")
	print("v0.8 equipment and flooring touch path: ", "PASS" if fails == 0 else "FAIL")
	quit(int(fails > 0))
