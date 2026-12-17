extends SceneTree
# Poprawki po przeglądzie 2026-12-17: druga ekipa bez filii, tablica ofert > 3,
# reklamacja bez gotówki, ocena drugiej ekipy, komunikaty rywali przy filii.
const S = preload("res://state.gd")
var failed := false
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func side_offer(s) -> int:
	for id in s.offers():
		if id >= S.LOT_START and s.trade_id(id) == 0 and not s.is_referral(id) and s.side_block(id).is_empty(): return id
	return -1

func base_firm(city: int) -> S:
	var s := S.new()
	s.use_city(city)
	s.career_seed = 77
	s.cash = 90000
	s.reputation = 320
	s.jobs_done = 10
	s.van = true
	s.home_van_level = 1
	s.unlocked = [0,1,2,3]
	s.firm_level = 6
	for i in range(6): s.hire()
	s.gear.append(3)
	s.crew_kit = 1
	return s

func run() -> void:
	# 1) Druga ekipa wysłana z siedziby bez filii kończy robotę w tick_branches.
	var s := base_firm(0)
	ck(not s.branch and s.side_slots(s.staffed()) >= 1,"home has a second crew slot without a branch")
	s.market_time = S.WINDOW*3+1.0
	var id := side_offer(s)
	ck(id >= 0 and s.send_side_crew(id),"second crew leaves from home")
	var done := s.jobs_done
	s.market_time = float(s.side_crews[0].until)+1.0
	s.tick_branches()
	ck(s.side_crews.is_empty() and s.jobs_done == done+1,"second crew finishes without a branch")

	# 4) Ocena drugiej ekipy liczy jej własne narzędzia, nie bieżącej roboty.
	var q: Dictionary = s.details(side_offer(s)) if side_offer(s) >= 0 else {}
	if not q.is_empty():
		var own := 0
		var other := 0
		for k in range(60):
			s.jobs_done = 100+k
			own += s.rate_job(q,true,side_offer(s))
			other += s.rate_job(q,true)
		ck(own > other,"side crew rating uses its own tools (%d vs %d)" % [own,other])

	# 2) Tablica z więcej niż 3 ofertami przeżywa zapis i odczyt.
	var sz := base_firm(2)
	sz.market_time = S.WINDOW*2+1.0
	sz.market.clear()
	var lots: Array = []
	for k in range(sz.lot_count()):
		var lid: int = S.LOT_START+k
		if sz.valid_job(lid) and sz.zone_open(sz.district_for_job(lid)): lots.append(lid)
		if lots.size() == 5: break
	for lid in lots: sz.market[lid] = 40
	sz.market_wave = sz.market_cycle()
	var board := []
	for lid in sz.market: board.append([lid,int(sz.market[lid])])
	sz.restore_board(board,sz.market_cycle())
	ck(lots.size() == 5 and sz.market.size() == 5,"board of 5 offers is kept (%d)" % sz.market.size())

	# 3) Reklamacja bez gotówki idzie na debet, gotówka nie spada pod zero.
	var c := base_firm(0)
	c.cash = 100
	var loan := c.loan_left
	c.new_claim()
	c.resolve_alert(true)
	ck(c.cash >= 0 and c.loan_left > loan,"claim without cash goes to the overdraft (cash %d, loan %d)" % [c.cash,c.loan_left])

	# 5) Komunikat "rywal zabrał" zostaje, gdy w tle pracuje filia.
	var b := base_firm(0)
	ck(b.unlock_expansion(1) and b.expanded,"expansion")
	b.away_jobs = 3
	ck(b.buy_branch(),"branch")
	b.rival_taken.append({"id":12345,"by":0})
	var stored: Dictionary = b.city_records.get("1",{})
	var w: Dictionary = {"id":-1,"until":0.0}
	stored["work"] = w
	b.city_records["1"] = stored
	b.tick_branches()
	ck(b.city_id == 0 and b.rival_taken.size() == 1,"rival message survives the branch tick")

	print("REVIEW_FIXES " + ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)
