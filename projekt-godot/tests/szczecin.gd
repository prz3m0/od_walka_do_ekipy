extends SceneTree
const Game = preload("res://game.tscn")
const Cities = preload("res://city_catalog.gd")
const S = preload("res://state.gd")
var failed := 0
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)
func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	await process_frame
	g.dispatch("pick_city",2)
	g.company_edit.text = "Ekipa znad Odry"
	g.dispatch("save_company")
	var s = g.state
	ck(g.screen == "city" and s.city_id == 2 and Cities.name_for(2) == "Szczecin","new Szczecin career")
	ck(s.zone_count() == 16 and s.layout.LOTS.size() >= 150 and s.layout.BUILD_PLOTS.size() >= 15 and s.rival_count() == 4 and s.supplier_list().size() == 3,"sixteen districts, many lots, 4 rivals, 3 suppliers")
	ck(s.layout.ZONE_POLYGONS.size() == 16 and s.layout.ZONE_PARENTS.size() == 16,"district geometry")
	for k in range(s.lot_count()):
		var lot: Dictionary = s.layout.LOTS[k]
		ck(Geometry2D.is_point_in_polygon(Vector2(lot.x,lot.y),PackedVector2Array(s.layout.ZONE_POLYGONS[int(lot.district)])),"lot %d inside its district" % k)
	ck(s.expansion_city() == 1,"Szczecin expands to Koszalin")
	s.cash = 2000
	var offers: Array = s.offers()
	ck(offers.size() > 0,"offers on the board")
	var job: int = int(offers[0])
	ck(s.district_for_job(job) == 0 or s.zone_open(s.district_for_job(job)),"offer in an open district")
	g.dispatch("start",job)
	ck(s.active,"job accepted")
	for i in range(s.progress.size()): s.progress[i] = 1.0
	var rep_before: int = s.district_rep(s.district_for_job(job))
	g.dispatch("invoice")
	ck(s.district_rep(s.district_for_job(job)) > rep_before,"district reputation grows in Szczecin")
	ck(s.ranking(0).size() >= 3,"district ranking with rivals")
	s.jobs_done = 50; s.reputation = 60; s.cash = 99999
	s.gear.append_array([1,3]); s.hire(); s.equip_crew()
	ck(not s.zone_eligible(1),"Szczecin district needs level 2")
	s.upgraded = true; s.pro_tools.append(0); s.tool_tiers["0"] = 3
	ck(s.unlock_zone(1) and s.unlock_zone(2) and s.unlock_zone(3),"unlock tree from Stare Miasto")
	ck(not s.unlock_zone(8),"Łękno needs Śródmieście-Północ first")
	ck(s.unlock_zone(4) and s.unlock_zone(8),"Łękno after its parent")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var r = load("res://state.gd").new()
	r.use_city(2)
	r.restore(snap)
	ck(r.city_id == 2 and r.zone_open(8) and r.district_rep(s.district_for_job(job)) > 0,"Szczecin save restores districts and reputation")
	var sz: S = S.new()
	sz.use_city(2)
	var bg: S = S.new()
	bg.use_city(0)
	ck(sz.price(S.VAN_COST) > bg.price(S.VAN_COST) and bg.price(S.VAN_COST) == S.VAN_COST,"Szczecin purchases cost more")
	ck(sz.zone_fee(1) >= 2*S.ZONE_FEES[1] and sz.zone_level_need(1) == 2 and sz.zone_level_need(8) == 3 and bg.zone_level_need(1) == 0,"Szczecin districts cost more and need levels")
	sz.cash = 100000
	sz.jobs_done = 100
	sz.reputation = 200
	sz.gear.append(3)
	ck(not sz.zone_eligible(1),"level 1 company cannot open a Szczecin district")
	sz.pro_tools.append(0)
	sz.upgraded = true
	ck(sz.company_level() >= 2 and sz.zone_eligible(1),"level 2 tools open it")
	print("SZCZECIN ", "PASS" if failed == 0 else "FAIL")
	quit(1 if failed else 0)
