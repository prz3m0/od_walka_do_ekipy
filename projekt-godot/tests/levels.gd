extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := false
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
func run() -> void:
	var s := S.new()
	s.use_city(0)
	s.cash = 20000
	s.reputation = 50
	s.jobs_done = 10
	ck(s.firm_level == 1,"new firm starts at level 1")
	ck(not s.hire() and not s.buy_van() and not s.buy_wholesale(1),"level 1: no helper, van or wholesale")
	ck(s.buy_gear(3) and not s.buy_gear(2),"level 1: floors yes, tiles no")
	ck(not s.can_upgrade_campaign(),"level 1: no campaigns")
	var rep := s.reputation
	var cash := s.cash
	ck(s.level_up() and s.firm_level == 2 and s.reputation == rep-S.LV_REP_COST[2] and s.cash == cash-S.LV_CASH_COST[2],"level up spends REP and cash")
	ck(s.hire() and not s.hire() and s.buy_van() and s.buy_wholesale(1) and not s.buy_wholesale(2),"level 2: helper, van, first contract")
	ck(not s.expansion_eligible(),"level 2: no other city yet")
	s.reputation = 60
	ck(s.level_up() and s.firm_level == 3 and s.buy_gear(2) and s.expansion_eligible() and s.can_upgrade_campaign(),"level 3: gear, travel, campaigns")
	s.reputation = 5
	ck(not s.level_up() and s.next_level_block().begins_with("Brakuje"),"blocked level shows reason")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var r := S.new()
	r.restore(snap)
	ck(r.firm_level == 3,"level survives save")
	snap.erase("firm_level")
	snap.branch = true
	snap.expanded = true
	snap.van = true
	r.restore(snap)
	ck(r.firm_level == 4,"old save with a branch gets level 4")
	var g := G.instantiate()
	root.add_child(g)
	for i in range(3): await process_frame
	g.enter_career(s)
	g.dispatch("base")
	for i in range(3): await process_frame
	ck(g.base_tab == 6,"Base opens on the Firma tab")
	print("LEVELS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
