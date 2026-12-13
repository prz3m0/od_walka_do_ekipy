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
	ck(s.firm_level == 6 and s.loan_amount(0) == 14000 and s.loan_amount(2) == 70000,"loan sizes grow with firm level")
	ck(s.take_loan(0) and s.loan_left == roundi(14000*1.18) and s.take_loan(1),"second loan on top of the first")
	ck(not s.take_loan(2) and not s.loan_block(2).is_empty(),"debt cap blocks a too big loan")
	s.cash = 99999
	ck(s.repay_loan(),"repay both")
	s.cash = 5000
	ck(s.take_loan(0),"take loan again")
	var left: int = s.loan_left
	s.market_time = 2*S.WEEK + 1.0
	s.process_weeks()
	ck(s.loan_left == left - s.loan_rate,"installment paid weekly")
	ck(s.repay_loan() and s.loan_left == 0,"early repayment")
	s.alerts.clear()
	s.cash = 10
	s.market_time = 3*S.WEEK + 1.0
	s.process_weeks()
	ck(s.cash >= 0 and s.loan_left > 0,"overdraft keeps the company alive")
	ck(s.alerts.size() >= 1 and str(s.alerts[0].id) == "bank","overdraft shows a bank alert")
	s.resolve_alert(true)
	s.alerts.clear()
	# Brak gotówki na ratę: rata przesunięta, bez nowego debetu (koniec spirali długu).
	var debt: int = s.loan_left
	s.cash = s.weekly_costs().wages + s.weekly_costs().rent + s.weekly_costs().lease + S.RESERVE + 10
	s.week_done = 3
	s.close_week()
	ck(s.loan_left == debt - 10 and s.cash == S.RESERVE and s.alerts.is_empty(),"installment comes only from free cash, no overdraft for it")
	# Nadpłata
	s.cash = 3000
	s.loan_left = 10000
	s.loan_rate = 1000
	var before_part: int = s.loan_left
	var part: int = s.part_repay_amount()
	ck(part == 2500 and s.repay_part() and s.loan_left == before_part - 2500 and s.cash == 500,"partial repayment keeps reserve")
	# Reklamacja: decyzja gracza
	s.cash = 5000
	s.reputation = 100
	s.new_claim()
	ck(s.alerts.size() == 1 and s.alerts[0].has("alt") and s.cash == 5000,"claim waits for a decision")
	var cost: int = s.claim_cost()
	s.resolve_alert(true)
	ck(s.cash == 5000 - cost,"fixing a claim costs cash")
	s.new_claim()
	s.resolve_alert(false)
	ck(s.reputation == 100 - s.claim_rep() and s.last_rating == 1,"refusing costs REP and a bad rating")
	s.new_claim()
	for i in 20: s.record_rating(5)
	ck(s.average_rating() > 4.5 and s.rating_pay() > 1.0,"good opinions raise rates")
	s.market_time = 30*S.WEEK
	s.process_weeks()
	ck(s.week_history.size() <= S.HISTORY_WEEKS,"history is capped")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.snapshot()))
	var r := S.new()
	r.restore(snap)
	ck(r.loan_left == s.loan_left and r.week_history.size() == s.week_history.size() and r.workers.size() == 1 and int(r.workers[0].level) == 2 and is_equal_approx(r.average_rating(),s.average_rating()) and r.alerts.size() == s.alerts.size(),"economy survives save")
	for id in range(S.EVENTS.size()):
		s.event_id = S.EVENTS[id].id
		ck(s.event_pay() > 0 and s.event_materials() > 0 and s.event_slow(3) >= 1.0,"event %s sane" % s.event_id)
	print("ECONOMY ", "PASS" if failed == 0 else "FAIL")
	quit(1 if failed else 0)
