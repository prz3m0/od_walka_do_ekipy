extends SceneTree
const S = preload("res://state.gd")
var failed := 0
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)
func run() -> void:
	var s := S.new()
	s.use_city(0)
	s.cash = 5000
	s.reputation = 20
	ck(not s.process_weeks() and s.week_done == 0,"first tick only opens the ledger")
	ck(s.hire() and s.workers.size() == 1 and int(s.workers[0].level) == 1,"hired worker has a profile")
	var costs: Dictionary = s.weekly_costs()
	ck(int(costs.wages) == S.WAGE and int(costs.rent) == S.RENT_HOME and int(costs.total) == S.WAGE+S.RENT_HOME,"weekly fixed costs")
	var before := s.cash
	s.market_time = S.WEEK + 1.0
	ck(s.process_weeks() and s.week_history.size() == 1,"week closes")
	var e: Dictionary = s.event()
	ck(s.cash == before - int(costs.total) + int(e.get("cash",0)),"costs (and event cash) booked")
	var train: int = s.train_cost(0)
	var speed: float = s.crew_speed()
	ck(s.train_worker(0) and int(s.workers[0].level) == 2 and s.crew_speed() > speed and s.cash == before - int(costs.total) + int(e.get("cash",0)) - train,"training raises level and speed")
	ck(s.weekly_costs().wages == S.WAGE + S.WAGE_PER_LEVEL,"trained worker earns more")
	ck(s.take_loan(0) and s.loan_left == roundi(3000*1.18) and not s.take_loan(1),"one loan at a time")
	var left: int = s.loan_left
	s.market_time = 2*S.WEEK + 1.0
	s.process_weeks()
	ck(s.loan_left == left - s.loan_rate,"installment paid weekly")
	ck(s.repay_loan() and s.loan_left == 0,"early repayment")
	s.cash = 10
	s.market_time = 3*S.WEEK + 1.0
	s.process_weeks()
	ck(s.cash >= 0 and s.loan_left > 0,"overdraft keeps the company alive")
	for i in 6: s.record_rating(5)
	ck(s.average_rating() > 4.5 and s.rating_pay() > 1.0,"good opinions raise rates")
	s.market_time = 30*S.WEEK
	s.process_weeks()
	ck(s.week_history.size() <= S.HISTORY_WEEKS,"history is capped")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var r := S.new()
	r.restore(snap)
	ck(r.loan_left == s.loan_left and r.week_history.size() == s.week_history.size() and r.workers.size() == 1 and int(r.workers[0].level) == 2 and is_equal_approx(r.average_rating(),s.average_rating()),"economy survives save")
	for id in range(S.EVENTS.size()):
		s.event_id = S.EVENTS[id].id
		ck(s.event_pay() > 0 and s.event_materials() > 0 and s.event_slow(3) >= 1.0,"event %s sane" % s.event_id)
	print("ECONOMY ", "PASS" if failed == 0 else "FAIL")
	quit(1 if failed else 0)
