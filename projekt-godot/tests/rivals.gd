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
	for city in range(3):
		var s := S.new()
		s.use_city(city)
		s.career_seed = 4242+city
		s.jobs_done = 5
		s.cash = 50000
		s.reputation = 40
		for z in range(1,s.zone_count()): s.unlocked.append(z)
		s.district_points["0"] = 40
		var first_dominance := -1
		var vs_player := 0
		var vs_rival := 0
		var seen := {}
		for wave in range(1,301):
			s.market_time = wave*S.WINDOW+1.0
			s.offers()
			for c in s.active_campaigns():
				var key := "%d:%d:%d:%d" % [int(c.z),int(c.by),int(c.target),roundi(float(c.until))]
				if seen.has(key): continue
				seen[key] = true
				if int(c.target) < 0: vs_player += 1
				else: vs_rival += 1
				ck(s.campaign_label(c).contains("→"),"label shows who and against whom")
			if first_dominance < 0:
				for z in range(s.zone_count()):
					if s.district_leader(z) >= 0: first_dominance = wave
		print("city %d: rival reaches 100 at wave %d, campaigns vs player %d, vs rival %d" % [city,first_dominance,vs_player,vs_rival])
		if city == 2: ck(first_dominance == 1 and s.aggressor_id() == 0,"Szczecin: aggressive rival already holds districts")
		else: ck(first_dominance > 40 and first_dominance < 300,"a rival can reach 100 first, but not instantly")
		ck(vs_player + vs_rival >= 10,"rivals run campaigns")
		ck(vs_rival > 0,"rivals fight each other")
		ck(s.branch_events.size() > 0,"player gets news")
		var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
		var r := S.new()
		r.restore(snap)
		ck(r.campaigns.size() == s.campaigns.size() and r.rival_wins == s.rival_wins and r.rival_growth_wave == s.rival_growth_wave,"campaigns and rival growth survive save")
	# Player campaign is listed as in progress.
	var p := S.new()
	p.career_seed = 145
	p.cash = 30000
	p.reputation = 80
	p.jobs_done = 3
	p.unlocked = [0,1,2,3]
	p.campaign_level = 3
	p.market_time = 5.0
	ck(p.launch_campaign(1,0) >= 0,"player campaign launched")
	var live := p.active_campaigns(1)
	ck(live.size() == 1 and int(live[0].by) == -1 and int(live[0].target) == 0,"player campaign shown with target")
	ck(p.campaign_label(live[0]).begins_with("Ty →"),"player label")
	p.market_time += S.CAMPAIGN_SHOW+1
	ck(p.active_campaigns(1).is_empty(),"campaign ends")
	# UI draws district list and ranking with campaigns.
	var g := G.instantiate()
	root.add_child(g)
	for i in range(3): await process_frame
	var s2 := S.new()
	s2.use_city(2)
	s2.jobs_done = 5
	s2.unlocked = [0,1,2,3]
	s2.market_time = 3.0
	s2.add_campaign(1,0,-1,4)
	g.enter_career(s2)
	g.dispatch("rank")
	g.dispatch("rank_district",1)
	for i in range(3): await process_frame
	print("RIVALS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
