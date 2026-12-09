extends SceneTree

const Game = preload("res://game.tscn")
var failed := false

func _initialize() -> void: call_deferred("run")

func check(ok: bool, why: String) -> void:
	if ok: return
	failed = true
	push_error(why)

func wait_ui() -> void:
	for frame in range(14): await process_frame

func drawer_hit(g: Node2D, action: String, id := -1) -> Vector2:
	for hit in g.hits:
		if hit[1] == action and (id < 0 or int(hit[2]) == id):
			var box: Rect2 = hit[0]
			if g.sheet_area.encloses(box): return box.get_center()
	return Vector2.INF

func tap(g: Node2D, xy: Vector2) -> void:
	if xy == Vector2.INF: return
	var e := InputEventScreenTouch.new()
	e.position = g.get_global_transform_with_canvas()*xy
	e.pressed = true
	g._input(e)
	e = e.duplicate()
	e.pressed = false
	g._input(e)
	await wait_ui()

func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	await wait_ui()
	# Seed an away-office state with no branch yet so every specialist quote
	# has a real, independent commute subtotal (no Android save is used).
	g.state.home_city = 1
	g.state.expanded = true
	g.state.van = true
	g.state.cash = 260
	g.state.jobs_done = 6
	g.state.career_seed = 72
	g.state.gear.assign([3])
	var quote_id := -1
	for wave in range(1,8):
		g.state.market_time = wave*64.0+1.0
		for offer in g.state.offers():
			if g.state.trade_id(offer) == 1 and g.state.materials(offer) > g.state.cash:
				quote_id = offer
				break
		if quote_id >= 0: break
	check(quote_id >= 0,"found a too-expensive published quote even with the right saw")
	if quote_id < 0:
		quit(1)
		return
	var before_fee: int = g.state.travel_fee(quote_id)
	var before_cost: int = g.state.material_quote(quote_id)
	check(before_fee > 0 and before_cost > 0 and g.state.materials(quote_id) == before_cost+before_fee,
		"away card has materials, travel and total due")
	check(g.state.non_cash_requirements(quote_id).is_empty(),"cash is the only blocker")
	g.dispatch("board")
	await wait_ui()
	var selected := drawer_hit(g,"locate_offer",quote_id)
	check(selected != Vector2.INF,"offer is visible in the list")
	await tap(g,selected)
	check(g.focus == quote_id and g.sheet_mode == "detail","open cash-shortage detail by touch")
	check(drawer_hit(g,"tools") == Vector2.INF and drawer_hit(g,"start",quote_id) == Vector2.INF and drawer_hit(g,"board") != Vector2.INF,
		"cash-only drawer offers no equipment stop or disabled acceptance")
	await tap(g,drawer_hit(g,"board"))
	check(g.sheet_mode == "board" and g.screen == "city","cash-only CTA returns to current offers")
	await tap(g,drawer_hit(g,"locate_offer",quote_id))
	g.state.gear.clear()
	await wait_ui()
	check(not g.state.non_cash_requirements(quote_id).is_empty() and drawer_hit(g,"tools") != Vector2.INF and drawer_hit(g,"board") != Vector2.INF,
		"mixed money/gear card keeps distinct return and gear routes")
	check(drawer_hit(g,"start",quote_id) == Vector2.INF,"mixed constraints block acceptance")
	g.state.cash = 9000
	await wait_ui()
	check(drawer_hit(g,"tools") != Vector2.INF and drawer_hit(g,"board") == Vector2.INF,"gear-only card directs to shop")
	g.state.gear.assign([3])
	await wait_ui()
	var acceptance := drawer_hit(g,"start",quote_id)
	check(acceptance != Vector2.INF and drawer_hit(g,"tools") == Vector2.INF,"proper gear and wallet reveal acceptance")
	var old_cash: int = g.state.cash
	await tap(g,acceptance)
	check(g.screen == "play" and g.state.job == quote_id,"acceptance opens work directly")
	check(g.state.cash == old_cash-before_cost-before_fee and g.state.material_paid == before_cost+before_fee and g.state.travel_paid == before_fee,
		"acceptance deducts the one shown total automatically")
	print("v0.9 offer cost card and acceptance: ", "PASS" if not failed else "FAIL")
	quit(int(failed))
