extends SceneTree
const S = preload("res://state.gd")
var fails := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool,name: String) -> void:
	if not ok:
		fails += 1
		push_error(name)
func next(s: RefCounted) -> void:
	s.market_time = (s.market_cycle()+1)*S.WINDOW
func finish(s: RefCounted) -> int:
	for i in range(s.progress.size()): s.step(1000.0,i,-1)
	return s.invoice()
func offer_for(s: RefCounted,t: int) -> int:
	for candidate in s.offers():
		if s.trade_id(candidate) == t and s.can_begin(candidate): return candidate
	return -1
func any_actionable(s: RefCounted) -> bool:
	for id in s.offers():
		if s.left(id) > 0 and s.can_begin(id): return true
	return false
func discounted_offer(s: RefCounted,t: int) -> int:
	for i in range(35):
		var id := offer_for(s,t)
		if id >= 0: return id
		next(s)
	return -1

func verify_live_board() -> void:
	var numbers := {}
	var formats := {}
	var rates := {}
	var previews := {}
	var provider := false
	for city in [0,1]:
		for seeds in range(1,23):
			var s := S.new()
			check(s.use_city(city),"both cities")
			s.career_seed = seeds
			var starters: Array[int] = s.offers()
			numbers[starters.size()] = true
			check(starters.size() in [2,3] and 0 in starters,"two or three initial jobs including tutorial")
			for counter in range(18):
				for time_in_wave in [0.0,45.1,60.0,63.99]:
					s.cash = [0,128,180,185,260][(seeds+counter)%5]
					s.market_time = counter*S.WINDOW + time_in_wave
					check(any_actionable(s),"staff and cash matched continuously in both cities")
					var addresses := {}
					for id in s.offers():
						var addr := s.lot_for_job(id)
						check(not addresses.has(addr),"no pin shares an address")
						addresses[addr] = true
						var j := s.details(id)
						check(not j.rooms.is_empty() and j.rooms.size() <= 2,"meal/work area count")
						if s.trade_id(id) == 0 and id != 0:
							formats[j.name] = true
							rates[j.pay] = true
							if s.cash == 0 and s.materials(id) == 0: provider = true
						elif s.trade_id(id) > 0:
							previews[s.trade_id(id)] = true
							check(not s.can_begin(id) and not s.missing_requirements(id).is_empty(),"locked preview cannot be accepted")
			check(s.zone_open(0) and not s.zone_open(1),"market preview doesn't unlock districts")
	check(numbers.has(2) and numbers.has(3),"starter displayed both offer counts")
	check(formats.size() >= 6 and rates.size() >= 19,"one/two rooms, kitchen, bathroom and varied prices")
	check(previews.has(1) and previews.has(2) and previews.has(3) and provider,"teaser variety and supplies-provided fallback")

func verify_frozen() -> void:
	var s := S.new()
	s.career_seed = 13
	s.use_city(1)
	var board := s.offers()
	var before := s.details(board[1]).duplicate(true)
	s.cash = 3000
	check(s.buy_gear(3) and s.offers() == board and s.details(board[1]) == before,"equipment purchase doesn't fish for quotes or change prices")
	var copy := S.new()
	copy.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	check(copy.career_seed == 13 and copy.city_id == 1 and copy.offers() == board,"market seed and exact quote board persist")
	check(copy.details(board[1]) == before,"unaccepted quotes stable within wave")
	var fresh := S.new()
	fresh.career_seed = 13
	fresh.use_city(1)
	fresh.offers()
	check(fresh.offers() == board and fresh.details(board[1]) == before,"deterministic same seed and city")
	check(s.begin(board[1]),"accept a dynamic quote")
	var paid: int = s.material_paid
	var wallet: int = s.cash
	s.step(1.0,0,-1)
	next(s)
	next(s)
	check(s.details(s.job) == before and s.material_paid == paid,"accepted quote/tasks do not change after multiple waves")
	copy.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	check(copy.details(copy.job) == before and copy.cash == wallet and copy.progress[0] > 0,"accepted quote, deduped materials and progress persist")
	s = copy
	check(finish(s) == int(before.pay) and s.cash == wallet+int(before.pay),"old accepted payout survives wave and reboot")
	check(s.invoice() == 0 and any_actionable(s),"no double payout; next offer ready")

func verify_progression() -> void:
	var s := S.new()
	s.career_seed = 69
	check(s.cash == 260 and s.materials(0) == 145 and s.begin(0) and s.cash == 115,"tutorial remains available")
	s.market_time = 63.95
	check(s.active and s.job == 0 and not s.can_begin(0),"active job remains after normal quote deadline")
	var restored := S.new()
	restored.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	check(restored.material_paid == 145 and restored.cash == 115,"materials not billed again on reopening")
	s = restored
	check(finish(s) == 380 and s.cash == 495 and s.jobs_done == 1 and s.last_material == 145,"invoice separates revenue from margin")
	check(any_actionable(s),"completion near wave boundary has immediate backup")
	for n in range(35):
		var starter := offer_for(s,0)
		check(starter >= 0 and s.begin(starter),"proceed immediately from one job to another")
		check(finish(s) > 0 and s.left(starter) == 0,"no direct second settlement for the same quote")
	check(any_actionable(s),"guarantee even after every lot in the wave gets used in automated stress")
	check(not s.zone_eligible(1) and s.buy_gear(3) and s.zone_eligible(1),"gear remains explicit requirement")
	var previous: int = s.cash
	check(s.unlock_zone(1) and s.cash == previous-1000 and not s.unlock_zone(1),"one-time zone fee")
	s.cash = 40000
	s.reputation = 30
	s.jobs_done = 12
	check(s.can_trade(1) and not s.can_trade(2) and not s.can_trade(3) and not s.can_trade(4),"distinct requirements")
	var floor_job: int = S.LOT_START+s.lot_count()+2
	var tile_job: int = S.LOT_START+s.lot_count()*2+2
	var roof_job: int = S.LOT_START+s.lot_count()*3+2
	check(s.missing_requirements(floor_job).is_empty(),"fitted flooring equipment")
	check(s.missing_requirements(tile_job) == ["Przecinarka do płytek"],"exact missing tile gear")
	check(s.missing_requirements(roof_job) == ["Drabina i podest","Zestaw dekarski"],"exact missing roof gear")
	check(s.buy_gear(2) and s.can_trade(2),"płytki require cutter")
	check(s.buy_gear(4) and not s.can_trade(3) and s.missing_requirements(roof_job) == ["Drabina i podest"] and s.buy_gear(1) and s.can_trade(3),"dach requires both tools")
	check(not s.zone_eligible(2) and s.hire() and s.equip_crew(),"new region needs equipped worker")
	check(s.zone_eligible(2) and s.unlock_zone(2),"second region manually purchased")
	check(s.buy_gear(5) and not s.can_trade(4) and s.buy_gear(6) and s.can_trade(4),"new houses need mixer + laser")
	for trade in range(1,5):
		var id := discounted_offer(s,trade)
		check(id >= 0,"offer surfaced for trade "+str(trade))
		if id < 0: continue
		var quoted: Dictionary = s.details(id).duplicate(true)
		var money: int = s.cash
		check(s.begin(id) and s.cash == money-int(quoted.cost),"specialist supplies paid")
		if trade == 1:
			check(s.crew_can_work(),"helper can use the company saw")
			check(s.buy_gear(7) and s.crew_can_work(),"second tool set enables more specialty tasks")
			money -= 1750
		if trade == 4: check(not s.available(1) and not s.available(2),"foundation must precede house")
		check(finish(s) == int(quoted.pay) and s.cash == money+int(quoted.pay)-int(quoted.cost),"correct net calculation")
		check(not s.can_begin(id),"same quote cannot be taken twice")
		next(s)
	var d := s.snapshot()
	d.saved_at -= 150
	var resumed := S.new()
	resumed.restore(d)
	check(resumed.market_time >= s.market_time+149 and resumed.zone_open(2) and resumed.can_trade(4) and any_actionable(resumed),"offline market clock and durable unlocks")

func verify_migration() -> void:
	var migrated := S.new()
	migrated.restore({"version":3,"cash":110,"reputation":9,"ladder":true,"renovation":true,"active":true,"job":4,"progress":[.2,.3],"jobs_done":7})
	check(migrated.active and migrated.zone_open(2) and migrated.material_paid == 0 and migrated.legacy_active,"v0.4 save preserved")
	migrated.restore({"version":3,"cash":300,"reputation":3,"active":true,"job":8,"progress":[.4,.7,0,0]})
	check(migrated.active and migrated.progress == [.4,.7,0.0,0.0],"v0.4 property type persists through real map reskin")
	var legacy_copy := S.new()
	legacy_copy.restore(migrated.snapshot())
	check(legacy_copy.active and legacy_copy.legacy_active and legacy_copy.progress == migrated.progress,"ongoing old job survives resave")
	# Save v5 was the career-enabled v0.6 release. The old mathematical title/pay
	# for a specialist job must not turn into a v0.7 randomized offer halfway through.
	migrated.restore({"version":5,"city_id":1,"company_name":"Warsztat","cash":1000,"reputation":8,"gear":[2],"unlocked":[0],"active":true,"job":84,"progress":[.3,0,0],"material_paid":1100})
	check(migrated.active and migrated.city_id == 1 and migrated.details(84).pay == 2380 and migrated.details(84).name == "Układanie płytek","v0.6 exact specialist quote")
	legacy_copy.restore(JSON.parse_string(JSON.stringify(migrated.snapshot())))
	check(legacy_copy.progress == [.3,0.0,0.0] and finish(legacy_copy) == 2380 and legacy_copy.cash == 3380,"v0.6 payout and previously paid supplies properly preserved")

func run() -> void:
	verify_live_board()
	verify_frozen()
	verify_progression()
	verify_migration()
	print("v0.7 randomized market and economy: ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	quit(int(fails > 0))
