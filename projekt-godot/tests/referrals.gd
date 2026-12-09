extends SceneTree

const State = preload("res://state.gd")
const Game = preload("res://game.tscn")
var failed := false

func _initialize() -> void: call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		push_error(why)

func finish(s: RefCounted) -> int:
	for i in range(s.progress.size()): s.step(1000,i,-1)
	return s.invoice()

func roundtrip(s: RefCounted) -> RefCounted:
	var n := State.new()
	n.restore(JSON.parse_string(JSON.stringify(s.snapshot(),"",true,true)))
	return n

func verify_city(city: int) -> void:
	var s := State.new()
	s.use_city(city)
	s.career_seed = 725
	check(s.referral_id() == -1 and s.begin(0),"no unearned referrals, tutorial begins")
	check(finish(s) == 380,"first payment unchanged")
	var referred := s.referral_id()
	check(referred >= State.LOT_START and s.last_new_referral == referred,"first job generates a highlight")
	if referred < 0: return
	var original := s.details(referred).duplicate(true)
	var a: Dictionary = s.layout.LOTS[s.lot_for_job(0)]
	var b: Dictionary = s.layout.LOTS[s.lot_for_job(referred)]
	check(s.lot_for_job(0) != s.lot_for_job(referred) and Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y)) <= State.REFERRAL_RADIUS,"genuinely nearby different lot")
	check(original.referral_from == "Klient na osiedlu" and s.can_begin(referred),"clear source, affordable for present equipment and cash")
	var outsider := 1-city
	s.expanded = true
	s.van = true
	check(s.visit_city(outsider) and s.referral_id() == -1,"other city doesn't inherit referral")
	check(s.visit_city(city) and s.referral_id() == referred,"return to existing referral")
	s = roundtrip(s)
	check(s.referral_id() == referred and s.details(referred) == original,"persistence keeps outstanding referral and quote")
	s.market_time = 130.0
	for offer in s.offers():
		check(offer == referred or s.lot_for_job(offer) != s.lot_for_job(referred),"no duplicate pin on referred property")
	check(s.left(referred) > 0 and s.details(referred) == original,"ordinary waves do not expire or reroll referral")
	var expiring := s.snapshot()
	expiring.saved_at -= 200
	var expired := State.new()
	expired.restore(expiring)
	check(expired.referral_id() < 0 and expired.offers().size() > 0,"expiration while offline; regular market remains")
	var upfront := s.materials(referred)
	var old_wallet := s.cash
	check(s.begin(referred) and s.cash == old_wallet-upfront and s.referral_id() < 0,"single upfront charge and consumes referral")
	s.step(1,0,-1)
	s.market_time = 320.0
	s = roundtrip(s)
	check(s.active and s.job == referred and s.details(referred) == original and s.progress[0] > 0,"accepted referral survives original expiration and reboot")
	check(finish(s) == int(original.pay) and s.cash == old_wallet-upfront+int(original.pay),"promised payout with bonus")
	check(s.invoice() == 0 and s.referral_id() == -1 and s.last_new_referral == -1,"no duplicate payment or self-sustaining referral loop")
	var ordinary_count := 0
	while ordinary_count < 4 and s.referral_id() < 0:
		var candidate := -1
		for offer in s.offers():
			if s.can_begin(offer):
				candidate = offer
				break
		check(candidate >= 0 and s.begin(candidate),"ordinary jobs remain available")
		if candidate < 0: break
		finish(s)
		ordinary_count += 1
		if ordinary_count == 1: check(s.referral_id() < 0,"no next referral before cooldown")
	check(s.referral_id() >= 0,"regular work brings additional referral opportunities")

func wait_ui() -> void:
	for frame in range(12): await process_frame

func tap(g: Node2D, action: String, id: int) -> void:
	await wait_ui()
	for hit in g.hits:
		if hit[1] != action or int(hit[2]) != id: continue
		var r: Rect2 = hit[0]
		for down in [true,false]:
			var e := InputEventScreenTouch.new()
			e.position = g.get_global_transform_with_canvas()*r.get_center()
			e.pressed = down
			e.index = 0
			g._input(e)
		await wait_ui()
		return
	check(false,"visible touch action: %s %d" % [action,id])

func verify_ui() -> void:
	var g := Game.instantiate()
	root.add_child(g)
	await wait_ui()
	g.state.career_seed = 725
	await tap(g,"board",-1)
	await tap(g,"locate_offer",0)
	await tap(g,"start",0)
	g.state.progress.fill(1.0)
	await tap(g,"invoice",-1)
	var id: int = g.state.referral_id()
	check(g.screen == "receipt" and id >= 0,"receipt offers follow-up")
	await tap(g,"receipt_referral",id)
	check(g.screen == "city" and g.focus == id and g.sheet_mode == "detail","receipt opens exact map property")
	var key: float = g.sheet_referral_key
	g.state.market_time = State.WINDOW + 2.0
	await wait_ui()
	check(g.offer_sheet_is_current(id) and g.state.referral_key(id) == key,"opened referral card stays valid across regular rotations")
	await tap(g,"start",id)
	check(g.screen == "play" and g.state.job == id and g.state.details(id).has("referral_from"),"tap accepts referred work")
	# Migrate a 0.9 career and ensure a cash flow path to the new mechanic.
	var old := State.new()
	old.restore({"version":8,"cash":900,"city_id":1,"jobs_done":18,"reputation":21,"wholesale":1,"gear":[3]})
	check(old.city_id == 1 and old.wholesale == 1 and old.referral_id() < 0,"old investments migrate")
	for offer in old.offers():
		if old.begin(offer):
			finish(old)
			break
	check(old.referral_id() >= 0,"existing player can discover referrals on next ordinary completion")

func run() -> void:
	verify_city(0)
	verify_city(1)
	await verify_ui()
	print("v0.10 referrals, expiry, persistence and touch: ", "FAIL" if failed else "PASS")
	quit(int(failed))
