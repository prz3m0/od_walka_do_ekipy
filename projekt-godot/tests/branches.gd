extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := 0
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
func run() -> void:
	var g := G.instantiate()
	root.add_child(g)
	var s = g.state
	s.cash = 30000
	s.reputation = 28
	s.jobs_done = 10
	s.away_jobs = S.BRANCH_JOBS
	s.van = true
	s.expanded = true
	ck(s.hire() and s.equip_crew() and s.buy_gear(3),"home equipment")
	ck(s.buy_branch() and s.visit_city(1),"open branch")
	ck(not s.helper and s.gear.is_empty(),"separate equipment")
	ck(s.hire() and s.hire() and s.hire() and s.staffed() == 3 and S.STAFF_MAX == 12,"branch staff (3 of 12)")
	ck(s.equip_crew() and s.buy_gear(3) and s.buy_gear(7),"branch tools")
	var big: int = S.LOT_START + s.lot_count()
	s.market_wave = s.market_cycle()
	s.market = {big:60}
	g.dispatch("start",big)
	ck(s.active and s.job == big,"large job accepted manually")
	g.dispatch("handoff")
	ck(g.screen == "city" and s.crew_until > s.market_time,"handed off")
	var due: float = s.crew_until
	g.dispatch("visit",0)
	ck(not s.active and s.staffed() == 1 and (7 not in s.gear),"back home while away crew works")
	var ids: Array = s.offers()
	for id in ids:
		if s.begin(id): break
	ck(s.active,"simultaneous work at home")
	var own: int = s.job
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var restored := S.new()
	restored.restore(snapshot)
	ck(restored.active and restored.job == own,"both jobs persisted")
	restored.market_time = due + .1
	var before := restored.cash
	ck(restored.tick_branches(false) and restored.cash > before and restored.active and restored.job == own,"background invoicing preserves active work")
	ck(not restored.tick_branches(false),"pays only once")
	ck(restored.branch_events.size() == 2,"start and finish messages persist")
	ck(restored.ranking().size() == 3 and restored.ranking() == restored.ranking(),"stable city ranking")
	ck(not restored.visit_city(1),"do not abandon manual work without handoff")
	for i in range(restored.progress.size()): restored.step(1000,i,-1)
	restored.invoice()
	ck(restored.visit_city(1) and restored.staffed() == 3 and not restored.active,"restore local equipment and finished job")
	ck(restored.buy_auto(),"upgrade assistant automation")
	restored.market_wave = restored.market_cycle()
	restored.market = {big:64,0:64}
	ck(restored.try_auto() and restored.job == 0,"automaton skips specialty and starts small task")
	ck(not restored.try_auto(),"automation cannot stack jobs")
	print("v0.11 branches, crew, ranking and automation: ", "PASS" if failed == 0 else "FAIL")
	quit(int(failed > 0))
