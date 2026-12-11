extends SceneTree
const Game = preload("res://game.tscn")
const State = preload("res://state.gd")
const Cities = preload("res://city_catalog.gd")
var failed := false

func _initialize() -> void: call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		push_error(why)

func click(g: Node2D,xy: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = g.get_global_transform_with_canvas() * xy
	g._input(e)
	e = e.duplicate()
	e.pressed = false
	g._input(e)
	await process_frame
	await process_frame

func run() -> void:
	# Run with a fresh XDG_DATA_HOME, never over a real player save.
	var g := Game.instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	check(g.screen == "profile" and not g.has_career,"first launch has no implicit career")
	check(Cities.HISTORICAL.size() == 49 and Cities.PLAYABLE.size() == 20,"49 capitals plus 20 playable cities")
	await click(g,Vector2(385,337))
	check(g.screen == "company_input" and g.selected_city == 1,"touch chooses Koszalin")
	await click(g,Vector2(125,277))
	check(g.company_edit.has_focus(),"name edit receives touch focus")
	g.company_edit.text = "   Żółta   Ekipa  "
	await process_frame
	await click(g,Vector2(220,355))
	check(g.screen == "city" and g.state.city_id == 1 and g.state.company_name == "Żółta Ekipa","new named Koszalin career")
	check(g.map_art != null and g.state.layout.LOTS.size() == 40,"Koszalin resource loaded")
	g.dispatch("overview")
	await process_frame
	check(g.zone_shapes.size() == 6 and g.zone_lines.size() == 6,"six nonrectangular districts displayed in Koszalin")
	g.state.cash = 770
	var job: int = int(g.state.offers()[0])
	g.dispatch("start",job)
	check(g.state.active,"first job accepted on alternate city")
	g.dispatch("profile")
	g.dispatch("pick_city",0)
	g.company_edit.text = "Białogard remonty"
	g.dispatch("save_company")
	check(g.state.company_name == "Białogard remonty" and g.state.city_id == 0 and not g.state.active and g.state.cash == 260,"separate fresh Białogard career")
	g.dispatch("rename")
	g.company_edit.text = "Remonty nad Parsętą"
	g.dispatch("save_company")
	check(g.read_data(g.city_save(0)).company_name == "Remonty nad Parsętą","rename persisted")
	g.dispatch("profile")
	g.dispatch("pick_city",1)
	check(g.state.city_id == 1 and g.state.company_name == "Żółta Ekipa" and g.state.active and g.state.job == job and g.state.cash == 625,"alternate city retains active contract and cash")
	var copy := Game.instantiate()
	root.add_child(copy)
	check(copy.state.city_id == 1 and copy.state.active,"last city restored on relaunch")
	copy.write_data(copy.city_save(0),{"version":4,"cash":1234,"active":false})
	check(copy.resume_city(0) and copy.state.cash == 1234 and copy.state.company_name == State.DEFAULT_COMPANY,"v0.5 save rehomes automatically to Białogard")
	copy.dispatch("reset_prompt")
	copy.dispatch("reset_game")
	copy.dispatch("company_back")
	check(copy.state.cash == 1234 and copy.read_data(copy.city_save(0)).cash == 1234,"cancel reset keeps save")
	print("v0.6 independent city careers: ", "PASS" if not failed else "FAIL")
	quit(int(failed))
