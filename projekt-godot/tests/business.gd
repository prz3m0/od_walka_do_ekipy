extends SceneTree

const State = preload("res://state.gd")
const Game = preload("res://game.tscn")
var fails := 0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, desc: String) -> void:
	if not ok:
		fails += 1
		push_error(desc)

func actionable(s: RefCounted) -> int:
	for id in s.offers():
		if s.can_begin(id): return id
	return -1

func finish(s: RefCounted) -> int:
	for i in range(s.progress.size()):
		s.step(1000,i,-1)
	return s.invoice()

func persisted(s: RefCounted) -> RefCounted:
	var p := State.new()
	p.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	return p

func verify_economy(home: int) -> void:
	var s := State.new()
	s.use_city(home)
	s.company_name = "Dom i spółka"
	s.career_seed = 908
	s.cash = 16000
	s.firm_level = 1
	check(not s.buy_van() and not s.unlock_expansion() and not s.buy_wholesale(1),"early investments are gated")
	s.firm_level = 6
	s.jobs_done = 4
	s.reputation = 15
	check(s.buy_gear(3) and s.unlock_zone(1),"home district opened")
	var before := s.cash
	check(s.buy_van() and s.cash == before-State.VAN_COST and not s.buy_van(),"one van fee")
	check(not s.unlock_expansion(),"van alone does not unlock market")
	check(not s.buy_wholesale(2),"preferred deal requires first agreement")
	var job := actionable(s)
	var standard := s.material_quote(job)
	before = s.cash
	check(s.buy_wholesale(1) and s.cash == before-s.supplier_fee(0,1),"one-time contract charge")
	check(s.material_quote(job) == standard-floori(standard*s.supplier_rate(0,1)/100.0),"visible materials reflect contract")
	s.jobs_done = 5
	var home_board := s.offers()
	before = s.cash
	var other := 1-home
	check(s.unlock_expansion() and s.cash == before-State.EXPANSION_COST and not s.unlock_expansion(),"single market entry fee")
	check(s.visit_city(other) and s.city_id == other and s.home_city == home and s.company_name == "Dom i spółka" and s.cash == before-State.EXPANSION_COST and 3 in s.gear,"expansion shares identity, balance and tools")
	check(not s.zone_open(1) and s.wholesale == 0,"district licences and wholesale contracts stay local")
	job = actionable(s)
	var materials := s.material_quote(job)
	var quote := s.details(job).duplicate(true)
	var travel := s.travel_fee(job)
	check(travel == State.COMMUTE and s.materials(job) == travel+materials and int(quote.pay) > int(s.previous_details(job).pay),"new market charges travel and quotes higher payouts")
	before = s.cash
	check(s.begin(job) and s.cash == before-materials-travel and not s.visit_city(home),"one upfront charge, no travel mid-job")
	s.step(1,0,-1)
	s.hire()
	var alt: int = s.supplier_list().size()-1
	check(s.buy_wholesale(1,alt) and s.supplier == alt and s.buy_wholesale(2,alt) and s.material_quote(job) == materials,"second local wholesaler; new deal doesn't change accepted costs")
	var balance := s.cash
	var p := persisted(s)
	check(p.home_city == home and p.city_id == other and p.active and p.cash == balance and p.travel_paid == travel and p.progress[0] > 0 and p.details(job) == quote,"active away quote and every cost resume")
	s = p
	check(finish(s) == int(quote.pay) and s.cash == balance+int(quote.pay) and s.last_material == materials and s.last_travel == travel,"receipt splits costs and pays once")
	check(s.away_jobs == 1 and not s.buy_branch(),"first out-of-town job counts towards branch")
	var prior_id := job
	check(s.visit_city(home) and s.zone_open(1) and s.offers() == home_board,"same-wave home board and districts resume")
	check(s.visit_city(other) and not s.zone_open(1) and not s.can_begin(prior_id),"travel doesn't reissue the finished quote")
	for i in range(2):
		s.market_time = (s.market_cycle()+1)*State.WINDOW
		var candidate := actionable(s)
		check(candidate >= 0 and s.begin(candidate),"can take more local work")
		check(finish(s) > 0,"settle local work")
	check(s.away_jobs == State.BRANCH_JOBS,"branch threshold reached")
	before = s.cash
	check(s.buy_branch() and s.cash == before-State.BRANCH_COST and not s.buy_branch(),"branch fee is one-time")
	check(s.commute_rate() == State.LOCAL_TRAVEL and s.travel_fee(actionable(s)) == State.LOCAL_TRAVEL,"branch uses local delivery before buying a van")
	s = persisted(s)
	check(s.wholesale == 2 and s.supplier == s.supplier_list().size()-1 and s.van and s.branch and s.expanded and s.away_jobs == State.BRANCH_JOBS and s.city_id == other,"investments survive restart")
	check(s.visit_city(home) and s.zone_open(1) and s.wholesale == 1 and s.supplier == 0,"home unlocks and home contract survive restarting from other city")
	check(s.visit_city(other),"revisit expansion")
	s.branch = false
	s.cash = 0
	check(actionable(s) >= 0 and s.materials(actionable(s)) == 0,"customer-paid basic work prevents remote cash deadlock")

func tap(g: Node2D, action: String, id: int) -> void:
	for i in range(8): await process_frame
	for hit in g.hits:
		if hit[1] != action or hit[2] != id: continue
		var r: Rect2 = hit[0]
		for down in [true,false]:
			var e := InputEventScreenTouch.new()
			e.position = g.get_global_transform_with_canvas()*r.get_center()
			e.pressed = down
			e.index = 0
			g._input(e)
		for i in range(8): await process_frame
		return
	check(false,"visible touch action: %s %d" % [action,id])

func verify_ui() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	g.state.cash = 16000
	g.state.reputation = 15
	g.state.jobs_done = 5
	await tap(g,"base",-1)
	await tap(g,"base_tab",2)
	await tap(g,"wholesale",1)
	await tap(g,"base_tab",1)
	await tap(g,"van",-1)
	await tap(g,"base_tab",3)
	await tap(g,"expansion",-1)
	await tap(g,"visit",1)
	check(g.screen == "city" and g.state.city_id == 1 and g.state.home_city == 0 and g.map_art != null,"actual map switches from expansion tab")
	g.state.away_jobs = State.BRANCH_JOBS
	await tap(g,"base",-1)
	await tap(g,"base_tab",3)
	await tap(g,"branch",-1)
	check(g.state.branch and g.state.commute_rate() == State.LOCAL_TRAVEL,"branch purchase via touch")
	await tap(g,"visit",0)
	check(g.screen == "city" and g.state.city_id == 0,"return home via touch")
	# Real disk persistence paths even when using a simulated Android surface.
	g.qa = false
	var separate := State.new()
	separate.use_city(1)
	separate.company_name = "Druga firma"
	separate.cash = 995
	check(g.write_data(g.city_save(1),separate.snapshot()),"seed independent Koszalin save")
	check(g.state.visit_city(1) and g.save_game(),"save the Białogard company from Koszalin")
	check(g.resume_city(0) and g.state.city_id == 1 and g.state.home_city == 0 and g.state.branch,"main career restores position from home file")
	check(g.resume_city(1) and g.state.company_name == "Druga firma" and g.state.cash == 995 and not g.state.expanded,"separate existing career remains intact")
	g.queue_free()

func run() -> void:
	verify_economy(0)
	verify_economy(1)
	await verify_ui()
	print("v0.9 company investments, shared expansion and touch path: ", "PASS" if fails == 0 else "FAIL")
	quit(int(fails > 0))
