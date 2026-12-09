extends SceneTree
const Game = preload("res://game.tscn")
var failed := false

func _initialize() -> void: call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error(what)

func touch(g: Node2D, xy: Vector2, finger: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = down
	e.index = finger
	e.position = g.get_global_transform_with_canvas() * xy
	g._input(e)

func drag(g: Node2D, xy: Vector2, finger: int) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = g.get_global_transform_with_canvas() * xy
	g._input(e)

func wait_ui() -> void:
	for i in range(8): await process_frame

func tap(g: Node2D, xy: Vector2) -> void:
	touch(g,xy,0,true)
	touch(g,xy,0,false)
	await wait_ui()

func hit_for(g: Node2D, action: String, id := -1) -> Vector2:
	for hit in g.hits:
		if hit[1] == action and (id == -1 or hit[2] == id):
			var r: Rect2 = hit[0]
			return r.get_center()
	return Vector2(-200,-200)

func tap_action(g: Node2D, action: String,id := -1) -> void:
	var p := hit_for(g,action,id)
	check(p.x >= 0,"visible touch target: "+action+" "+str(id))
	if p.x >= 0: await tap(g,p)

func run() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	await wait_ui()
	check(g.map_view.position == Vector2.ZERO and g.map_view.size.y >= 840 and g.sheet_mode == "","full viewport without a permanent panel")
	await tap_action(g,"focus",0)
	check(g.focus == 0 and g.sheet_mode == "detail" and g.sheet_area.has_area(),"map pin opens the bottom sheet")
	await tap_action(g,"close_sheet")
	var before: float = g.zoom
	await tap_action(g,"zoom",1)
	check(g.zoom > before and g.sheet_mode == "","zoom button does not trigger a job")
	before = g.zoom
	var first := Vector2(158,403)
	var second := Vector2(302,403)
	touch(g,first,0,true)
	touch(g,second,1,true)
	drag(g,second+Vector2(58,0),1)
	touch(g,second+Vector2(58,0),1,false)
	touch(g,first,0,false)
	check(g.zoom > before and g.touches.is_empty(),"pinch with release")
	var start: Vector2 = g.cam
	touch(g,Vector2(250,401),0,true)
	drag(g,Vector2(181,407),0)
	touch(g,Vector2(181,407),0,false)
	check(g.cam.x > start.x+20 and g.sheet_mode == "","map drag doesn't take a job")
	await tap_action(g,"overview")
	check(is_equal_approx(g.zoom,g.full_map_zoom()) and g.cam.distance_to(g.WORLD/2) < 1,"whole city overview")
	await tap_action(g,"overview")
	check(g.zoom > g.full_map_zoom(),"back to neighborhood")
	await tap_action(g,"board")
	await tap_action(g,"locate_offer",0)
	await tap_action(g,"start",0)
	check(g.screen == "play" and g.state.job == 0,"accept job via bottom-sheet button")
	await tap_action(g,"city")
	await tap_action(g,"tools")
	check(g.screen == "tools","shop navigation")
	await tap_action(g,"shop_tab",1)
	check(g.shop_tab == 1,"building-shop tab")
	g.state.cash = 5000
	await wait_ui()
	await tap_action(g,"gear",5)
	check(5 in g.state.gear,"mixer bought through equipment UI")
	# Use a fresh state and find a naturally advertised locked specialist quote.
	g.dispatch("reset_game")
	g.company_edit.text = "Testowa"
	g.dispatch("save_company")
	var locked := -1
	for n in range(80):
		g.state.market_time = n*64.0+0.5
		for id in g.state.offers():
			if g.state.trade_id(id) > 0 and not g.state.missing_requirements(id).is_empty():
				locked = id
				break
		if locked >= 0: break
	check(locked >= 0,"locked specialist found without owning equipment")
	if locked >= 0:
		await wait_ui()
		await tap_action(g,"board")
		await tap_action(g,"locate_offer",locked)
		check(g.focus == locked and hit_for(g,"start",locked).x < 0 and hit_for(g,"tools").x >= 0,"locked detail has requirements and no accept")
		g.dispatch("start",locked)
		check(not g.state.active,"cannot bypass requirements")
	print("v0.7 full-screen map touch path: ", "PASS" if not failed else "FAIL")
	quit(int(failed))
