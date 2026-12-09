extends SceneTree
const S = preload("res://state.gd")
var fails := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> void:
	if ok: return
	fails += 1
	push_error(text)

func finish(s: RefCounted) -> int:
	for i in range(s.progress.size()): s.step(1000.0,i,-1)
	return s.invoice()

func verify_scope(s: RefCounted, offer: int) -> void:
	var j := s.details(offer) as Dictionary
	if offer < S.LOT_START or s.trade_id(offer) >= 3: return
	check(j.has("room_scopes") and j.has("room_trades"),"every new interior quote carries room metadata")
	check(j.rooms.size() == j.room_scopes.size() and j.rooms.size() == j.room_trades.size(),"matching metadata")
	check(j.rooms.size() >= 1 and j.rooms.size() <= 2 and j.tasks.size() <= 6,"size suitable for playing")
	var touched := {}
	for task in j.tasks:
		touched[int(task[1])] = true
		check(task.size() == 4 and task[1] >= 0 and task[1] < j.rooms.size(),"step references a scoped room and tool")
		var expected := [0,3,2][int(j.room_trades[int(task[1])])] as int
		check(expected == int(task[3]),"the tool corresponds to the room's task")
	check(touched.size() == j.rooms.size(),"no additional untouched room")

func work_samples(s: RefCounted) -> Dictionary:
	var picked: Dictionary = {}
	for wave in range(165):
		s.market_time = wave*S.WINDOW
		for id in s.offers():
			verify_scope(s,id)
			if s.trade_id(id) == 1:
				var j := s.details(id) as Dictionary
				var branch := str(j.name)
				if branch == "Podłoga i malowanie": branch += " " + str(j.room_trades[0])
				picked[branch] = [wave,id]
			if s.trade_id(id) == 0 and s.details(id).name == "Gładź i malowanie":
				picked["plaster"] = [wave,id]
			if s.trade_id(id) == 0 and s.details(id).name == "Tynkowanie i malowanie":
				picked["tynk"] = [wave,id]
		if picked.size() >= 7: break
	return picked

func run() -> void:
	for city in [0,1]:
		var s := S.new()
		check(s.use_city(city),"city loaded")
		s.career_seed = 30 + city
		s.cash = 20000
		s.gear.assign([3])
		var picked := work_samples(s)
		for branch in ["Wymiana podłogi","Podłoga i malowanie 0","Podłoga i malowanie 1","Podłogi w dwóch pokojach","plaster","tynk","Podłoga, tynk i malowanie"]:
			check(picked.has(branch),"found randomized scope: " + branch)
		if picked.size() < 7: continue
		var a: Array = picked["Podłoga i malowanie 0"]
		s.market_time = int(a[0])*S.WINDOW
		var id: int = a[1]
		var chosen := s.details(id) as Dictionary
		check(chosen.room_trades == [0,1] and "Kuchnia" not in chosen.rooms,"paint in the first room and floor in a different room; no unrelated kitchen")
		s.gear.clear()
		check(s.job_tools(id) == [3] and s.missing_requirements(id) == ["Pilarka i wyrzynarka"] and not s.can_begin(id),"the mixed job quotes the saw exactly and cannot skip the gate")
		s.gear.assign([3])
		check(s.details(id) == chosen and s.can_begin(id) and s.begin(id),"restoring gear unlocks the same unchanged mixed quote")
		check(s.available(0) and s.available(2) and not s.available(1) and not s.available(3),"paint prep and floor work can start independently, each with dependencies")
		check(s.task_tool(0) == 0 and s.task_tool(2) == 3,"per-task helper tool selected")
		var wallet: int = s.cash
		s.market_time += S.WINDOW * 2
		var replay := S.new()
		replay.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
		check(replay.details(replay.job) == chosen and replay.progress.size() == 5 and replay.cash == wallet,"mixed scope stays frozen after save and market rotation")
		check(finish(replay) == int(chosen.pay) and replay.cash == wallet+int(chosen.pay) and replay.invoice() == 0,"pays exactly once for all rooms")
		var b: Array = picked["Podłogi w dwóch pokojach"]
		s.market_time = int(b[0])*S.WINDOW
		s = S.new()
		s.use_city(city)
		s.career_seed = 30 + city
		s.cash = 20000
		s.gear.assign([3])
		s.market_time = int(b[0])*S.WINDOW
		var double_id: int = b[1]
		var double_quote: Dictionary = s.details(double_id)
		check(double_quote.room_trades == [1,1] and double_quote.rooms[0] != double_quote.rooms[1] and double_quote.tasks.size() == 6,"two distinct rooms and two full floor sequences")
		check(s.begin(double_id) and s.available(0) and s.available(3) and not s.available(4),"separate floor prep in each room")
		s.step(1000.0,0,-1)
		check(s.available(1) and s.available(3) and not s.available(4),"floor prep in room A does not complete prep in room B")
		replay.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
		check(replay.details(replay.job) == double_quote and replay.progress.size() == 6 and replay.progress[0] == 1.0,"six stages survive the save format")
		var deep: Array = picked["Podłoga, tynk i malowanie"]
		s = S.new()
		s.use_city(city)
		s.career_seed = 30 + city
		s.gear.assign([3])
		s.cash = 20000
		s.market_time = int(deep[0])*S.WINDOW
		var deep_id: int = deep[1]
		var deep_quote: Dictionary = s.details(deep_id)
		var tynk_room: int = deep_quote.room_scopes.find("Tynkowanie i malowanie")
		check(deep_quote.tasks.size() == 6 and tynk_room >= 0 and deep_quote.room_scopes[1-tynk_room] == "Wymiana podłogi",
			"one room has flooring, the other genuine plaster then paint")
		var tynk_steps := []
		for task in deep_quote.tasks:
			if int(task[1]) == tynk_room: tynk_steps.append(task[0])
		check(tynk_steps == ["Przygotuj ściany","Nałóż i wyrównaj tynk","Pomaluj ściany"],"true plastering is separate from skim coat")
		check(s.begin(deep_id) and finish(s) == int(deep_quote.pay),"six-stage mixed plaster contract is playable")
		var tynk_only: Array = picked["tynk"]
		s = S.new()
		s.use_city(city)
		s.career_seed = 30 + city
		s.market_time = int(tynk_only[0])*S.WINDOW
		var tynk_only_id: int = tynk_only[1]
		check(s.can_begin(tynk_only_id) and "Tynkowanie i malowanie" in s.details(tynk_only_id).room_scopes,
			"regular plastering is accessible with starter equipment")
		var plaster: Array = picked["plaster"]
		s = S.new()
		s.use_city(city)
		s.career_seed = 30 + city
		s.market_time = int(plaster[0])*S.WINDOW
		s.cash = 0
		var paint_id: int = plaster[1]
		var quoted := s.details(paint_id) as Dictionary
		check(s.job_tools(paint_id).is_empty() and s.can_begin(paint_id) and s.materials(paint_id) == 0,"plaster can be done with the basic kit and does not remove the depleted-cash route")
		check(s.begin(paint_id),"start combined paint/plaster")
		var apply := -1
		var sand := -1
		var coat := -1
		for n in range(quoted.tasks.size()):
			if str(quoted.tasks[n][0]).begins_with("Nałóż"): apply = n
			if str(quoted.tasks[n][0]).begins_with("Wyszlifuj"): sand = n
		if sand >= 0: coat = sand + 1
		check(apply >= 0 and sand == apply+1 and str(quoted.tasks[coat][0]).begins_with("Pomaluj"),"prep, compound, sanding and paint ordered in one room")
		check(not s.available(sand) and not s.available(coat),"cannot sand or paint before compound")
		for earlier in range(apply+1): s.step(1000.0,earlier,-1)
		check(s.available(sand) and not s.available(coat),"sand required before painting")
		s.step(1000.0,sand,-1)
		check(s.available(coat),"painting becomes available after sanding")
	var migrated := S.new()
	migrated.restore({"version":6,"city_id":1,"career_seed":92,"cash":330,"active":true,"job":46,"progress":[1.0,.56,0],"material_paid":660,
		"active_quote":{"name":"Archiwalne panele","client":"Przy dworcu","pay":1510,"cost":660,"rep":2,"trade":1,"rooms":["Podłoga","Listwy"],
		"tasks":[["Zerwij starą podłogę",0,6.0],["Ułóż nowe panele",0,10.0],["Dotnij i załóż listwy",1,8.0]]}})
	check(migrated.active and migrated.progress == [1.0,.56,0.0] and migrated.details(46).name == "Archiwalne panele" and migrated.task_tool(1) == 3,
		"v0.7 accepted quote retains old task structure and falls back to the trade tool")
	check(finish(migrated) == 1510 and migrated.cash == 1840,"migrated quote paid without charging materials again")
	print("v0.8 mixed room market: ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	quit(int(fails > 0))
