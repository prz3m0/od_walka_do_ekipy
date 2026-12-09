extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := 0

func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func tap(g: Node2D, action: String, id: int = -1) -> void:
	for i in range(5): await process_frame
	for hit in g.hits:
		if hit[1] == action and hit[2] == id:
			var r: Rect2 = hit[0]
			for down in [true,false]:
				var e := InputEventScreenTouch.new()
				e.position = g.get_global_transform_with_canvas()*r.get_center()
				e.pressed = down
				g._input(e)
			for i in range(5): await process_frame
			return
	ck(false,"visible touch button "+action)

func offers(s: S, entries: Array) -> void:
	s.market_wave = s.market_cycle()
	s.market.clear()
	for id in entries: s.market[id] = 64

func setup() -> S:
	var s := S.new()
	s.cash = 30000
	s.career_seed = 3150
	s.reputation = 28
	s.van = true
	s.expanded = true
	s.away_jobs = S.BRANCH_JOBS
	s.hire()
	s.equip_crew()
	s.buy_branch()
	s.branch_events.clear()
	return s

func run() -> void:
	var s := setup()
	var cash := s.cash
	ck(s.buy_auto() and s.auto_level == 1 and s.auto_on and s.cash == cash-S.AUTO_FEES[1],"buy level 1")
	offers(s,[0,1,2])
	ck(s.try_auto() and s.job == 1,"chooses highest net profit, not first, and skips larger paint")
	var ends := s.crew_until
	s.market_time = ends
	ck(s.tick_branches(false) and not s.active,"offline only settles existing job")
	s.market_time = ends+6.0
	offers(s,[0,2])
	ck(not s.try_auto(),"level 1 at six seconds is still waiting")
	s.auto_on = false
	ck(s.buy_auto() and s.auto_level == 2 and not s.auto_on,"upgrade retains toggle")
	s.auto_on = true
	ck(not s.try_auto(),"level 2 at six seconds is still waiting")
	ck(s.buy_auto() and s.auto_level == 3 and S.AUTO_MAX_LEVEL == 6,"upgrade to level 3 of 6")
	ck(s.try_auto() and s.job == 2,"level 3 starts bigger work after five seconds")
	ck(s.visit_city(1) and s.auto_level == 0,"remote branch starts without automation")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var restored := S.new()
	restored.restore(snapshot)
	ck(restored.auto_level == 0 and restored.visit_city(0) and restored.auto_level == 3 and restored.active,"saves separate automation and active crew")
	ck(is_equal_approx(restored.auto_last_finish,restored.crew_until),"persists cooldown")
	restored.restore_equipment({"auto_bought":true,"auto_on":false})
	ck(restored.auto_level == 1 and not restored.auto_on,"legacy purchased but off migration")
	restored.restore_equipment({"auto_bought":true,"auto_on":true})
	ck(restored.auto_level == 1 and restored.auto_on,"legacy purchased and on migration")
	var model := setup()
	model.buy_auto()
	model.buy_auto()
	model.buy_gear(3)
	var floor_id := -1
	var tile_id := -1
	for k in range(model.lot_count()):
		if model.layout.LOTS[k].zone != 0 or model.is_build_site(k): continue
		var candidate := S.LOT_START+model.lot_count()+k
		if floor_id < 0 and model.details(candidate).rooms.size() == 1: floor_id = candidate
		if tile_id < 0: tile_id = S.LOT_START+2*model.lot_count()+k
	ck(floor_id >= 0 and tile_id >= 0,"has test offers")
	if floor_id < 0 or tile_id < 0:
		quit(1)
		return
	model.buy_gear(2)
	offers(model,[floor_id,tile_id,0])
	ck(model.try_auto() and model.job == floor_id,"level 2 picks profitable single floor without tile")
	var end2 := model.crew_until
	model.market_time = end2+14.0
	model.tick_branches(false)
	offers(model,[0])
	ck(not model.try_auto(),"level 2 cooldown blocks at 14 s")
	model.market_time = end2+15.0
	offers(model,[0])
	ck(model.try_auto(),"level 2 cooldown allows at 15 s")
	model.buy_auto()
	model.market_time = model.crew_until+6.0
	model.tick_branches(false)
	offers(model,[tile_id])
	ck(not model.try_auto(),"tile requires separate crew tool set")
	model.buy_gear(7)
	var roof := tile_id+model.lot_count()
	model.buy_gear(1)
	model.buy_gear(4)
	offers(model,[tile_id,roof])
	model.cash = model.materials(tile_id)+S.RESERVE-1
	ck(not model.try_auto() and not model.active,"keeps cash reserve")
	model.cash = 30000
	ck(model.try_auto() and model.job == tile_id,"level 3 takes equipped tile work but never a more profitable roof")
	var bot := setup()
	bot.buy_auto()
	offers(bot,[0])
	ck(bot.visit_city(1) and not bot.tick_branches(false),"no new job while game is closed")
	ck(bot.tick_branches() and bot.city_id == 1 and not bot.active,"other city works without moving player")
	ck(bot.visit_city(0) and bot.active and bot.job == 0,"job is in correct city")
	var g := G.instantiate()
	root.add_child(g)
	g.state = setup()
	g.dispatch("base")
	await tap(g,"base_tab",3)
	await tap(g,"buy_auto")
	ck(g.state.auto_level == 1,"buys through Expansion UI")
	await tap(g,"toggle_auto")
	await tap(g,"buy_auto")
	ck(g.state.auto_level == 2 and not g.state.auto_on,"upgrades through UI without turning itself on")
	print("v0.13 automation upgrade: ", "PASS" if failed == 0 else "FAIL")
	quit(int(failed > 0))
