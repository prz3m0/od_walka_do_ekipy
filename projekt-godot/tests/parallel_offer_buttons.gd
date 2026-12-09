extends SceneTree
# Regression: player in Białogard, Koszalin crew busy, Białogard bot enabled already.
const State = preload("res://state.gd")
const Game = preload("res://game.tscn")
var failed := false

func _initialize() -> void: call_deferred("run")

func ck(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func wait_draw(g: Node2D) -> void:
	g.sheet_progress = 1.0 if not g.sheet_mode.is_empty() else 0.0
	g.queue_redraw()
	for i in range(3): await process_frame

func point_for(g: Node2D, action: String, id: int) -> Vector2:
	for hit in g.hits:
		if hit[1] == action and hit[2] == id: return Rect2(hit[0]).get_center()
	return Vector2(-1,-1)

func tap(g: Node2D, action: String, id: int) -> void:
	await wait_draw(g)
	var p := point_for(g,action,id)
	ck(p.x >= 0,"Active touch action: %s (%d)" % [action,id])
	if p.x < 0: return
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.pressed = down
		e.position = g.get_global_transform_with_canvas()*p
		g._input(e)
	await wait_draw(g)

func put_offers(s: State, jobs: Array) -> void:
	s.market_wave = s.market_cycle()
	s.market.clear()
	for id in jobs: s.market[id] = 60

func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	g.set_process(false)
	var s := State.new()
	s.use_city(1)
	s.career_seed = 3150
	s.cash = 55555
	s.reputation = 316
	s.jobs_done = 12
	s.market_time = 1
	s.van = true
	s.expanded = true
	s.away_jobs = State.BRANCH_JOBS
	ck(s.hire() and s.equip_crew() and s.buy_branch(),"Koszalin base equipped, Białogard branch open")
	# Buy and turn on the Białogard automation while it is idle.
	ck(s.visit_city(0) and s.hire() and s.equip_crew() and s.buy_auto(),"Białogard auto is enabled")
	ck(s.buy_gear(2) and s.buy_gear(7),"Białogard can perform and dispatch bathroom tiles")
	var tile_id := State.LOT_START + 2*s.lot_count() + 9
	put_offers(s,[0,tile_id])
	ck(s.visit_city(1),"Return to Koszalin")
	put_offers(s,[0])
	g.enter_career(s)
	await tap(g,"board",-1)
	await tap(g,"locate_offer",0)
	await tap(g,"crew_offer",0)
	var due := s.crew_until
	ck(s.active and due > s.market_time,"Koszalin crew works")
	await tap(g,"visit",0)
	ck(s.city_id == 0 and not s.active and s.auto_on,"Białogard free on arrival, bot still toggled on")
	g._process(.01) # the same background tick as on Android, before tapping an offer
	ck(not s.active,"The current city's bot does not grab an offer")
	var remote: Dictionary = s.city_records["1"]["work"]
	ck(remote["until"] == due,"Koszalin deadline untouched")
	await tap(g,"board",-1)
	await tap(g,"locate_offer",tile_id)
	ck(point_for(g,"start",tile_id).x >= 0,"Manual work in Białogard while Koszalin is busy")
	ck(point_for(g,"crew_offer",tile_id).x >= 0,"Białogard crew button independently enabled")
	await tap(g,"start",tile_id)
	ck(s.city_id==0 and s.active and s.job==tile_id,"Białogard now works on a different contract")
	await tap(g,"handoff",-1)
	var local_due := s.crew_until
	ck(local_due > s.market_time,"Białogard crew takes over; both cities busy")
	await tap(g,"board",-1)
	await tap(g,"locate_offer",0)
	ck(point_for(g,"start",0).x < 0,"Cannot stack two jobs in Białogard itself")
	ck(point_for(g,"locate_offer",tile_id).x >= 0,"Local blocker links to Białogard's own job")
	var restored := State.new()
	restored.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	ck(restored.city_id==0 and restored.active and restored.job==tile_id and is_equal_approx(local_due,restored.crew_until),"Active local work survives save")
	ck(is_equal_approx(float(restored.city_records["1"]["work"]["until"]),due),"Background work survives save")
	var cash := restored.cash
	restored.market_time = maxf(local_due,due)+.1
	ck(restored.tick_branches(false) and not restored.active and restored.cash>cash,"Both jobs settle after closing the game")
	ck(not restored.tick_branches(false),"No duplicate settlement")
	print("PARALLEL_OFFER_BUTTONS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
