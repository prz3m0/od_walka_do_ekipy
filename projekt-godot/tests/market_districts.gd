extends SceneTree

const State = preload("res://state.gd")

class RivalMarket extends State:
	func max_rival_district_rep(z: int) -> int:
		return State.DOMINANCE if z == 1 else 0

var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func full_market(city: int, state: State) -> State:
	state.use_city(city)
	state.career_seed = 8711
	state.jobs_done = 8
	state.cash = 80000
	state.reputation = 80
	state.referral_count = 1
	state.rivals_grow = false
	for z in range(1,state.zone_count()): state.unlocked.append(z)
	return state

func sample(s: State,waves: int) -> Dictionary:
	var public := {}
	var referrals := {}
	var first_slot := {}
	var previous_referral := -1.0
	for wave in range(1,waves+1):
		s.market_time = wave*State.WINDOW+.02
		var board := s.offers()
		check(board.size() <= 3,"public and private combined offer count")
		check(board.any(func(id: int) -> bool: return s.can_begin(id)),"each tested wave has a feasible job")
		var used := {}
		for id in board:
			var z := s.district_for_job(id)
			var k := s.lot_for_job(id)
			check(not used.has(k),"one map pin per address")
			used[k] = true
			if s.is_referral(id):
				var key := s.referral_key(id)
				if previous_referral != key:
					referrals[z] = int(referrals.get(z,0))+1
					previous_referral = key
			else:
				public[z] = int(public.get(z,0))+1
		if not board.is_empty() and not s.is_referral(board[0]):
			var z := s.district_for_job(board[0])
			first_slot[z] = int(first_slot.get(z,0))+1
	return {"public":public,"referrals":referrals,"first":first_slot}

func verify_rotation() -> void:
	for city in range(2):
		var s := full_market(city,State.new())
		var base := sample(s,120)
		var count: Dictionary = base.first
		check(count.size() == s.zone_count(),"rotates first public address across every open district")
		for value in count.values():
			check(absi(value*count.size()-120) <= count.size(),"first public slot balanced exactly over 120 waves")
		check(base.referrals.is_empty(),"no ambient referrals at zero local reputation")
		var lead := full_market(city,State.new())
		lead.district_points["1"] = 40
		var local := sample(lead,120)
		check(int(local.referrals.get(1,0)) >= 8,"local score increasingly converts open offers to referrals")
		check(int(local.public.get(1,0)) < int(base.public.get(1,0)),"fewer public offers in same district")
		check(local.referrals.size() == 1,"reputation benefit stays local")
		var stronghold := full_market(city,State.new())
		stronghold.district_points["1"] = State.DOMINANCE
		var dominant := sample(stronghold,120)
		check(int(dominant.referrals.get(1,0)) > int(dominant.public.get(1,0)),"from DOMINANCE: player recommendations dominate local public offers")
		check(int(dominant.public.get(1,0))*3 < int(base.public.get(1,0)),"from DOMINANCE: public work scarce in that district")
		var rival := full_market(city,RivalMarket.new())
		var rival_board := sample(rival,120)
		check(int(rival_board.public.get(1,0))*3 < int(base.public.get(1,0)),"same public scarcity under rival dominance")
		check(rival_board.referrals.is_empty(),"rival reputation cannot create player invitations")

func verify_guarantees() -> void:
	var model := full_market(0,State.new())
	model.unlocked = [0]
	model.district_points["0"] = State.DOMINANCE
	model.cash = 0
	model.market_time = 3.0
	var board := model.offers()
	check(not board.is_empty() and model.referral_id() >= 0,"player stronghold still has a lead with a zero wallet")
	var sent := model.referral_id()
	var quote := model.details(sent).duplicate(true)
	var deadline := model.referral_key(sent)
	model.market_time += State.WINDOW
	check(sent in model.offers() and model.details(sent) == quote and deadline == model.referral_key(sent),"private job and price protected across public regeneration")
	check(model.can_begin(sent),"the zero-wallet painting safety net also supports private work")
	var other := full_market(0,RivalMarket.new())
	other.unlocked = [1]
	other.cash = 0
	other.market_time = 3.0
	check(other.offers().any(func(id: int) -> bool: return other.can_begin(id)),"still an affordable job when the only market is dominated by a rival")

func run() -> void:
	verify_rotation()
	verify_guarantees()
	print("v0.18 district market: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(int(failures > 0))
