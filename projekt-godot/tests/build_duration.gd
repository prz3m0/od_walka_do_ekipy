extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := false

func _initialize() -> void: call_deferred("run")

func ck(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func total(quote: Dictionary) -> float:
	var seconds := 0.0
	for task in quote.tasks: seconds += float(task[2])
	return seconds

func run() -> void:
	var s := S.new()
	s.cash = 30000
	s.reputation = 28
	ck(s.hire() and s.equip_crew(),"prepare crew")
	for tool in [5,6,7]: ck(s.buy_gear(tool),"equip specialist tools")
	var id: int = S.LOT_START+4*s.lot_count()+int(s.layout.BUILD_PLOTS[0])
	var quote := s.details(id).duplicate(true)
	var old_quote := s.previous_details(id).duplicate(true)
	ck(is_equal_approx(total(quote),310.0) and is_equal_approx(total(old_quote),62.0),"5× duration only on new construction")
	ck(is_equal_approx(total(s.details(0)),total(s.previous_details(0))),"starter painting time unchanged")
	s.open_job(id,quote)
	s.step(float(old_quote.tasks[0][2]),0,-1)
	ck(is_equal_approx(s.progress[0],.2/S.WORK_TIME_SCALE),"old build time makes only one fifth manual progress")
	ck(s.send_crew() and s.crew_until-s.market_time>total(old_quote)*4.0,"crew also faces the longer time")
	var original_pay := int(quote.pay)
	ck(original_pay==int(s.original_details.pay),"dispatch preserves the quoted payout")
	var legacy := S.new()
	legacy.open_job(id,old_quote)
	legacy.step(7.0*S.WORK_TIME_SCALE,0,-1)
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(legacy.snapshot()))
	var restored := S.new()
	restored.restore(snapshot)
	ck(restored.active and is_equal_approx(total(restored.details(id)),62.0) and is_equal_approx(restored.progress[0],.5),"compatible accepted build and progress")
	var game := G.instantiate()
	root.add_child(game)
	game.dispatch("shop")
	for i in range(5): await process_frame
	var enabled: Array = []
	for row in game.hits: enabled.append(row[1])
	ck("cancel" in enabled and "rename" in enabled and "profile" in enabled and "reset_prompt" in enabled,"Options controls remain")
	ck("purchase" not in enabled,"no no-ads purchase action in Options")
	print("BUILD_DURATION ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
