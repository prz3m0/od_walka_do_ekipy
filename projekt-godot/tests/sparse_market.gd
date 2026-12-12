extends SceneTree
# v0.32: mniej ofert przy jednej dzielnicy, więcej z każdą wykupioną;
# rywale zabierają oferty i widać, kto.
const State = preload("res://state.gd")
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func market(districts: int) -> State:
	var s := State.new()
	s.sparse_market = true
	s.use_city(0)
	s.career_seed = 4242
	s.jobs_done = 15
	s.cash = 80000
	s.reputation = 40
	s.rivals_grow = false
	for z in range(1,mini(districts,s.zone_count())): s.unlocked.append(z)
	return s

func sample(s: State, waves: int) -> Dictionary:
	var empty := 0
	var total := 0
	var taken := 0
	for wave in range(1,waves+1):
		s.market_time = wave*State.WINDOW+.5
		var n := s.offers().size()
		total += n
		if n == 0: empty += 1
		s.market_time = wave*State.WINDOW+40.0
		s.offers()
		taken += s.rival_taken.size()
	return {"empty":empty,"avg":float(total)/waves,"taken":taken}

func run() -> void:
	var one := sample(market(1),200)
	var many := sample(market(5),200)
	print("1 dzielnica: ",one,"  5 dzielnic: ",many)
	check(int(one.empty) >= 30,"one district often has an empty wave")
	check(float(many.avg) > float(one.avg)+1.0,"more districts give more offers")
	check(int(many.empty) < int(one.empty),"more districts = fewer empty waves")
	check(int(one.taken) > 30 and int(many.taken) > 60,"rivals take offers")
	var early := market(1)
	early.jobs_done = 3
	var ea := sample(early,200)
	print("start (3 zlecenia): ",ea)
	check(int(ea.taken) > 0 and int(ea.taken)*3 < int(one.taken),"rivals are gentle early but still present")
	var s := market(3)
	var seen := false
	for wave in range(1,60):
		s.market_time = wave*State.WINDOW+40.0
		var before := s.offers()
		for t in s.rival_taken:
			seen = true
			check(int(t.id) not in before,"taken offer leaves the board")
	check(seen,"taken offers are listed for the map")
	var told := false
	for e in s.branch_events:
		if "zabrał zlecenie" in str(e): told = true
	check(told,"player is told which firm took the job")
	var fresh := market(1)
	fresh.jobs_done = 0
	fresh.market_time = State.WINDOW+.5
	check(fresh.offers().size() >= 2,"new player always has work")
	print("FAILED %d" % failures if failures else "OK")
	quit(1 if failures else 0)
