extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := false

func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func wait_ui() -> void:
	for i in range(5): await process_frame

func tap(g:Node2D,action:String,id:int=-1) -> void:
	for hit in g.hits:
		if hit[1] == action and hit[2] == id:
			for down in [true,false]:
				var e := InputEventScreenTouch.new()
				e.position = g.get_global_transform_with_canvas()*Rect2(hit[0]).get_center()
				e.pressed = down
				g._input(e)
			await wait_ui()
			return
	ck(false,"Missing visible action: "+action)

func run() -> void:
	var g := G.instantiate()
	root.add_child(g)
	await wait_ui()
	var s := S.new()
	s.career_seed = 145
	s.cash = 30000
	s.reputation = 80
	s.unlocked = [0,1,2,3]
	var before_rivals := s.ranking(1)
	ck(before_rivals.size()==3 and s.max_rival_district_rep(1)>0,"Two established opponents even before first local job")
	var chosen := -1
	for id in range(S.LOT_START,S.LOT_START+s.lot_count()):
		if s.district_for_job(id)==1 and not s.is_build_site(s.lot_id(id)): chosen = id; break
	ck(chosen>=0,"District one has a paint contract")
	s.open_job(chosen)
	var gain := int(s.details(chosen).rep)
	for i in range(s.progress.size()): s.progress[i]=1.0
	s.invoice()
	ck(s.district_rep(1)==gain and s.district_rep(0)==0 and s.reputation==80+gain,"Only the completed job's district gains, in addition to global score")
	var fast0 := s.rival_total_rep(0)
	var fast1 := s.rival_total_rep(1)
	s.reputation += 30
	s.local_rep += 30
	ck(s.rival_total_rep(0)>fast0 and s.rival_total_rep(1)>fast1 and s.reputation>s.rival_total_rep(0) and s.rival_total_rep(0)>s.rival_total_rep(1),"Distinct, dynamic overall gaps")
	s.district_points["1"] = 65
	ck(s.rival_district_rep(1,0)>s.rival_district_rep(1,1),"Local rivals also have distinct pursuit gaps")
	g.enter_career(s)
	g.set_process(true)
	g.dispatch("rank")
	await wait_ui()
	await tap(g,"rank_scope",1)
	await tap(g,"rank_scope",1)
	ck(g.rank_zone==1,"Touch opens district ranking")
	await tap(g,"upgrade_campaign")
	await tap(g,"upgrade_campaign")
	await tap(g,"upgrade_campaign")
	ck(s.campaign_level==3,"Campaign levels purchasable through UI")
	var target := s.rival_district_rep(1,0)
	var unaffected := s.rival_district_rep(0,0)
	var other := s.rival_district_rep(1,1)
	var global := s.rival_total_rep(0)
	var campaign_cash := s.cash
	await tap(g,"campaign",0)
	var effect := target-s.rival_district_rep(1,0)
	ck(effect in [0,S.CAMPAIGN_IMPACT[3]] and s.cash==campaign_cash-S.CAMPAIGN_FEE[3],"Campaign charge and bounded outcome")
	ck(s.rival_district_rep(0,0)==unaffected and s.rival_district_rep(1,1)==other and s.rival_total_rep(0)<=global,"Campaign touches only selected opponent and district")
	ck(s.launch_campaign(1,0)==-1 and s.launch_campaign(0,0)==-1,"No second campaign against the same firm in one offer wave")
	var rep_before := s.reputation
	ck(s.launch_campaign(1,1)>=0 and s.reputation==rep_before-S.CAMPAIGN_REP[3],"Parallel campaign against another firm costs REP")
	var successes := 0
	var misses := 0
	for w in range(1,201):
		s.market_time = S.WINDOW*w
		s.rival_losses.clear()
		var result := s.launch_campaign(1,0)
		if result>0: successes+=1
		elif result==0: misses+=1
		s.cash = 30000
		s.reputation = 500
	ck(successes>125 and misses>10,"Campaign succeeds often at level 3 but is never guaranteed")
	s.van = true
	s.expanded = true
	s.branch = true
	var local_date := s.district_rep(1)
	ck(s.visit_city(1) and s.district_rep(1)==0 and s.max_rival_district_rep(1)>0,"New city has independent district scores and active competitors")
	ck(s.campaign_level==3 and s.visit_city(0) and s.district_rep(1)==local_date,"Return restores local points and company campaign level")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var resumed := S.new()
	resumed.restore(snap)
	ck(resumed.district_points==s.district_points and resumed.rival_losses==s.rival_losses and resumed.campaign_level==3,"New fields survive save")
	snap.version = 11
	snap.erase("campaign_level")
	for record in snap.city_records.values():
		for key in ["district_points","rival_losses","rival_wins","campaign_waves"]: record.erase(key)
	resumed.restore(snap)
	ck(resumed.reputation==s.reputation and resumed.cash==s.cash and resumed.district_rep(1)==0 and resumed.campaign_level==0,"0.17 migration keeps real existing scores without guessing historic districts")
	print("DISTRICT_REPUTATION ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
