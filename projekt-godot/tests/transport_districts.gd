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
	for i in range(7): await process_frame
	for hit in g.hits:
		if hit[1] == action and hit[2] == id:
			var r: Rect2 = hit[0]
			for down in [true,false]:
				var e := InputEventScreenTouch.new()
				e.position = g.get_global_transform_with_canvas()*r.get_center()
				e.pressed = down
				g._input(e)
			for i in range(7): await process_frame
			return
	ck(false,"visible touch button "+action)

func rich(s: S) -> void:
	s.cash = 55000
	s.reputation = 35
	s.jobs_done = 23
	s.career_seed = 3201

func clone(s: S) -> S:
	var model := S.new()
	model.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	return model

func run() -> void:
	var model := S.new()
	rich(model)
	ck(model.buy_van() and model.van_level() == 1 and model.remote_travel() == S.COMMUTE,"original base buys own vehicle")
	ck(model.upgrade_van() and model.van_level() == 2 and model.remote_travel() < S.COMMUTE,"main upgrade cuts long haul cost")
	ck(model.unlock_expansion() and model.visit_city(1) and not model.upgrade_van(),"can't buy or upgrade from an outpost without a base")
	model.away_jobs = S.BRANCH_JOBS
	ck(model.buy_branch() and model.van_level() == 0 and model.commute_rate() == S.LOCAL_TRAVEL,"new base does not copy vehicle")
	ck(model.hire() and model.equip_crew(),"local capable crew")
	model.market_wave = model.market_cycle()
	model.market = {0:64}
	var price := model.materials(0)
	var no_truck := clone(model)
	ck(no_truck.dispatch_crew(0),"baseline crew order")
	var duration := no_truck.crew_until-no_truck.market_time
	ck(model.buy_van() and model.van_level() == 1 and model.materials(0) == price-S.LOCAL_TRAVEL,"buying local van removes delivery cost")
	var truck := clone(model)
	ck(truck.dispatch_crew(0) and is_equal_approx(truck.crew_until-truck.market_time,duration),"level one doesn't speed up work")
	ck(model.upgrade_van() and model.van_level() == 2 and model.dispatch_crew(0),"local PRO works")
	ck(is_equal_approx(model.crew_until-model.market_time,duration*float(S.VAN_CREW_FACTORS[2])),"PRO speeds up dispatched jobs by 15 percent")
	ck(truck.upgrade_van() and is_equal_approx(truck.crew_until-truck.market_time,duration),"old work deadline does not change")
	ck(model.visit_city(0) and model.van_level() == 2 and model.zone_count() == 4,"switch preserves home vehicle and four districts")
	var persisted := clone(model)
	ck(persisted.visit_city(1) and persisted.van_level() == 2 and persisted.active and persisted.zone_count() == 6,"two separate vehicles and active job persist")
	for city in [0,1]:
		var district := S.new()
		district.use_city(city)
		rich(district)
		district.buy_gear(3)
		district.buy_gear(1)
		district.hire()
		district.equip_crew()
		ck(not district.zone_eligible(3),"annex is initially locked")
		for z in range(1,district.zone_count()):
			ck(district.unlock_zone(z),"area can be licensed "+str(city)+":"+str(z))
		for k in range(district.lot_count()):
			var lot: Dictionary = district.layout.LOTS[k]
			var z: int = district.lot_district(k)
			ck(Geometry2D.is_point_in_polygon(Vector2(lot.x,lot.y),PackedVector2Array(district.layout.ZONE_POLYGONS[z])),"lot inside its assigned district")
		ck(clone(district).unlocked == district.unlocked,"new licenses persist per city")
		var seen := {}
		for wave in range(1,151):
			district.market_time = wave*S.WINDOW
			for id in district.offers(): seen[district.district_for_job(id)] = true
		ck(seen.size() == district.zone_count(),"offers appear in each unlocked district")
	var legacy := model.snapshot()
	legacy.version = 10
	legacy.erase("home_van_level")
	legacy.erase("branch_van_level")
	legacy.unlocked = [0,1,2]
	legacy.city_records["1"]["unlocked"] = [0,1,2]
	legacy.city_records["0"]["unlocked"] = [0,1,2]
	var old := S.new()
	old.restore(JSON.parse_string(JSON.stringify(legacy)))
	ck(old.van_level() == 1 and old.unlocked == [0,1,2,3],"v0.13 vehicle maps to home, owned area retained")
	ck(old.visit_city(1) and old.van_level() == 0 and old.unlocked == [0,1,2,3,4,5],"v0.13 remote licenses migrated and work resumes")
	var g := G.instantiate()
	root.add_child(g)
	g.state = S.new()
	rich(g.state)
	g.state.buy_van()
	g.state.unlock_expansion()
	g.state.visit_city(1)
	g.state.away_jobs = S.BRANCH_JOBS
	g.state.buy_branch()
	g.state.buy_gear(3)
	g.state.buy_gear(1)
	g.state.hire()
	g.state.equip_crew()
	for z in [1,2,4]: g.state.unlock_zone(z)
	g.dispatch("base")
	await tap(g,"base_tab",1)
	await tap(g,"van")
	await tap(g,"van_upgrade")
	ck(g.state.branch_van_level == 2,"touch buys and upgrades van in second city")
	await tap(g,"base_tab",4)
	await tap(g,"district",5)
	ck(g.screen == "city" and g.focus == g.ZONE_LOCK+5,"touch opens sixth district on map")
	await tap(g,"unlock_zone",5)
	ck(g.state.zone_open(5),"touch purchases sixth district")
	print("v0.14 vehicles, road districts, offline saves and touch: ", "PASS" if failed == 0 else "FAIL")
	quit(int(failed > 0))
