extends SceneTree
# v0.30: 17 nowych miast województwa zachodniopomorskiego.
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
	ck(Cities.PLAYABLE.size() == 20,"20 cities")
	var keys := {}
	for c in range(3,Cities.PLAYABLE.size()):
		var info: Dictionary = Cities.PLAYABLE[c]
		ck(not keys.has(info.key),"unique key %s" % info.key)
		keys[info.key] = true
		var s := S.new()
		ck(s.use_city(c),"layout %s" % info.key)
		ck(ResourceLoader.exists(info.art),"art %s" % info.key)
		ck(s.zone_count() == info.zones.size() and s.zone_count() >= 4,"zones %s" % info.key)
		ck(s.layout.ZONE_POLYGONS.size() == s.zone_count() and s.layout.ZONE_PARENTS.size() == s.zone_count(),"geometry %s" % info.key)
		ck(s.layout.LOTS.size() >= 40 and s.layout.BUILD_PLOTS.size() >= 3,"lots %s" % info.key)
		ck(s.layout.SERVICE_ROUTES.size() == s.layout.LOTS.size(),"routes %s" % info.key)
		for k in range(s.lot_count()):
			var lot: Dictionary = s.layout.LOTS[k]
			ck(int(lot.district) < s.zone_count(),"lot district %s %d" % [info.key,k])
		ck(s.supplier_list().size() >= 1 and s.rival_names().size() == 2,"suppliers and rivals %s" % info.key)
		for z in range(s.zone_count()): ck(int(s.layout.ZONE_PARENTS[z]) < z,"parent order %s" % info.key)
		var offers: Array = s.offers()
		ck(offers.size() > 0,"offers %s" % info.key)
	# Kariera w małym mieście, ekspansja i oddział w innym mieście regionu.
	var g := Game.instantiate()
	root.add_child(g)
	await process_frame
	g.dispatch("pick_city",8)
	g.company_edit.text = "Gryfickie Remonty"
	g.dispatch("save_company")
	var st = g.state
	ck(g.screen == "city" and st.city_id == 8,"career in town 8")
	g.dispatch("region")
	ck(g.screen == "region","region screen")
	g.queue_redraw()
	await process_frame
	st.firm_level = 6
	st.van = true
	st.home_van_level = 1
	st.jobs_done = 40
	st.cash = 200000
	g.dispatch("expansion",15)
	ck(st.expanded and st.expansion_city() == 15,"expansion to town 15")
	g.dispatch("visit",15)
	ck(st.city_id == 15,"visited town 15")
	st.away_jobs = 50
	ck(st.buy_branch(),"branch")
	ck(st.buy_more_branch(2),"more branch in Szczecin")
	ck(st.can_visit(2),"visit Szczecin")
	g.dispatch("region_page",1)
	g.dispatch("region_page",1)
	ck(g.region_page == 2,"three region pages")
	g.queue_redraw()
	await process_frame
	print("REGION ", "PASS" if failed == 0 else "FAIL %d" % failed)
	quit(failed)
