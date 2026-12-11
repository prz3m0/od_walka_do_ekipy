extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := false
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func first_paint(s) -> int:
	for id in s.offers():
		if id >= S.LOT_START and s.trade_id(id) == 0 and not s.is_referral(id) and s.side_block(id).is_empty(): return id
	return -1

func run() -> void:
	var s := S.new()
	s.use_city(0)
	s.career_seed = 77
	s.cash = 90000
	s.reputation = 320
	s.jobs_done = 10
	s.van = true
	s.home_van_level = 1
	s.unlocked = [0,1,2,3]
	s.firm_level = 3
	for i in range(5): s.hire()
	ck(s.staffed() == 3,"level 3 firm hires up to 3")
	s.firm_level = 6
	ck(s.expansion_options().size() == 19 and s.expansion_options().slice(0,2) == [1,2],"second market can be any other city")
	ck(s.unlock_expansion(2) and s.expanded and s.expansion_city() == 2,"expansion to Szczecin")
	var pick: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var rp := S.new()
	rp.restore(pick)
	ck(rp.expansion_city() == 2,"expansion choice survives save")
	s.expansion_pick = -1
	s.away_jobs = 3
	ck(s.buy_branch(),"first branch")
	for i in range(10): s.hire()
	ck(s.staffed() == S.STAFF_MAX,"home can hire 12 after branch")
	ck(s.side_slots(s.staffed()) == 2 and s.main_crew_size() == 6,"12 people = main crew of 6 + two crews of 3")
	s.gear.append(3)
	s.crew_kit = 1
	s.market_time = S.WINDOW*3+1.0
	var id := first_paint(s)
	ck(id >= 0,"offer for second crew")
	var cash := s.cash
	ck(s.send_side_crew(id),"second crew takes a job")
	ck(s.cash < cash and id not in s.offers() and s.side_busy_in(0) == 1,"second crew pays materials and takes the offer off the board")
	var rep := s.reputation
	var jobs := s.jobs_done
	s.market_time = float(s.side_crews[0].until)+1.0
	ck(s.settle_side_crews(),"second crew finishes")
	ck(s.reputation > rep and s.jobs_done == jobs+1 and s.side_crews.is_empty(),"second crew pays out")
	# Oddział: 6 osób = 2 ekipy, osobne auto.
	ck(s.visit_city(1),"visit branch")
	ck(s.van_level() == 0 and s.buy_van() and s.van_level() == 1,"branch buys its own van")
	ck(s.upgrade_van() and s.van_level() == 2,"branch van upgrades separately")
	for i in range(6): s.hire()
	ck(s.staffed() == 6 and s.side_slots(6) == 1,"6 people in branch = 2 crews")
	ck(s.visit_city(0) and s.van_level() == 1,"home van unchanged")
	# Kolejny oddział i tryb prezesa.
	ck(s.more_branch_options().size() == 18 and s.more_branch_options()[0] == 2,"third city can become a branch")
	s.firm_level = 5
	ck(not s.boss_unlocked(),"boss mode needs level 6")
	s.firm_level = 6
	ck(s.buy_more_branch(2) and s.branch_cities().size() == 2,"second branch bought")
	ck(s.boss_unlocked(),"boss mode unlocked with branches and 300 REP")
	ck(s.can_visit(2) and s.visit_city(2) and s.city_id == 2 and s.van_level() == 0,"new branch has its own van slot")
	ck(s.buy_van() and s.city_van_level(2) == 1 and s.city_van_level(1) == 2,"vans stay separate per branch")
	ck(s.visit_city(0),"back home")
	ck(s.weekly_costs().rent == S.RENT_HOME+S.RENT_BRANCH+roundi(S.RENT_BRANCH*1.5),"rent for two branches, Szczecin dearer")
	s.boss_on = true
	s.auto_level = 3
	s.auto_on = true
	s.market_time += S.WINDOW
	s.tick_branches(true,false)
	ck(s.active and s.crew_until >= 0.0,"boss mode: HQ crew takes a job alone")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var r := S.new()
	r.restore(snap)
	ck(r.extra_branches == s.extra_branches and r.branch_vans == s.branch_vans and r.boss_on and r.side_crews.size() == s.side_crews.size() and r.staffed() == 12,"v0.22 fields survive save")
	var g := G.instantiate()
	root.add_child(g)
	for i in range(3): await process_frame
	g.enter_career(s)
	g.dispatch("base")
	g.dispatch("base_tab",3)
	for i in range(3): await process_frame
	g.dispatch("base_tab",0)
	for i in range(3): await process_frame
	print("CREWS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
