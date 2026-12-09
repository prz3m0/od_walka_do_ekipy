extends SceneTree
const State = preload("res://state.gd")
const Game = preload("res://game.tscn")
const Shop = preload("res://monetization.gd")
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func _initialize() -> void: call_deferred("run")
func tick(g: Node2D, seconds: float) -> void:
	for frame in range(ceili(seconds*60)): g._process(1.0/60)

func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.dispatch("start",0)
	check(g.screen == "play" and g.state.active and g.state.cash == 115,"actual game begins and buys supplies")
	check(not g.state.available(1),"prep gates paint")
	g.dispatch("task",0)
	tick(g,6*State.WORK_TIME_SCALE)
	check(g.state.progress[0] == 1.0,"character enters room and prepares")
	g.dispatch("task",1)
	tick(g,8*State.WORK_TIME_SCALE)
	g.dispatch("invoice")
	check(g.screen == "receipt" and g.state.cash == 495,"hand over work and receive gross amount")
	g.dispatch("invoice")
	check(g.state.cash == 495,"no double payout")
	g.state.restore({"version":2,"job":2,"cash":940,"reputation":6,"helper":true,"crew_kit":1,"active":true,"progress":[0.0,0.0,0.0]})
	g.dispatch("resume")
	g.dispatch("assign",0)
	g.dispatch("task",1)
	tick(g,8*State.WORK_TIME_SCALE)
	check(g.state.parallel_time > 0 and g.state.progress[0] > 0 and g.state.progress[1] == 1.0,"legacy two-room job with simultaneous helper")
	var legacy := State.new()
	legacy.restore({"version":1,"job":2,"cash":260,"reputation":3,"helper":true,"upgraded":true,"active":true,"progress":[0.42,1,0]})
	check(legacy.active and legacy.job == 2 and legacy.completed == [0,1] and legacy.crew_ready() and is_equal_approx(legacy.progress[0],0.42),"migrate active v1 with tools")
	g.dispatch("reset_game")
	g.company_edit.text = "Testowa ekipa"
	g.dispatch("save_company")
	check(g.state.cash == 260 and g.state.completed.is_empty() and not g.state.helper,"clean restart")
	DirAccess.remove_absolute(Shop.DEMO_PATH)
	var demo := Shop.new()
	check(not demo.restore_debug() and not demo.between_jobs_slot(),"no live ad slot")
	check(demo.purchase_debug() == OK and demo.no_ads,"mock purchase works")
	var restored := Shop.new()
	check(restored.restore_debug(),"local mock purchase restored")
	DirAccess.remove_absolute(Shop.DEMO_PATH)
	print("v0.6 game smoke: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
