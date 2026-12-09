extends SceneTree
const S = preload("res://state.gd")
const G = preload("res://game.tscn")
var failed := 0

func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func tap(g: Node2D, action: String, id: int) -> void:
	for i in range(10): await process_frame
	for hit in g.hits:
		if hit[1] == action and hit[2] == id:
			var r: Rect2 = hit[0]
			for down in [true,false]:
				var e := InputEventScreenTouch.new()
				e.position = g.get_global_transform_with_canvas()*r.get_center()
				e.pressed = down
				g._input(e)
			for i in range(10): await process_frame
			return
	ck(false,"visible touch button "+action)

func run() -> void:
	for trade in [2,3,4]:
		var s := S.new()
		s.cash = 30000
		s.reputation = 28
		ck(s.hire(),"hire")
		for tool in [1,2,4,5,6]: ck(s.buy_gear(tool),"buy specialist tool")
		s.open_job(S.LOT_START+trade*s.lot_count())
		ck(s.can_team_up(0) and not s.crew_can_do(0),"specialist support is allowed with shared tools, solo is not")
		s.step(.5,0,-1)
		var solo := s.progress[0]
		s.progress[0] = 0.0
		s.step(.5,0,0)
		ck(s.progress[0] > solo,"helper actually speeds up specialist work")
	var g := G.instantiate()
	root.add_child(g)
	var s = g.state
	s.cash = 30000
	s.reputation = 28
	s.jobs_done = 10
	s.hire()
	s.equip_crew()
	var offer: int = -1
	for id in s.offers():
		if s.can_begin(id) and s.dispatch_requirements(id).is_empty():
			offer = id
			break
	ck(offer >= 0,"suitable paint job")
	g.dispatch("locate_offer",offer)
	g.sheet_progress = 1.0
	await tap(g,"crew_offer",offer)
	ck(g.screen == "city" and s.active and s.crew_until > s.market_time,"offer sends crew without opening site")
	s.market_time = s.crew_until
	ck(s.tick_branches(false) and not s.active,"dispatch works before opening the second branch")
	s.van = true
	s.expanded = true
	s.away_jobs = S.BRANCH_JOBS
	s.buy_branch()
	g.dispatch("base")
	await tap(g,"base_visit",1)
	ck(g.screen == "base" and s.city_id == 1 and not s.helper,"switch locations inside Base")
	await tap(g,"base_visit",0)
	ck(g.screen == "base" and s.city_id == 0 and s.helper,"switch back restores original equipment")
	var model := S.new()
	model.jobs_done = 4
	model.cash = 30000
	model.market_time = S.WINDOW + 20
	var locked: int = S.LOT_START+2*model.lot_count()
	model.market_wave = model.market_cycle()
	model.market = {0:64,locked:64}
	var visible := model.offers()
	ck(0 in visible,"rivals always leave the last doable offer")
	var latest := model.rival_wins.duplicate()
	model.offers()
	ck(model.rival_wins==latest and model.rival_wave==model.market_cycle(),"at most one rival attempt per wave")
	print("v0.12 specialist support, offer dispatch, Base switch and rivals: ","PASS" if failed == 0 else "FAIL")
	quit(int(failed > 0))
