extends Node2D

const State = preload("res://state.gd")
const Cities = preload("res://city_catalog.gd")
const Shop = preload("res://monetization.gd")
const SAVE = "user://crew_v1.json"
const BACKDROP = preload("res://art/backdrop.svg")
const LAST_CITY = "user://crew_last_city.json"
const FONT_BOLD = preload("res://art/UI-Bold.ttf")
# v0.19: nowoczesna paleta (szkło, miękkie cienie, żywe akcenty).
const PANEL = Color("#1b2a3ef2")
const PANEL2 = Color("#2c3e57")
const TEXT = Color("#f8fafc")
const MUTED = Color("#a9b9cd")
const GOLD = Color("#fbbf4e")
const MINT = Color("#5fe3cb")
const DARK = Color("#0f1b2b")
const ROOMS = [Rect2(38,226,404,156),Rect2(38,399,404,156)]
const STATIONS = [Vector2(255,302),Vector2(255,478)]
const CROSS_X = 404.0
const SCREEN = Vector2(480,840)
var map_view := Rect2(Vector2.ZERO,SCREEN)
const WORLD := Vector2(1440,1160)
const MAX_ZOOM := 2.70
const START_VIEW: Vector2 = State.Layout.START_VIEW
const NAME_FIELD := Rect2(44,253,392,58)
var sheet_mode := ""
var sheet_wave := -1
var sheet_referral_key := -1.0
var sheet_quote: Dictionary = {}
var sheet_progress := 0.0
var sheet_area := Rect2()
var pin_bounds: Array[Rect2] = []
var last_board_size := Vector2.ZERO
var overview_mode := false
var has_career := false
var map_art: Texture2D
var company_edit: LineEdit
var selected_city := 0
var company_mode := "new"
var careers: Dictionary = {}
var picker_page := 0
const CITY_PAGE_SIZE := 5
const REGION_PAGE_SIZE := 7
var region_page := 0
var zone_shapes: Array = []
var zone_lines: Array = []
var shaped_cam := Vector2(-100,-100)
var shaped_zoom := -1.0
# Muszą być większe niż liczba zleceń w największym mieście (Szczecin ma ~800).
const ZONE_LOCK := 100000
const BASE_ID := 100500
const SHOP_ID := 100501
var cam := START_VIEW
var zoom := 0.64
var touches: Dictionary = {}
var gesture_started := Vector2.ZERO
var gesture_moved := false
var mouse_map := false
var paused_at := 0.0
var present_offer := -1
var market_second := -1
var shop_tab := 0
var base_tab := 0
var rank_zone := -1
var traffic: Array = []
var focus := -1
var state = State.new()
var shop = Shop.new()
var screen := "city"
var pos := Vector2(399,347)
var destination := pos
var worker := Vector2(398,347)
var working := -1
var crew_task := -1
var wanted_task := -1
var toast := ""
var toast_t := 0.0
# v0.20: animacja monet i dźwięki (generowane w kodzie, bez plików audio).
var coin_t := 0.0
var coin_amount := 0
var coin_seed := 0
var sfx: AudioStreamPlayer
var sfx_coin: AudioStreamWAV
var sfx_click: AudioStreamWAV
var branch_toast := ""
var branch_toast_t := 0.0
var last_branch_tick := -1
var elapsed := 0.0
var save_t := 0.0
var payout := 0
var finished_name := ""
var receipt_referral := -1
var hits: Array = []
var font: Font = preload("res://art/UI-Regular.ttf")
var qa := false

func tone(notes: Array, length: float, volume := 0.35) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var per := int(rate*length)
	for n in notes:
		for i in range(per):
			var t := float(i)/rate
			var env := exp(-t*7.0)*minf(1.0,t*200.0)
			var v := sin(TAU*float(n)*t)*0.7 + sin(TAU*float(n)*2.0*t)*0.2
			var sample := clampi(int(v*env*volume*32767.0),-32768,32767)
			data.append(sample & 0xff)
			data.append((sample >> 8) & 0xff)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func setup_audio() -> void:
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	sfx_coin = tone([1318.5,1760.0,2093.0],0.11)
	sfx_click = tone([880.0],0.035,0.18)

func play(stream: AudioStream) -> void:
	if sfx == null or stream == null or qa: return
	sfx.stream = stream
	sfx.play()

func coin_burst(amount: int) -> void:
	coin_amount = amount
	coin_t = 1.6
	coin_seed += 1
	play(sfx_coin)

func draw_coin_fx() -> void:
	if coin_t <= 0.0: return
	var k := 1.0-coin_t/1.6
	var rng := RandomNumberGenerator.new()
	rng.seed = coin_seed
	var target := Vector2(44,108)
	for i in range(14):
		var start := Vector2(240+rng.randf_range(-120,120),470+rng.randf_range(-90,60))
		var delay := rng.randf_range(0.0,0.35)
		var f := clampf((k-delay)/0.65,0.0,1.0)
		if f <= 0.0 or f >= 1.0: continue
		var mid := (start+target)/2.0 + Vector2(rng.randf_range(-80,80),-160)
		var p := start.lerp(mid,f).lerp(mid.lerp(target,f),f)
		draw_circle(p,7.0,GOLD,true,-1,true)
		draw_arc(p,4.5,0,TAU,16,Color("#b7791f"),1.2,true)
	var a := clampf(coin_t/0.6,0.0,1.0)
	center_bold(240,420-k*60,"+%d zł" % coin_amount,34,Color(GOLD.r,GOLD.g,GOLD.b,a))

func _ready() -> void:
	setup_audio()
	qa = "--qa-shot" in OS.get_cmdline_user_args() or "--qa-input" in OS.get_cmdline_user_args()
	setup_name_field()
	update_layout()
	coach_on = not qa and get_tree().get_script() == null and OS.get_environment("WALEK_TEST_LEVEL").is_empty()
	coach_load()
	if coach_on: splash_t = 1.8
	if not qa:
		load_game()
		shop.restore_debug()
	else:
		has_career = true
		reload_map()
	if "--qa-shot" in OS.get_cmdline_user_args():
		state.reputation = 6
		state.cash = 3450
		state.hire()
		state.equip_crew()
		state.open_job(2)
		focus = 2
		screen = "play"
		crew_task = 0
		worker = STATIONS[0]
		state.progress[0] = 0.43
		pos = STATIONS[1] + Vector2(15,10)
		destination = pos

func setup_name_field() -> void:
	company_edit = LineEdit.new()
	company_edit.position = NAME_FIELD.position
	company_edit.size = NAME_FIELD.size
	company_edit.placeholder_text = "Np. Ekipa Przemka"
	company_edit.max_length = 28
	company_edit.clear_button_enabled = true
	company_edit.virtual_keyboard_enabled = true
	company_edit.add_theme_font_override("font",font)
	company_edit.add_theme_font_size_override("font_size",20)
	company_edit.add_theme_color_override("font_color",TEXT)
	company_edit.add_theme_color_override("font_placeholder_color",MUTED)
	for key in ["normal","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#1d2a39") if key == "normal" else Color("#243749")
		style.border_color = Color("#506b82") if key == "normal" else MINT
		style.set_border_width_all(1 if key == "normal" else 2)
		style.set_corner_radius_all(12)
		style.content_margin_left = 14
		style.content_margin_right = 14
		company_edit.add_theme_stylebox_override(key,style)
	company_edit.text_submitted.connect(func(_value: String): dispatch("save_company"))
	company_edit.hide()
	add_child(company_edit)

func city_save(id: int) -> String:
	return SAVE if id == 0 else "user://crew_%s.json" % Cities.PLAYABLE[id].get("save",Cities.PLAYABLE[id].key)

func read_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return decoded if decoded is Dictionary else {}

func write_data(path: String, value: Dictionary) -> bool:
	var f := FileAccess.open(path + ".tmp",FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(value,"",true,true))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"),ProjectSettings.globalize_path(path)) == OK

func load_game() -> void:
	var remembered := int(read_data(LAST_CITY).get("city_id",0))
	if Cities.valid(remembered) and resume_city(remembered): return
	if remembered != 0 and resume_city(0): return
	open_picker()

func resume_city(id: int) -> bool:
	if not Cities.valid(id): return false
	var d := read_data(city_save(id))
	if int(d.get("version",0)) not in range(1,State.SAVE_VERSION+1) or int(d.get("city_id",0)) != id: return false
	var next := State.new()
	next.restore(d)
	if next.home_city != id: return false
	enter_career(next)
	return true

func save_game() -> bool:
	if qa: return true
	if not has_career: return false
	return write_data(city_save(state.home_city),state.snapshot())

func reload_map() -> void:
	var url: String = Cities.PLAYABLE[state.city_id].art
	map_art = load(url) as Texture2D
	cam = state.layout.START_VIEW
	overview_mode = false
	zoom = start_zoom()
	clamp_map()
	shaped_zoom = -1
	init_traffic()
	site_map_key = -1

func enter_career(next: RefCounted) -> void:
	state = next
	state.tick_branches(false)
	branch_toast_t = 0.0
	last_branch_tick = -1
	base_tab = 0
	has_career = true
	if not qa: write_data(LAST_CITY,{"city_id":state.home_city})
	reload_map()
	working = -1
	crew_task = -1
	wanted_task = -1
	pos = Vector2(398,350)
	worker = pos + Vector2(-24,0)
	destination = pos
	market_second = -1
	present_offer = state.offers().size()
	touches.clear()
	mouse_map = false
	if state.active and state.crew_until < 0:
		screen = "play"
		focus = state.job
	else:
		screen = "city"
		focus = -1
	sheet_mode = ""
	sheet_progress = 0
	close_company_input()
	coach_key = ""
	if coach_on: coach_init_career()

func open_picker() -> void:
	picker_page = floori(float(state.home_city)/CITY_PAGE_SIZE) if has_career else 0
	careers.clear()
	for id in range(Cities.PLAYABLE.size()):
		var d := read_data(city_save(id))
		if int(d.get("version",0)) in range(1,State.SAVE_VERSION+1) and int(d.get("city_id",0)) == id:
			careers[id] = str(d.get("company_name",State.DEFAULT_COMPANY))
	screen = "profile"
	close_company_input()

func open_company_input(id: int, mode: String) -> void:
	selected_city = id
	company_mode = mode
	company_edit.text = state.company_name if mode == "rename" else ""
	company_edit.show()
	screen = "company_input"

func close_company_input() -> void:
	if not company_edit.visible: return
	company_edit.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): DisplayServer.virtual_keyboard_hide()
	company_edit.hide()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		touches.clear()
		mouse_map = false
		paused_at = Time.get_unix_time_from_system()
		save_game()
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready() and paused_at > 0.0:
		state.market_time += clampf(Time.get_unix_time_from_system()-paused_at,0,86400)
		paused_at = 0.0
		if state.tick_branches(false): save_game()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if coach_key == "alert":
			# Komunikat informacyjny zamyka „wstecz”; decyzji (reklamacja) nie.
			if not state.alerts.is_empty() and not state.alerts[0].has("alt"):
				state.resolve_alert(true)
				coach_key = ""
			return
		if not coach_key.is_empty():
			coach_seen[coach_key] = true
			coach_key = ""
			coach_save()
			return
		if screen == "help" and help_page >= 0:
			help_page = -1
			return
		if screen == "company_input":
			if company_edit.has_focus():
				company_edit.release_focus()
				if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): DisplayServer.virtual_keyboard_hide()
			else: dispatch("company_back")
		elif screen == "profile" and not has_career: get_tree().quit()
		elif screen == "play": dispatch("city")
		elif screen != "city": dispatch("city")
		elif not sheet_mode.is_empty(): dispatch("close_sheet")
		else:
			save_game()
			get_tree().quit()


func say(msg: String) -> void:
	toast = msg
	toast_t = 2.7

func _process(delta: float) -> void:
	if splash_t > 0.0:
		splash_t = maxf(0.0,splash_t-delta)
		queue_redraw()
		return
	coach_update()
	update_layout()
	sheet_progress = move_toward(sheet_progress,0.0 if sheet_mode.is_empty() else 1.0,delta*7.5)
	elapsed += delta
	if has_career and paused_at <= 0.0: state.market_time += delta
	if floori(state.market_time) != market_second:
		market_second = floori(state.market_time)
		present_offer = state.offers().size()
	if screen != "play":
		save_t += delta
		if save_t > 15.0:
			save_t = 0
			save_game()
	toast_t = maxf(0.0,toast_t - delta)
	if coin_t > 0.0:
		coin_t = maxf(0.0,coin_t-delta)
		queue_redraw()
	branch_toast_t = maxf(0,branch_toast_t-delta)
	if has_career and paused_at <= 0 and screen not in ["profile","company_input","reset"]:
		var second := floori(state.market_time)
		if second != last_branch_tick:
			last_branch_tick = second
			# The player manages this branch; only the branch left in the background
			# may auto-accept. Already assigned crews finish in either city.
			if state.tick_branches(true,false): save_game()
		if branch_toast_t <= 0 and not state.branch_events.is_empty():
			branch_toast = state.branch_events.pop_front()
			branch_toast_t = 3.2
			save_game()
	refresh_map_trip()
	if screen == "play" and state.active and state.crew_until < 0:
		pos = walk(pos,destination,delta*210.0)
		if wanted_task >= 0 and pos.distance_to(destination) < 9.0:
			if state.available(wanted_task) and (wanted_task != crew_task or state.can_team_up(wanted_task)): working = wanted_task
			wanted_task = -1
		var worker_at := -1
		if crew_task >= 0:
			var spot: Vector2 = STATIONS[int(state.details(state.job).tasks[crew_task][1])] + Vector2(-25,0)
			worker = walk(worker,spot,delta*163.0)
			if worker.distance_to(spot) < 7.0: worker_at = crew_task
		state.step(delta,working,worker_at)
		if working >= 0 and not state.available(working):
			working = -1
			save_game()
			say("Gotowe! Wybierz kolejną pracę.")
		if crew_task >= 0 and not state.available(crew_task):
			crew_task = -1
			save_game()
			say("Pomocnik skończył. Przydziel mu kolejne zadanie.")
		save_t += delta
		if save_t > 3:
			save_t = 0
			save_game()
	queue_redraw()

func walk(from: Vector2, to: Vector2, distance: float) -> Vector2:
	var crossing := (from.y < 394.0) != (to.y < 394.0)
	var gate := Vector2(CROSS_X,394)
	if crossing:
		if absf(from.x - CROSS_X) > 4.0:
			return from.move_toward(Vector2(CROSS_X,clampf(from.y,240,541)),distance)
		return from.move_toward(gate + Vector2(0,12 if to.y >= 394 else -12),distance)
	return from.move_toward(to,distance)

func task_for(room: int) -> int:
	if not state.active: return -1
	for i in range(state.progress.size()):
		if int(state.details(state.job).tasks[i][1]) == room and state.available(i): return i
	return -1

func select_task(i: int) -> void:
	if not state.available(i): return
	if crew_task >= 0 and crew_task != i and not state.crew_can_do(crew_task): crew_task = -1
	if i == crew_task and not state.can_team_up(i):
		say("Tę pracę robi już pomocnik.")
		return
	working = -1
	wanted_task = i
	destination = STATIONS[int(state.details(state.job).tasks[i][1])] + Vector2(15,10)

func assign(i: int) -> void:
	if not state.available(i): return
	if i != crew_task and not state.crew_can_do(i) and not ((i == working or i == wanted_task) and state.can_team_up(i)): return
	if i == crew_task:
		crew_task = -1
		say("Pomocnik czeka na zadanie.")
		return
	var together: bool = i == working or i == wanted_task
	if not state.can_team_up(i):
		if i == working: working = -1
		if i == wanted_task: wanted_task = -1
	crew_task = i
	say("Pracujecie razem. Robota pójdzie szybciej." if together and state.can_team_up(i) else "Pomocnik przejął zadanie.")

func help_task(i: int) -> void:
	if not state.available(i) or not state.can_team_up(i): return
	select_task(i)
	crew_task = i
	say("Pracujecie razem (ekipa %d os.). Robota pójdzie szybciej." % state.main_crew_size())

func offer_sheet_is_current(id: int) -> bool:
	if sheet_referral_key >= 0.0:
		return sheet_referral_key == state.referral_key(id)
	return sheet_wave == state.market_cycle() and not state.is_referral(id)

func dispatch(action: String, id := -1) -> void:
	if action != "wholesale": pending_wholesale = -1
	if action != "take_loan": pending_loan = -1
	match action:
		"start":
			if sheet_mode == "detail" and not offer_sheet_is_current(id):
				say("Oferty się zmieniły. Sprawdź warunki ponownie.")
				sheet_mode = "board"
				return
			if not state.begin(id): return
			focus = id
			working = -1
			crew_task = -1
			wanted_task = -1
			pos = Vector2(398,350)
			destination = pos
			worker = pos + Vector2(-24,0)
			screen = "play"
			save_game()
		"hire":
			if state.hire(): 
				save_game()
				say("Zatrudniony. Sprzęt kupisz w sklepie.")
		"upgrade":
			if state.upgrade():
				save_game()
				say("Wałek: poziom %d/%d. Malujesz szybciej." % [state.tool_level(0),State.TOOL_MAX_LEVEL])
		"equip":
			if state.equip_crew():
				save_game()
				say("Pomocnik ma już własny zestaw.")
		"train":
			if state.train_worker(id):
				save_game()
				say("%s: poziom %d. Pracuje szybciej i lepiej." % [String(state.workers[id].name),int(state.workers[id].level)])
		"take_loan":
			# Kredyt to poważna decyzja: pierwszy dotyk pokazuje warunki, drugi bierze.
			if pending_loan != id:
				pending_loan = id
				say("Dotknij jeszcze raz, by wziąć %d zł." % state.loan_amount(id))
				return
			pending_loan = -1
			var amount: int = state.loan_amount(id)
			if state.take_loan(id):
				save_game()
				coin_burst(amount)
				say("Bank wypłacił %d zł." % amount)
		"repay_loan":
			if state.repay_loan():
				save_game()
				say("Kredyt spłacony.")
		"repay_part":
			var part: int = state.part_repay_amount()
			if state.repay_part():
				save_game()
				say("Nadpłacono %d zł kredytu." % part)
		"crew_pro":
			if state.upgrade_crew():
				save_game()
				say("Zestaw pomocnika: poziom %d/%d." % [state.crew_kit,State.CREW_KIT_MAX])
		"crew_offer":
			if not offer_sheet_is_current(id):
				say("Oferty się zmieniły. Sprawdź warunki ponownie.")
				sheet_mode = "board"
				return
			if state.dispatch_crew(id):
				dispatch("city")
		"side_crew":
			if not offer_sheet_is_current(id):
				say("Oferty się zmieniły. Sprawdź warunki ponownie.")
				sheet_mode = "board"
				return
			if state.send_side_crew(id):
				save_game()
				say("Kolejna ekipa pojechała do pracy.")
				sheet_mode = "board"
		"more_branch":
			if state.buy_more_branch(id):
				save_game()
				say("Nowy oddział: %s." % Cities.name_for(id))
		"boss_list":
			focus = -1
			sheet_mode = "districts"
		"toggle_boss":
			if state.boss_unlocked() and (state.boss_on or state.boss_ready()):
				state.boss_on = not state.boss_on
				save_game()
				say("Tryb prezesa: ekipy same biorą zlecenia w siedzibie." if state.boss_on else "Tryb prezesa wyłączony.")
		"base_visit":
			var before: int = state.city_id
			business_action("visit",id)
			if state.city_id != before: screen = "base"
		"rank":
			rank_zone = -1
			screen = "rank"
		"rank_scope":
			rank_zone = posmod(rank_zone+1+id,state.zone_count()+1)-1
		"rank_district":
			if id >= 0 and id < state.zone_count():
				rank_zone = id
				sheet_mode = ""
				screen = "rank"
		"upgrade_campaign":
			if state.upgrade_campaign():
				save_game()
				say("Kampania: poziom %d/%d." % [state.campaign_level,State.CAMPAIGN_MAX])
		"campaign":
			var result: int = state.launch_campaign(rank_zone,id)
			if result >= 0:
				save_game()
				say("Rywal traci %d REP w tej dzielnicy." % result if result > 0 else "Kampania nie zmieniła reputacji rywala.")
		"handoff":
			if state.send_crew():
				dispatch("city")
		"buy_auto":
			if state.buy_auto():
				say("Automat: poziom %d/%d" % [state.auto_level,State.AUTO_MAX_LEVEL])
				save_game()
		"toggle_auto":
			if state.auto_level > 0:
				state.auto_on = not state.auto_on
				save_game()
		"task": select_task(id)
		"assign": assign(id)
		"help": help_task(id)
		"invoice":
			if not state.ready_to_invoice(): return
			finished_name = state.details(state.job).name
			payout = state.invoice()
			coin_burst(payout)
			receipt_referral = state.last_new_referral
			screen = "receipt"
			save_game()
		"city":
			screen = "city"
			focus = -1
			sheet_mode = ""
			save_game()
		"receipt_referral":
			dispatch("city")
			if state.is_referral(id): dispatch("locate_offer",id)
			else: dispatch("board")
		"focus":
			focus = id
			sheet_wave = state.market_cycle()
			sheet_referral_key = state.referral_key(id)
			sheet_quote = state.details(id).duplicate(true) if state.valid_job(id) else {}
			sheet_mode = "detail"
		"close_sheet":
			focus = -1
			sheet_mode = ""
		"board":
			focus = -1
			sheet_mode = "board"
		"locate_offer":
			if state.valid_job(id):
				focus = id
				sheet_wave = state.market_cycle()
				sheet_referral_key = state.referral_key(id)
				sheet_quote = state.details(id).duplicate(true)
				sheet_mode = "detail"
				cam = lot_world(id) + Vector2(0,105)/zoom
				clamp_map()
		"zoom":
			var next := clampf(zoom * (1.30 if id > 0 else 1.0/1.30),full_map_zoom(),MAX_ZOOM)
			map_motion(map_view.get_center(),map_view.get_center(),next)
		"find_offer":
			sensible_focus()
			if state.valid_job(focus): dispatch("locate_offer",focus)
		"overview":
			overview_mode = not overview_mode
			zoom = full_map_zoom() if overview_mode else start_zoom()
			cam = WORLD * .5 if overview_mode else state.layout.START_VIEW
			clamp_map()
			dispatch("close_sheet")
		"gear_pro":
			if state.upgrade_tool(id):
				save_game()
				say("Poziom %d kupiony. Praca pójdzie szybciej." % state.tool_level(id))
		"gear":
			if state.buy_gear(id):
				save_game()
				say("Narzędzia kupione.")
		"unlock_zone":
			if state.unlock_zone(id):
				save_game()
				say("Nowa dzielnica jest otwarta.")
				cam = state.layout.ZONE_POINTS[id]
				zoom = start_zoom()
				clamp_map()
				focus = -1
				sheet_mode = ""
				screen = "city"
		"shop_tab": shop_tab = id
		"district":
			cam = state.layout.ZONE_POINTS[id]
			clamp_map()
			focus = ZONE_LOCK+id
			sheet_mode = "detail"
			screen = "city"
		"resume":
			if state.active and state.crew_until < 0:
				focus = state.job
				screen = "play"
		"base":
			base_tab = 6
			screen = "base"
		"base_tab":
			base_tab = clampi(id,0,6)
			pending_wholesale = -1
		"level_up":
			if state.level_up():
				save_game()
				coin_burst(500)
				say("Awans! Firma ma poziom %d: %s." % [state.firm_level,State.LV_NAMES[state.firm_level]])
		"wholesale":
			# Zmiana hurtowni zrywa obecny kontrakt: najpierw pytamy o potwierdzenie.
			var sup := id / 10
			if state.wholesale > 0 and sup != state.supplier and pending_wholesale != id:
				pending_wholesale = id
				say("Dotknij jeszcze raz, by zerwać kontrakt z %s." % String(state.supplier_list()[state.supplier].name))
				return
			pending_wholesale = -1
			business_action(action,id)
		"van", "van_upgrade", "expansion", "branch", "visit":
			business_action(action,id)
		"tools": screen = "tools"
		"shop": screen = "shop"
		"help_open":
			screen = "help"
			help_page = -1
		"about": screen = "about"
		"open_link":
			var links := [BRAND_FACEBOOK,BRAND_PLAY,BRAND_PRIVACY,"mailto:"+BRAND_EMAIL]
			if id >= 0 and id < links.size() and not str(links[id]).is_empty(): OS.shell_open(str(links[id]))
		"help_page": help_page = clampi(id,-1,HELP.size()-1)
		"coach_reset":
			coach_seen.clear()
			coach_skip = false
			coach_init_career()
			coach_save()
			say("Podpowiedzi pokażą się znowu.")
		"map_credits": screen = "map_credits"
		"region":
			region_page = 0
			screen = "region"
		"region_page":
			region_page = clampi(region_page+id,0,maxi(0,ceili(float(Cities.PLAYABLE.size())/REGION_PAGE_SIZE)-1))
		"region_back":
			base_tab = 3
			screen = "base"
		"reset_prompt": screen = "reset"
		"reset_game": open_company_input(state.home_city,"reset")
		"profile":
			if has_career and not save_game():
				say("Nie udało się zapisać firmy. Miasto bez zmian.")
				return
			open_picker()
		"city_page":
			picker_page = clampi(picker_page+id,0,maxi(0,ceili(float(Cities.PLAYABLE.size())/CITY_PAGE_SIZE)-1))
		"pick_city":
			if not Cities.valid(id): return
			if not resume_city(id):
				if careers.has(id):
					say("Nie udało się wczytać zapisu.")
				else: open_company_input(id,"new")
		"rename": open_company_input(state.home_city,"rename")
		"company_back":
			close_company_input()
			if company_mode == "rename" or company_mode == "reset": screen = "shop"
			else: open_picker()
		"save_company":
			if screen != "company_input": return
			var clean: String = Cities.clean_name(company_edit.text)
			if clean.is_empty(): return
			if company_mode == "rename":
				var prev: String = state.company_name
				state.company_name = clean
				if not save_game():
					state.company_name = prev
					say("Nazwy nie zapisano.")
					return
				close_company_input()
				screen = "city"
				say("Zapisano nazwę firmy.")
			else:
				var next := State.new()
				if not next.use_city(selected_city): 
					say("Brak mapy tego miasta.")
					return
				next.company_name = clean
				if not qa and not write_data(city_save(selected_city),next.snapshot()):
					say("Nie udało się zapisać nowej firmy.")
					return
				enter_career(next)
				say("Firma gotowa do pierwszego zlecenia.")
		"profile_back", "cancel":
			if has_career:
				close_company_input()
				dispatch("city")

func business_action(action: String,id: int) -> void:
	var checkpoint: Dictionary = state.snapshot()
	var changed := false
	var result := ""
	match action:
		"van":
			changed = state.buy_van()
			result = "Dostawczak kupiony dla tej bazy."
		"van_upgrade":
			changed = state.upgrade_van()
			result = "Dostawczak: poziom %d/%d." % [state.van_level(),State.VAN_MAX_LEVEL]
		"wholesale":
			changed = state.buy_wholesale(id % 10,id / 10)
			if changed: result = "%s: rabat %d%% od następnej pracy." % [String(state.supplier_list()[state.supplier].name),state.wholesale_rate()]
		"expansion":
			changed = state.unlock_expansion(id)
			result = "%s jest otwarty dla firmy." % Cities.name_for(state.expansion_city())
		"branch":
			changed = state.buy_branch()
			result = "Filia otwarta. Możesz kupić własne auto."
		"visit":
			changed = state.visit_city(id)
	if not changed: return
	if not save_game():
		state.restore(checkpoint)
		say("Nie udało się zapisać zmiany.")
		return
	if action == "visit":
		working = -1
		crew_task = -1
		wanted_task = -1
		pos = Vector2(398,350)
		destination = pos
		worker = pos + Vector2(-24,0)
		reload_map()
		touches.clear()
		present_offer = state.offers().size()
		market_second = -1
		sheet_quote.clear()
		sheet_progress = 0
		dispatch("city")
		result = "Rynek: " + Cities.name_for(state.city_id)
	say(result)

func sensible_focus() -> void:
	var board: Array[int] = state.offers()
	for i in board:
		if state.can_begin(i):
			focus = i
			return
	focus = board[0] if not board.is_empty() else -1

func point(v: Vector2) -> void:
	for j in range(hits.size()-1,-1,-1):
		var h: Array = hits[j]
		if h[0].has_point(v):
			play(sfx_click)
			dispatch(h[1],h[2])
			return
	if screen == "city" and not sheet_mode.is_empty() and not sheet_area.has_point(v):
		dispatch("close_sheet")
	if screen == "play" and (ROOMS[0].has_point(v) or ROOMS[1].has_point(v)):
		if crew_task >= 0 and not state.crew_can_do(crew_task): crew_task = -1
		destination = Vector2(clampf(v.x,52,424),clampf(v.y,255,372) if v.y < 394 else clampf(v.y,410,521))
		working = -1
		wanted_task = -1

func update_layout() -> void:
	var sz := get_viewport_rect().size.max(SCREEN)
	if sz != map_view.size:
		map_view.size = sz
		shaped_zoom = -1
		if screen == "city":
			if overview_mode: zoom = full_map_zoom()
			else: zoom = maxf(zoom,cover_zoom())
			clamp_map()
	position = Vector2.ZERO if screen == "city" else ((sz-SCREEN)*.5).floor()

func full_map_zoom() -> float:
	return minf(map_view.size.x/WORLD.x,map_view.size.y/WORLD.y)

func cover_zoom() -> float:
	return maxf(map_view.size.x/WORLD.x,map_view.size.y/WORLD.y)

func start_zoom() -> float: return maxf(.86,cover_zoom())

func project_map(w: Vector2) -> Vector2:
	return map_view.get_center() + (w-cam)*zoom

func unproject_map(p: Vector2) -> Vector2:
	return cam + (p-map_view.get_center())/zoom

func clamp_map() -> void:
	var edge := map_view.size/(2.0*zoom)
	cam.x = clampf(cam.x,edge.x,WORLD.x-edge.x) if edge.x*2 < WORLD.x else WORLD.x*.5
	cam.y = clampf(cam.y,edge.y,WORLD.y-edge.y) if edge.y*2 < WORLD.y else WORLD.y*.5

func map_motion(before: Vector2, after: Vector2, target_zoom: float) -> void:
	var pin := unproject_map(before)
	zoom = clampf(target_zoom,full_map_zoom(),MAX_ZOOM)
	overview_mode = zoom <= full_map_zoom()+.01
	cam = pin-(after-map_view.get_center())/zoom
	clamp_map()

func map_press_valid(p: Vector2) -> bool:
	if screen != "city" or not map_view.has_point(p) or sheet_area.has_point(p): return false
	for h in hits:
		if h[1] != "focus" and h[0].has_point(p): return false
	return true

func _input(event: InputEvent) -> void:
	var inv := get_global_transform_with_canvas().affine_inverse()
	if splash_t > 0.0:
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed: splash_t = 0.0
		get_viewport().set_input_as_handled()
		return
	if not coach_key.is_empty() and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion):
		if (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)) and event.pressed:
			coach_tap(inv*event.position)
		touches.clear()
		mouse_map = false
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = inv * event.position
		if event.pressed:
			if company_edit.visible and NAME_FIELD.has_point(p):
				company_edit.grab_focus()
				company_edit.edit()
				get_viewport().set_input_as_handled()
				return
			if map_press_valid(p) or not touches.is_empty():
				if touches.is_empty():
					gesture_started = p
					gesture_moved = false
				else: gesture_moved = true
				touches[event.index] = p
			else: point(p)
		elif touches.has(event.index):
			touches.erase(event.index)
			if touches.is_empty() and not gesture_moved and screen == "city": point(p)
	elif event is InputEventScreenDrag and touches.has(event.index):
		var p: Vector2 = inv * event.position
		var old: Vector2 = touches[event.index]
		var keys := touches.keys()
		if touches.size() == 1:
			if p.distance_to(gesture_started) > 6.0: gesture_moved = true
			if gesture_moved: map_motion(old,p,zoom)
		elif touches.size() == 2:
			var other: Vector2 = touches[keys[0] if keys[0] != event.index else keys[1]]
			var before := maxf(12.0,old.distance_to(other))
			var after := maxf(12.0,p.distance_to(other))
			map_motion((old+other)*.5,(p+other)*.5,zoom*after/before)
		touches[event.index] = p
	elif event is InputEventMouseButton:
		var p: Vector2 = inv * event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_map = map_press_valid(p)
				gesture_started = p
				gesture_moved = false
				if not mouse_map: point(p)
			elif mouse_map:
				mouse_map = false
				if not gesture_moved and screen == "city": point(p)
		elif screen == "city" and map_view.has_point(p) and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP: map_motion(p,p,zoom*1.15)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: map_motion(p,p,zoom/1.15)
	elif event is InputEventMouseMotion and mouse_map and screen == "city":
		var p: Vector2 = inv * event.position
		if p.distance_to(gesture_started) > 6.0: gesture_moved = true
		if gesture_moved: map_motion(inv*(event.position-event.relative),p,zoom)

func box(r: Rect2, color: Color, radius := 14, border := Color.TRANSPARENT, width := 1) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.anti_aliasing = true
	s.set_corner_radius_all(radius+4 if r.size.y > 40 and radius >= 11 else radius)
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(width)
	elif r.size.y > 40 and r.size.x > 120 and color.a > .5:
		# Delikatna jasna krawędź od góry: efekt "szkła" jak w nowych aplikacjach.
		s.border_color = Color(1,1,1,.07)
		s.border_width_top = 1
	if r.size.y > 40 and r.size.x > 120 and color.a > .5 and color.v < .5:
		s.shadow_color = Color(0,0,0,.28)
		s.shadow_size = 10
		s.shadow_offset = Vector2(0,4)
	draw_style_box(s,r)

func txt(x: float, y: float, words: String, size := 18, color := TEXT) -> void:
	draw_string(font,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func strong(x: float, y: float, words: String, size := 18, color := TEXT) -> void:
	draw_string(FONT_BOLD,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func center_bold(x: float,y: float,words:String,size:int,color:=TEXT) -> void:
	strong(x-FONT_BOLD.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y,words,size,color)

func center(x: float, y: float, words: String, size: int, color := TEXT) -> void:
	txt(x - font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x / 2.0,y,words,size,color)

func button(r: Rect2, words: String, action: String, id := -1, color := GOLD, disabled := false, size := 17) -> void:
	var fill := Color("#2a3a4f") if disabled else color
	var pill := StyleBoxFlat.new()
	pill.anti_aliasing = true
	pill.bg_color = fill
	pill.set_corner_radius_all(mini(int(r.size.y/2.0),18))
	pill.border_color = fill.lightened(0.10) if disabled or color == PANEL2 else fill.lightened(0.28)
	pill.border_width_top = 1
	if not disabled:
		pill.shadow_color = Color(fill.r,fill.g,fill.b,.30) if color != PANEL2 else Color(0,0,0,.30)
		pill.shadow_size = 9
		pill.shadow_offset = Vector2(0,3)
	draw_style_box(pill,r)
	if not disabled:
		# Połysk w górnej połowie, czyli prosty gradient.
		var gloss := StyleBoxFlat.new()
		gloss.anti_aliasing = true
		gloss.bg_color = Color(1,1,1,.10)
		var radius := mini(int(r.size.y/2.0),18)
		gloss.corner_radius_top_left = radius
		gloss.corner_radius_top_right = radius
		draw_style_box(gloss,Rect2(r.position+Vector2(1,1),Vector2(r.size.x-2,r.size.y*.48)))
	center_bold(r.get_center().x,r.get_center().y + size * 0.35,words,size,MUTED if disabled else (TEXT if color == PANEL2 else DARK))
	if not disabled: hits.append([r,action,id])

func eyebrow(x: float,y: float,words: String) -> void:
	txt(x,y,words,13,MINT)

func roller(p: Vector2, color := GOLD, scale_factor := 1.0) -> void:
	draw_polyline(PackedVector2Array([p + Vector2(19,0)*scale_factor,p + Vector2(24,0)*scale_factor,p + Vector2(24,12)*scale_factor,p + Vector2(0,12)*scale_factor,p + Vector2(0,23)*scale_factor]),TEXT,3.0*scale_factor,true)
	box(Rect2(p+Vector2(-19,-7)*scale_factor,Vector2(39,14)*scale_factor),color,roundi(4*scale_factor))
	box(Rect2(p+Vector2(-4,19)*scale_factor,Vector2(8,12)*scale_factor),MINT,3)

func _draw() -> void:
	hits.clear()
	if splash_t > 0.0:
		draw_splash()
		return
	sheet_area = Rect2()
	if screen == "city":
		draw_city()
		# v0.24: komunikaty w środkowej kolumnie mapy, między przyciskami po bokach.
		var cw := map_view.size.x-136.0-72.0
		if toast_t > 0 and sheet_mode.is_empty():
			notice_box(Rect2(136,96,cw,44),toast,Color("#182735ec"),MINT)
		if branch_toast_t > 0:
			notice_box(Rect2(136,146 if toast_t > 0 and sheet_mode.is_empty() else 96,cw,44),branch_toast,Color("#153f42f5"),MINT)
		draw_coin_fx()
		draw_coach()
		return
	# v0.24: tło na cały ekran telefonu (bez szarych pasów).
	draw_rect(Rect2(-position,get_viewport_rect().size.max(SCREEN)),Color("#0e1a26"))
	draw_texture_rect(BACKDROP,Rect2(Vector2(0,-position.y),Vector2(SCREEN.x,SCREEN.y+2*position.y)),false)
	box(Rect2(24,23,49,49),Color("#345568"),14,Color("#527286"))
	roller(Vector2(47,43),GOLD,0.66)
	var brand: String = (state.company_name.to_upper() + "  ·  POZIOM %d" % state.firm_level) if has_career else "ZACZNIJ SWOJĄ FIRMĘ"
	while font.get_string_size(brand,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x > 366: brand = brand.left(brand.length()-1)
	eyebrow(84,34,brand)
	strong(84,67,"Od Wałka do Ekipy",29)
	box(Rect2(24,87,208,43),PANEL,13,Color("#3b5268"))
	box(Rect2(247,87,209,43),PANEL,13,Color("#3b5268"))
	draw_circle(Vector2(44,108),8,GOLD,true,-1,true)
	draw_arc(Vector2(44,108),5,0,TAU,24,Color("#af7146"),1.3,true)
	strong(61,115,"%d zł" % state.cash,18,GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(267,98),Vector2(277,108),Vector2(267,118),Vector2(257,108)]),MINT)
	strong(286,115,"Reputacja: %d" % state.reputation,16,MINT)
	match screen:
		"profile": draw_city_picker()
		"company_input": draw_company_input()
		"map_credits": draw_map_credits()
		"base": draw_base()
		"rank": draw_ranking()
		"tools": draw_tools()
		"play": draw_play()
		"receipt": draw_receipt()
		"shop": draw_shop()
		"reset": draw_reset()
		"region": draw_region()
		"help": draw_help()
		"about": draw_about()
	draw_notices()
	draw_coin_fx()
	draw_coach()

func draw_notices() -> void:
	# v0.24: komunikaty idą w wolne pasy nad i pod ekranem gry. Gdy pasów nie ma
	# (ekran w proporcji 480x840), trafiają na nagłówek z logo, który nie ma przycisków.
	var margin := position.y
	var main := toast if toast_t > 0 else ""
	var side := branch_toast if branch_toast_t > 0 else ""
	if main.is_empty() and side.is_empty(): return
	if margin >= 50.0:
		var hgt := minf(48.0,margin-8.0)
		if not side.is_empty(): notice_box(Rect2(22,-margin+(margin-hgt)*.5,436,hgt),side,Color("#153f42f5"),MINT)
		if not main.is_empty(): notice_box(Rect2(22,SCREEN.y+(margin-hgt)*.5,436,hgt),main,Color("#233d4f"),MINT)
		return
	var lines := main
	if not side.is_empty(): lines = side if lines.is_empty() else lines + "  ·  " + side
	notice_box(Rect2(80,18,376,60),lines,Color("#1b3346"),MINT)

func notice_box(r: Rect2, words: String, fill: Color, edge: Color) -> void:
	box(r,fill,12,edge)
	var size := 14
	var parts := wrap_words(words,r.size.x-24,size)
	if parts.size() > 2:
		size = 12
		parts = wrap_words(words,r.size.x-20,size)
	var count := mini(2,parts.size())
	var line_h := size+4.0
	var y0 := r.get_center().y-(count*line_h)/2.0+size*.85
	for i in range(count):
		center_bold(r.get_center().x,y0+i*line_h,parts[i],size)

func wrap_words(words: String, width: float, size: int) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for word in words.split(" ",false):
		var next := word if line.is_empty() else line + " " + word
		if FONT_BOLD.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x > width and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = next
	if not line.is_empty(): out.append(line)
	return out

func draw_ranking() -> void:
	var city: String = Cities.name_for(state.city_id)
	eyebrow(24,156,"RYWALIZACJA  /  " + city.to_upper())
	strong(24,191,"Reputacja firm",28)
	button(Rect2(24,210,48,42),"‹","rank_scope",-1,PANEL2,false,24)
	button(Rect2(408,210,48,42),"›","rank_scope",1,PANEL2,false,24)
	box(Rect2(80,210,320,42),Color("#203846"),12)
	center_bold(240,237,"Całe miasto" if rank_zone < 0 else state.zone_name(rank_zone),16)
	var rows: Array = state.ranking(rank_zone)
	var scope := "MIASTO" if rank_zone < 0 else "DZIELNICA"
	txt(36,276,"FIRMA",11,MUTED)
	txt(280,276,"OGÓŁEM",11,MUTED)
	txt(366,276,scope,11,MUTED)
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var step := 52.0 if rows.size() <= 3 else 32.0
		var y := 286.0+step*i
		box(Rect2(24,y,432,step-6),PANEL2 if r.player else PANEL,12 if rows.size() <= 3 else 9)
		var ty := y+(29 if rows.size() <= 3 else 19)
		strong(37,ty,"%d. %s" % [i+1,str(r.name).left(21)],15 if rows.size() <= 3 else 13,MINT if r.player else TEXT)
		center_bold(313,ty,"%d" % r.overall,15 if rows.size() <= 3 else 13,GOLD)
		center_bold(398,ty,"%d" % r.rep,16 if rows.size() <= 3 else 14,GOLD if rank_zone >= 0 and int(r.rep) >= State.DOMINANCE else MINT)
	var live: Array = state.active_campaigns(rank_zone)
	if rank_zone >= 0:
		for i in range(mini(2,live.size())):
			var c: Dictionary = live[live.size()-1-i]
			txt(28,450+i*14,"Kampania: %s · %s" % [state.campaign_label(c),"−%d REP" % int(c.loss) if int(c.loss) > 0 else "bez skutku"],11,Color("#f87171"))
	if state.away() and not state.branch:
		txt(26,486,"Rywale pojawią się po otwarciu filii.",16,MUTED)
	elif rank_zone < 0:
		txt(26,482,"Strzałkami wybierz dzielnicę, by porównać firmy.",14,MUTED)
		txt(26,508,"Od 100 REP w dzielnicy dominują prywatne polecenia.",14,MUTED)
		button(Rect2(24,532,432,46),"Kampanie lokalne","rank_scope",1,MINT,false,15)
		var all: Array = state.active_campaigns()
		eyebrow(26,604,"KAMPANIE W TOKU")
		if all.is_empty(): txt(26,628,"Teraz nikt nie prowadzi kampanii.",14,MUTED)
		for i in range(mini(6,all.size())):
			var c: Dictionary = all[all.size()-1-i]
			txt(26,628+i*19,"%s: %s · %s" % [state.zone_name(int(c.z)).left(14),state.campaign_label(c),"−%d" % int(c.loss) if int(c.loss) > 0 else "bez skutku"],12,Color("#f87171") if int(c.target) < 0 else TEXT)
	else:
		draw_campaign(rank_zone,rows)
	button(Rect2(24,741,432,51),"Wróć na mapę","city",-1,PANEL2)

func draw_campaign(z: int,rows: Array) -> void:
	var level: int = state.campaign_level
	box(Rect2(24,477,432,243),Color("#1c303f"),16)
	eyebrow(39,502,"LOKALNA PROMOCJA  /  POZIOM %d/%d" % [level,State.CAMPAIGN_MAX])
	if state.zone_open(z):
		txt(39,523,"Twoja firma: %d REP w tej dzielnicy." % state.district_rep(z),13,MUTED)
	else:
		txt(39,523,"Odblokuj dzielnicę, by prowadzić kampanię.",13,MUTED)
	if level < State.CAMPAIGN_MAX:
		var price: int = state.price(State.CAMPAIGN_UPGRADE[level+1])
		button(Rect2(39,533,402,38),"Kup poziom %d kampanii · %d zł" % [level+1,price],"upgrade_campaign",-1,GOLD,not state.can_upgrade_campaign(),14)
	if level == 0:
		txt(39,596,"Kampanie od poziomu firmy %d." % State.LV_CAMPAIGN if state.firm_level < State.LV_CAMPAIGN else "Kup poziom kampanii, by atakować rywali.",14,GOLD if state.firm_level < State.LV_CAMPAIGN else MUTED)
		txt(39,624,"Kampania może osłabić rywala tylko tutaj.",14,MUTED)
		return
	var fee: int = state.price(State.CAMPAIGN_FEE[level])
	txt(39,590,"%d zł + %d REP · %d%% szans · do −%d REP rywala" % [fee,State.CAMPAIGN_REP[level],State.CAMPAIGN_ODDS[level],State.CAMPAIGN_IMPACT[level]],14,MUTED)
	var y := 600.0
	var many := rows.size() > 3
	var n := 0
	for r in rows:
		if r.player: continue
		var id: int = r.id
		var blocked: String = state.campaign_block(z,id)
		if many:
			button(Rect2(39+(n%2)*205,600+floori(n/2.0)*40,197,36),String(r.name).left(18),"campaign",id,MINT,not blocked.is_empty(),12)
		else:
			button(Rect2(39,y,402,36),"Kampania: %s" % String(r.name),"campaign",id,MINT,not blocked.is_empty(),14)
			y += 39.0
		n += 1
	var status: String = state.campaign_block(z,0)
	if status.is_empty() or status.ends_with("0 REP.") or status.begins_with("Kampania przeciw"): status = "Naraz kilka kampanii, każda przeciw innej firmie. Koszt także przy porażce."
	txt(39,704,status,12,MUTED)


func draw_play() -> void:
	var j: Dictionary = state.details(state.job)
	eyebrow(24,156,j.client.to_upper())
	var title := String(j.name)
	strong(24,188,title,19 if title.length() > 24 else 22)
	button(Rect2(357,148,99,46),"Mapa","city",-1,PANEL2,false,15)
	box(Rect2(22,211,436,357),Color("#3e5064"),14)
	var specialty: int = state.trade_id(state.job)
	draw_worksite(specialty)
	for room in range(2): draw_room(room)
	if pos.distance_to(destination) > 12 and wanted_task == -1:
		draw_arc(destination,8,0,TAU,20,Color("#fff5ccaa"),2,true)
	if state.helper:
		var helper_busy: bool = crew_task >= 0 and not state.shared_tool_busy(working,crew_task)
		var crew_n: int = state.main_crew_size()
		person(worker,MINT,helper_busy,"P" if crew_n <= 1 else "P×%d" % crew_n)
		if helper_busy and worker.distance_to(STATIONS[int(j.tasks[crew_task][1])]) < 40: work_tool(worker,crew_task,MINT)
	person(pos,GOLD,working >= 0,"TY")
	if working >= 0: work_tool(pos,working,GOLD)
	if state.ready_to_invoice():
		txt(24,611,"Wszystkie prace zakończone",23)
		txt(24,641,"Możesz oddać gotowe prace klientowi.",17,MUTED)
		button(Rect2(24,669,432,65),"Oddaj zlecenie  /  +%d zł" % j.pay,"invoice")
	else:
		if state.handoff_possible():
			button(Rect2(24,786,432,38),"Oddaj pracę ekipie i wróć na mapę","handoff",-1,MINT,false,15)
		var hint := "Dotknij zadania, by zacząć, lub podłogi, by iść."
		if state.helper:
			hint = "„Zleć”: ekipa sama. „Pomóż”: razem z Tobą."
			if state.main_crew_size() > 1: hint = "Ekipa %d os. ×%.2f · „Zleć”: sama, „Pomóż”: z Tobą." % [state.main_crew_size(),state.crew_size_factor()]
		txt(24,591,hint,15,MUTED)
		var dense: bool = state.progress.size() > 4
		var stride := 31 if dense else 46
		for i in range(state.progress.size()):
			var r := Rect2(24,600 + stride*i,432,stride-2)
			var percent := floori(state.progress[i]*100)
			var doing: bool = working == i or wanted_task == i
			var status := str(percent)+"%"
			if doing: status = "TY · " + status
			if crew_task == i: status = ("TY + P · " if doing else "P · ") + str(percent)+"%"
			if percent == 100: status = "GOTOWE"
			var busy: bool = crew_task == i and state.shared_tool_busy(working,i)
			if busy: status = "P: CZEKA"
			var can_start: bool = state.available(i)
			var ink := MINT if crew_task == i or percent == 100 else GOLD
			box(r,PANEL,9)
			if can_start: hits.append([r,"task",i])
			var caption := String(j.tasks[i][0])
			var room := int(j.tasks[i][1])
			if dense and room < j.rooms.size(): caption = "%s: %s" % [j.rooms[room],caption]
			var reserve := (220 if dense else 290)
			# Keep labels clear of the status and helper controls on phones.
			while caption.length() > 2 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12 if dense else 16).x > reserve:
				caption = caption.left(caption.length()-2).strip_edges()+"…"
			txt(38,r.position.y+(19 if dense else 17),caption,12 if dense else 16,TEXT if can_start else MUTED)
			if not dense:
				var label_room := String(j.rooms[room]) if room < j.rooms.size() else ""
				txt(38,r.position.y+34,label_room,12,MUTED)
				box(Rect2(142,r.position.y+28,62,6),Color("#354d47"),3)
				if percent > 0: box(Rect2(142,r.position.y+28,62*state.progress[i],6),ink,3)
			txt(265 if dense else 217,r.position.y+(19 if dense else 34),status,11 if dense else 13,ink)
			# v0.31: „Pomóż” jest dostępne też zanim zaczniesz zadanie (idziesz tam
			# i robicie razem), także przy malowaniu.
			var join: bool = can_start and crew_task != i and not doing and state.can_team_up(i)
			if can_start and join and state.crew_can_do(i) and not dense:
				button(Rect2(293,r.position.y+2,74,r.size.y-4),"Zleć","assign",i,MINT,false,14)
				button(Rect2(373,r.position.y+2,74,r.size.y-4),"Pomóż","help",i,MINT,false,14)
			elif can_start and (crew_task == i or state.crew_can_do(i) or (doing and state.can_team_up(i))):
				var action := "Wstrzymaj" if crew_task == i else ("Pomóż" if doing and state.can_team_up(i) else "Zleć")
				button(Rect2(349,r.position.y+2,98,r.size.y-4),action,"assign",i,MINT,false,12 if dense else 14)
			elif join:
				button(Rect2(349,r.position.y+2,98,r.size.y-4),"Pomóż","help",i,MINT,false,12 if dense else 14)

# Visual progress tracks the actual operation, not a generic average for its room.
func work_phase(caption: String) -> String:
	var name := caption.to_lower()
	if "pomal" in name: return "paint"
	if "wymuruj" in name: return "masonry"
	if "tynk" in name or "gład" in name or "ścian" in name: return "plaster"
	if "zabezpiecz" in name: return "cover"
	if "zerwij" in name: return "strip"
	if "panel" in name: return "planks"
	if "listw" in name: return "trim"
	if "płyt" in name: return "tiles"
	if "fug" in name: return "grout"
	if "podłoże" in name: return "level"
	if "zdejmij" in name: return "tear_roof"
	if "membran" in name: return "membrane"
	if "pokrycie" in name: return "shingles"
	if "blach" in name: return "flashing"
	if "fundament" in name: return "pour"
	if "konstrukcję" in name: return "frames"
	return "close"

func site_polygon(points: Array, fill: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),fill)

func site_phase(phases: Dictionary,key: String) -> float:
	return float(phases.get(key,0.0))

func work_room_type(job: Dictionary, room: int, fallback: int) -> int:
	var types: Array = job.get("room_trades",[])
	return int(types[room]) if room < types.size() else fallback

func draw_worksite(specialty: int) -> void:
	var j: Dictionary = state.details(state.job)
	box(Rect2(24,213,432,352),Color("#142630"),11)
	for room in range(2):
		var y := 260.0+166.0*room
		var phases := {}
		for k in range(state.progress.size()):
			if int(j.tasks[k][1]) == room:
				var phase := work_phase(String(j.tasks[k][0]))
				phases[phase] = maxf(float(phases.get(phase,0.0)),state.progress[k])
		if phases.is_empty():
			box(Rect2(41,y,398,117),Color("#1c3039"),11)
			var before: Array = j.get("rooms",[])
			if room < before.size(): center(240,y+62,"Tu nie ma osobnego etapu prac",14,MUTED)
			continue
		var kind := work_room_type(j, room, specialty) if not state.legacy_active else specialty
		draw_site_room(room,y,kind,phases,String(j.rooms[room]) if room < j.rooms.size() else "")

func draw_site_room(room: int, y: float, kind: int, phases: Dictionary, label: String) -> void:
	var wall := Color("#d3c8ae")
	var used_floor := Color("#a08069")
	var accent := Color("#55988e") if room == 0 else Color("#7299ba")
	var wet := kind == 2 or "Łazienka" in label
	var kitchen := "Kuchnia" in label
	if wet:
		wall = Color("#b5c7c9")
		used_floor = Color("#829092")
	elif kitchen:
		accent = Color("#799c70")
	var l := 76.0
	var r := 395.0
	var top := y+4.0
	var seam := y+51.0
	var end := y+123.0
	# Open cutaway with textured surfaces and sunlight, drawn behind the hit targets.
	site_polygon([Vector2(70,seam),Vector2(400,seam),Vector2(439,end+6),Vector2(48,end+12)],Color("#0c171c"))
	site_polygon([Vector2(l,seam),Vector2(r,seam),Vector2(423,end),Vector2(51,end)],used_floor)
	site_polygon([Vector2(51,end),Vector2(423,end),Vector2(423,end+6),Vector2(51,end+6)],Color("#604d43"))
	if kind < 3:
		draw_rect(Rect2(l,top,319,seam-top),wall)
		draw_rect(Rect2(l,top,319,3),wall.lightened(.35))
		site_polygon([Vector2(l,top),Vector2(60,top+15),Vector2(51,end),Vector2(l,seam)],wall.darkened(.29))
		site_polygon([Vector2(r,top),Vector2(411,top+15),Vector2(423,end),Vector2(r,seam)],wall.darkened(.19))
		for row in range(6):
			var sy := seam+row*11.8
			var edge := (sy-seam)/(end-seam)
			var a := lerpf(l,51.0,edge)
			var b := lerpf(r,423.0,edge)
			draw_line(Vector2(a,sy),Vector2(b,sy),used_floor.darkened(.22),1)
			for k in range(8):
				var x := lerpf(a+2,b-2,(k+(0.76 if row%2==0 else .30))/8.0)
				draw_line(Vector2(x,sy+1),Vector2(x-1+(x-235)/60,sy+10),used_floor.lightened(.14),1)
		for n in range(17):
			var x := l+6+float((n*53+13*room)%301)
			var cy := top+8+float((n*31)%35)
			draw_line(Vector2(x,cy),Vector2(x+float(n%4)+1,cy+3),wall.darkened(.16),1)
		var repair := site_phase(phases,"plaster")
		var paint := site_phase(phases,"paint")
		# Strokes start visibly at the working end of the wall and merge into a finished coat.
		for phase in [[repair,Color("#e2ded1")],[paint,accent]]:
			var p := float(phase[0])
			for i in range(18):
				var fill := clampf(p*18-i,0,1)
				if fill <= .001: continue
				var x := r-(i+1)*319.0/18
				draw_rect(Rect2(x+319.0/18*(1-fill),top+3,319.0/18*fill,seam-top-3),phase[1])
		draw_rect(Rect2(l,seam-2,319,2),Color("#ece2ca"))
		# Window and sunbeam. Light stays translucent over old or new surfaces.
		site_polygon([Vector2(135,seam),Vector2(174,seam),Vector2(224,end),Vector2(153,end)],Color("#fff6c322"))
		box(Rect2(130,top+9,48,29),Color("#5e5147"),3)
		draw_rect(Rect2(133,top+11,42,24),Color("#a1c9d5"))
		site_polygon([Vector2(134,top+12),Vector2(168,top+12),Vector2(151,top+34),Vector2(134,top+34)],Color("#d7eef1"))
		draw_line(Vector2(154,top+11),Vector2(154,top+36),Color("#fff3da"),2)
		draw_line(Vector2(133,top+24),Vector2(175,top+24),Color("#fff3da"),1.5)
		draw_rect(Rect2(127,top+37,54,3),Color("#f7e4c4"))
	elif kind == 3:
		site_polygon([Vector2(64,seam),Vector2(100,top),Vector2(375,top),Vector2(411,seam),
			Vector2(431,end),Vector2(49,end)],Color("#43454a"))
		draw_line(Vector2(100,top),Vector2(375,top),Color("#d59880"),4,true)
	else:
		site_polygon([Vector2(76,seam-31),Vector2(384,seam-31),Vector2(421,end),Vector2(51,end)],Color("#725847"))
		for i in range(30):
			var mark := Vector2(82+(i*53)%312,seam-22+(i*23)%84)
			draw_line(mark,mark+Vector2(3+i%5,1),Color("#a6845c"),1)
	var protect := site_phase(phases,"cover")
	if protect > 0 and site_phase(phases,"paint") < .995:
		var width := 203.0*protect
		site_polygon([Vector2(331-width*.82,seam+10),Vector2(331,seam+10),Vector2(347,end-7),Vector2(347-width,end-7)],Color("#dcdacfbe"))
		draw_line(Vector2(347-width,end-7),Vector2(347,end-7),Color("#f2c46e"),2)
	if kind in [1,2,3]:
		draw_site_surfaces(y,kind,phases)
	if kind == 4:
		draw_site_structure(y,phases)
	if kitchen and kind < 3:
		box(Rect2(80,seam-9,43,24),Color("#5a6963"),3)
		box(Rect2(78,seam-12,47,9),Color("#d5dbc9"),3)
		draw_line(Vector2(94,seam+3),Vector2(109,seam+3),Color("#d9e3ca"),2)
	elif wet and kind < 3:
		box(Rect2(80,seam-8,43,24),Color("#70858a"),6)
		box(Rect2(80,seam-11,43,20),Color("#eaf3eb"),7)
		box(Rect2(86,seam-7,31,11),Color("#a4c7cc"),5)
	else:
		draw_site_supply(Vector2(78,end-11),kind)
	draw_site_supply(Vector2(346,end-15),kind)

func draw_site_surfaces(y: float, kind: int, phases: Dictionary) -> void:
	var tear := site_phase(phases,"tear_roof") if kind == 3 else site_phase(phases,"strip")
	var prep := site_phase(phases,"membrane") if kind == 3 else site_phase(phases,"level")
	var finish := site_phase(phases,["","planks","tiles","shingles"][kind])
	var trim := site_phase(phases,["","trim","grout","flashing"][kind])
	var rows := 7 if kind != 2 else 4
	var max_top := y+12 if kind == 3 else y+54
	var bottom := y+121.0
	var depth := (bottom-max_top)/rows
	for row in range(rows):
		var a := max_top+row*depth
		var b := a+depth-.8
		var cols := 6 if kind == 1 else (10 if kind == 2 else 13)
		var left := lerpf(82 if kind == 3 else 78,54.0,float(row)/rows)
		var right := lerpf(387,416.0,float(row)/rows)
		var span := (right-left)/cols
		var stagger := span*.40 if row%2 and kind!=2 else 0.0
		for i in range(cols+1):
			var shift := 2.0 if kind == 3 else 1.0
			var x := maxf(left,left+i*span-stagger)
			var edge := minf(right,left+(i+1)*span-stagger-.8)
			if edge <= x: continue
			var at := (row*cols+minf(i,cols-.1))/(rows*cols)
			var col := Color("#88765e") if kind == 1 else (Color("#969f97") if kind == 2 else Color("#725753"))
			if at < tear: col = Color("#a7a69a") if kind != 3 else Color("#b08c6b")
			if at < prep: col = Color("#b6b4a5") if kind != 3 else Color("#596c78")
			if at < finish:
				col = Color("#ca9c64") if kind == 1 else (Color("#b2d3d0") if kind == 2 else Color("#a95743"))
			col = col.lightened(float((row*11+3*i)%9-4)*.025)
			site_polygon([Vector2(x,a),Vector2(edge,a),Vector2(edge+shift,b),Vector2(x-shift,b)],col)
			if kind!=2:
				draw_line(Vector2(x+1,a+depth*.65),Vector2(edge-1,a+depth*.66),col.darkened(.23),.7,true)
			if kind==2 and at<trim and at<finish:
				draw_line(Vector2(x,b),Vector2(edge,b),Color("#e2e8de"),1.6,true)
		if kind == 3 and float(row)/rows < prep and float(row)/rows >= finish:
			draw_line(Vector2(left,a+1),Vector2(right,a+1),Color("#cba176"),2,true)
	if trim > 0 and kind != 2:
		var end_x := lerpf(78,385,trim)
		draw_line(Vector2(78,max_top),Vector2(end_x,max_top),Color("#dddfd0"),3.2,true)

func draw_site_structure(y: float, phases: Dictionary) -> void:
	var pour := site_phase(phases,"pour")
	var bricks := site_phase(phases,"masonry")
	var frame := site_phase(phases,"frames")
	var close := site_phase(phases,"close")
	var a := Vector2(104,y+50)
	var b := Vector2(364,y+50)
	var c := Vector2(390,y+109)
	var d := Vector2(83,y+109)
	draw_polyline(PackedVector2Array([a,b,c,d,a]),Color("#dfbd83"),2,true)
	if pour > 0:
		site_polygon([a,a.lerp(b,pour),d.lerp(c,pour),d],Color("#a4a9a0"))
	if bricks > 0:
		for row in range(5):
			for i in range(14):
				if float(row*14+i)/70 >= bricks: continue
				var pt := a+Vector2(i*18+float(row%2)*4,-row*6)
				draw_rect(Rect2(pt,Vector2(17,5.6)),Color("#c88e6c").lightened(float(i%4)*.03))
	if frame > 0:
		for i in range(10):
			if float(i)/10 >= frame: continue
			var x := 99.0+i*30
			draw_polyline(PackedVector2Array([Vector2(x,y+97),Vector2(x,y+61),Vector2(x+7,y+24),Vector2(x+13,y+54)]),Color("#d7aa76"),3,true)
	if close > 0:
		var ridge := Vector2(98,y+19)
		site_polygon([ridge,ridge+Vector2(275*close,0),Vector2(110+275*close,y+65),Vector2(110,y+65)],Color("#985243"))

func draw_site_supply(at: Vector2,kind: int) -> void:
	draw_circle(at+Vector2(4,4),9,Color("#17282455"),true,-1,true)
	if kind == 0:
		box(Rect2(at+Vector2(-6,-8),Vector2(12,13)),Color("#c0d0c8"),3)
		draw_circle(at+Vector2(0,-7),6,Color("#4e8d85"),true,-1,true)
		draw_arc(at+Vector2(0,-5),6,-3.0,.1,12,Color("#f1e7ce"),1,true)
		box(Rect2(at+Vector2(9,-3),Vector2(13,10)),Color("#e1b682"),2)
	else:
		for i in range(3):
			var p := at+Vector2(-8,-i*3)
			site_polygon([p,p+Vector2(15,-3),p+Vector2(22,0),p+Vector2(7,4)],
				[Color("#d1a26e"),Color("#acc5ba"),Color("#ba7b68"),Color("#a18c75")][kind-1].lightened(.05*i))

func work_tool(v: Vector2, i: int, color: Color) -> void:
	if i < 0 or i >= state.progress.size(): return
	var phase := work_phase(String(state.details(state.job).tasks[i][0]))
	var beat := sin(elapsed*13.0)
	var a := v+Vector2(14+beat*3,-3+beat*3)
	var b := a+Vector2(11,-11 if phase in ["paint","plaster"] else -2)
	draw_line(v+Vector2(8,3),a,Color("#deb495"),4,true)
	draw_line(a,b,Color("#d2b07f"),2.5,true)
	match phase:
		"paint":
			draw_line(b-Vector2(5,3),b+Vector2(8,-3),Color("#73c3b4"),6,true)
			draw_line(b-Vector2(5,1),b+Vector2(8,-1),Color("#c3ede0"),1,true)
		"plaster","level","grout","masonry":
			site_polygon([b-Vector2(8,-4),b+Vector2(8,-3),b+Vector2(3,5)],Color("#e1e4dc"))
		"planks","strip","trim","tiles":
			box(Rect2(b-Vector2(7,6),Vector2(15,9)),color.darkened(.35),3)
			draw_circle(b+Vector2(5,2),5,Color("#d9e6de"),true,-1,true)
			draw_line(b+Vector2(3,5),b+Vector2(8,-2),Color("#627877"),1,true)
		"shingles","tear_roof","membrane","flashing","frames","close":
			draw_line(b+Vector2(-4,-5),b+Vector2(6,-2),Color("#aebdbc"),5,true)
		_:
			site_polygon([b+Vector2(-6,-5),b+Vector2(7,-3),b+Vector2(5,4),b+Vector2(-3,6)],Color("#b7c8c0"))
	if phase in ["plaster","strip","planks","tiles","tear_roof","masonry","frames"]:
		for n in range(3):
			var t := fposmod(elapsed*2.7+n*.34,1.0)
			var p := b+Vector2(3+17*t,-2-10*sin(t*PI)+8*t+(n%2)*4)
			draw_circle(p,1.4,Color(.94,.82,.67,.67*(1-t)),true,-1,true)

func draw_room(room: int) -> void:
	var labels := [["SALON","SYPIALNIA"],["PANELE","LISTWY"],["POSADZKA","FUGOWANIE"],["POŁAĆ A","POŁAĆ B"],["FUNDAMENT","STAN SUROWY"]]
	var label: String = labels[state.trade_id(state.job)][room]
	if state.job == 3: label = "SALA" if room == 0 else "ZAPLECZE"
	var named: Array = state.details(state.job).get("rooms",[])
	if room < named.size(): label = String(named[room]).to_upper()
	elif not named.is_empty(): label = "POZA ZLECENIEM"
	var label_y := 229.0 if room == 0 else 396.0
	box(Rect2(44,label_y,174,28),Color("#1b2b3be8"),9)
	strong(56,label_y+18,label,12)
	var t := task_for(room)
	if t >= 0:
		var loc: Vector2 = STATIONS[room]
		var tint := MINT if crew_task == t else GOLD
		if t != working and t != crew_task:
			draw_circle(loc+Vector2(0,3),19,Color("#12202e70"),true,-1,true)
			draw_circle(loc,17,Color("#26364a"),true,-1,true)
			draw_arc(loc,17,0,TAU,32,tint,1.7,true)
			var tool: int = state.task_tool(t)
			if tool <= 0: roller(loc+Vector2(0,-5),tint,0.48)
			else: center_bold(loc.x,loc.y+6,["","D","G","P","D","B","B","P"][clampi(tool,0,7)],15,tint)
		hits.append([Rect2(loc-Vector2(28,28),Vector2(56,56)),"task",t])

func person(v: Vector2,color: Color,busy: bool,label: String) -> void:
	var b := sin(elapsed*17)*1.7 if busy else 0.0
	var a := v+Vector2(0,b)
	var shadow := Color("#10223066")
	draw_set_transform(v+Vector2(2,11),0,Vector2(1.25,.55))
	draw_circle(Vector2.ZERO,14,shadow,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	box(Rect2(a+Vector2(-10,5),Vector2(8,10)),Color("#243141"),4)
	box(Rect2(a+Vector2(2,5),Vector2(8,10)),Color("#243141"),4)
	box(Rect2(a+Vector2(-13,-5),Vector2(26,16)),color.darkened(.19),8)
	draw_circle(a+Vector2(-11,4),4,Color("#edb795"),true,-1,true)
	draw_circle(a+Vector2(11,4),4,Color("#edb795"),true,-1,true)
	draw_circle(a+Vector2(0,-7),9,Color("#f0b996"),true,-1,true)
	draw_circle(a+Vector2(0,-9),10,color,true,-1,true)
	draw_arc(a+Vector2(0,-9),7,3.25,5.45,16,color.lightened(.45),2,true)
	box(Rect2(a+Vector2(-11,-4),Vector2(22,4)),color.darkened(.10),2)
	box(Rect2(v+Vector2(-15,19),Vector2(30,17)),Color("#19293c"),6)
	center_bold(v.x,v.y+31,label,10,color)

func draw_receipt() -> void:
	box(Rect2(24,161,432,360),PANEL,19,MINT)
	eyebrow(45,199,"PROTOKÓŁ ODBIORU")
	strong(45,246,"Robota przyjęta.",31)
	txt(45,285,finished_name,21,MUTED)
	txt(45,350,"+%d zł" % payout,42,GOLD)
	var net: int = payout-state.last_material-state.last_travel
	var travel := "  ·  Dojazd: %d zł" % state.last_travel if state.last_travel > 0 else ""
	txt(45,384,"Materiały: %d zł%s" % [state.last_material,travel],16,MUTED)
	strong(45,412,"Zarobek po kosztach: %d zł" % net,16,MINT)
	if state.last_rating > 0:
		draw_stars(318,318,state.last_rating,18)
		txt(318,348,"Ocena klienta",12,MUTED)
	button(Rect2(45,439,390,55),"Wróć na mapę","city")
	if state.is_referral(receipt_referral):
		box(Rect2(24,544,432,156),PANEL,18,Color("#d5b9ff"))
		eyebrow(44,576,"NOWE POLECENIE")
		txt(44,607,"Klient polecił Cię komuś z okolicy.",17,TEXT)
		button(Rect2(44,630,392,46),"Pokaż na mapie","receipt_referral",receipt_referral,Color("#d5b9ff"))

func draw_map_credits() -> void:
	var info: Dictionary = Cities.PLAYABLE[state.city_id]
	eyebrow(24,157,"DANE MAPY  /  " + String(info.name).to_upper())
	strong(24,198,"Źródło mapy",30)
	box(Rect2(24,219,432,275),PANEL,16)
	strong(44,258,"BDOT10k · GUGiK",24)
	txt(44,291,"Główny Urząd Geodezji i Kartografii",17,MUTED)
	txt(44,320,"TERYT: " + String(info.teryt),16,MUTED)
	txt(44,348,"Data eksportu warstw GPKG: " + String(info.export),16,MUTED)
	txt(44,376,"Dane pobrano: " + String(info.get("downloaded","30.11.2026")),16,MUTED)
	txt(44,410,"Fragment mapy przycięto i wystylizowano.",16,MUTED)
	txt(44,450,"Strefy i zlecenia nie są urzędowymi danymi.",15,MUTED)
	button(Rect2(24,515,432,49),"Wróć na mapę","city",-1,MINT)

func draw_city_picker() -> void:
	eyebrow(24,161,"KARIERA  /  WYBÓR MIASTA")
	strong(24,201,"Gdzie zaczynamy?",32)
	txt(24,233,"Każde miasto ma własny zapis i własną firmę.",16,MUTED)
	center(240,828,"Wosprout Games",12,MUTED)
	var first := picker_page*CITY_PAGE_SIZE
	var pages := ceili(float(Cities.PLAYABLE.size())/CITY_PAGE_SIZE)
	for id in range(first,mini(first+CITY_PAGE_SIZE,Cities.PLAYABLE.size())):
		var top := 248.0+(id-first)*61.0
		box(Rect2(24,top,432,56),PANEL,15,Color("#42566b"))
		strong(40,top+25,Cities.name_for(id),18)
		if careers.has(id): txt(40,top+45,careers[id],12,MINT)
		else: txt(40,top+45,"%s · %d dzielnic" % [Cities.size_label(id),Cities.PLAYABLE[id].zones.size()],12,MUTED)
		button(Rect2(330,top+9,113,38),"Wznów" if careers.has(id) else "Wybierz","pick_city",id,MINT,false,14)
	box(Rect2(24,556,432,64),PANEL,16)
	eyebrow(42,580,"WOJEWÓDZTWO ZACHODNIOPOMORSKIE  /  %d MIAST" % Cities.PLAYABLE.size())
	txt(42,605,"Do innych miast pojedziesz w grze: Baza → Region.",13,MUTED)
	if pages > 1:
		button(Rect2(24,628,128,42),"Poprzednia","city_page",-1,PANEL2,picker_page == 0,14)
		button(Rect2(328,628,128,42),"Następna","city_page",1,PANEL2,picker_page >= pages-1,14)
		center(240,655,"%d / %d" % [picker_page+1,pages],15,MUTED)
	if has_career: button(Rect2(24,688,432,49),"Wróć do obecnej firmy","profile_back",-1,PANEL2)

func draw_company_input() -> void:
	var city: String = Cities.name_for(selected_city)
	eyebrow(24,155,city.to_upper())
	strong(24,197,"Jak się nazywa firma?" if company_mode != "rename" else "Zmień nazwę firmy",28)
	box(Rect2(24,219,432,201),PANEL,17)
	eyebrow(44,242,"NAZWA FIRMY  /  DO 28 ZNAKÓW")
	button(Rect2(44,330,392,54),"Zapisz nazwę" if company_mode == "rename" else "Rozpocznij w mieście","save_company",-1,GOLD,Cities.clean_name(company_edit.text).is_empty(),17)
	button(Rect2(24,442,432,48),"Wróć","company_back",-1,PANEL2)
	if company_mode == "reset": txt(24,524,"Nowa firma zastąpi dotychczasowy zapis w tym mieście.",14,MUTED)
	else: txt(24,524,"Nazwę możesz później zmienić w ustawieniach.",14,MUTED)

func draw_shop() -> void:
	box(Rect2(24,161,432,437),PANEL,19)
	eyebrow(44,197,"USTAWIENIA")
	strong(44,236,"Opcje",32)
	button(Rect2(44,263,392,49),"Pomoc: jak grać","help_open",-1,GOLD)
	button(Rect2(44,324,392,49),"Wybierz miasto lub wznów inną firmę","profile",-1,MINT)
	button(Rect2(44,385,392,49),"Zmień nazwę firmy","rename",-1,PANEL2)
	button(Rect2(44,446,392,49),"O grze i kontakt","about",-1,PANEL2)
	button(Rect2(44,507,392,49),"Wróć na mapę","cancel",-1,PANEL2)
	button(Rect2(24,623,432,50),"Zacznij od nowa w tym mieście","reset_prompt",-1,PANEL2)
	center(240,710,"© Wosprout Games · %s" % BRAND_EMAIL,13,MUTED)

func draw_reset() -> void:
	box(Rect2(24,161,432,319),PANEL,19)
	eyebrow(44,197,"NOWA GRA")
	strong(44,245,"Zacząć od zera?",27)
	txt(44,289,"Nowy zapis zastąpi firmę tylko w tym mieście.",17,MUTED)
	button(Rect2(44,323,392,50),"Tak, zacznij od nowa","reset_game")
	button(Rect2(44,398,392,50),"Wróć bez zmian","cancel",-1,PANEL2)

func lot_world(id: int) -> Vector2:
	if id < State.LOT_START: return state.layout.LEGACY_PINS[id]
	var l: Dictionary = state.layout.LOTS[state.lot_id(id)]
	return Vector2(l.x,l.y)

func draw_city() -> void:
	var w := map_view.size.x
	var h := map_view.size.y
	draw_rect(map_view,Color("#213747"))
	var origin := project_map(Vector2.ZERO)
	var dst := map_view.intersection(Rect2(origin,WORLD*zoom))
	if dst.has_area() and map_art != null:
		var ratio := map_art.get_size()/WORLD
		draw_texture_rect_region(map_art,dst,Rect2((dst.position-origin)/zoom*ratio,dst.size/zoom*ratio))
	draw_zone_boundaries()
	draw_traffic()
	draw_map_work()
	pin_bounds.clear()
	pin_bounds.append(Rect2(0,0,w,83))
	pin_bounds.append(Rect2(0,h-100,w,100))
	pin_bounds.append(Rect2(w-68,89,68,166))
	for item in state.layout.MAP_LABELS:
		if zoom >= float(item[2]): map_label(item[1],item[0])
	var board: Array[int] = state.offers()
	var nearby: int = state.referral_id()
	var boss_view: bool = state.boss_here()
	if boss_view:
		# Tryb prezesa: zamiast pojedynczych zleceń całe dzielnice i ich liderzy.
		board = []
		nearby = -1
		for z in range(state.zone_count()):
			var lead: Array = state.district_top(z)
			var who: String = "Ty" if int(lead[0]) < 0 else state.firm_name(int(lead[0])).get_slice(" ",0).left(10)
			draw_pin(project_map(state.layout.ZONE_POINTS[z]),"%s · %s %d" % [state.zone_name(z).left(14),who,int(lead[1])],leader_tint(int(lead[0])),ZONE_LOCK+z,not state.zone_open(z),true)
	if state.valid_job(focus) and (focus in board or (state.active and state.job == focus)): draw_lot(focus)
	if nearby >= 0 and nearby != focus: draw_lot(nearby)
	for i in board:
		if i != focus and i != nearby: draw_lot(i)
	if state.active and state.job != focus and not boss_view: draw_lot(state.job)
	var side_n := 2
	for crew in state.side_crews_here():
		var before_hits := hits.size()
		draw_pin(project_map(lot_world(int(crew.id))),"EKIPA %d · %ds" % [side_n,ceili(maxf(0,float(crew.until)-state.market_time))],MINT,-91,false,true)
		hits.resize(before_hits)
		side_n += 1
	for taken in state.rival_taken:
		if not state.valid_job(int(taken.id)): continue
		var before := hits.size()
		var who: String = state.firm_name(int(taken.by)).get_slice(" ",0).left(12)
		draw_pin(project_map(lot_world(int(taken.id))),"Zabrał: "+who,Color("#f0a99b"),-90,true,true)
		hits.resize(before)
	for z in range(state.zone_count()):
		var tag: String = state.zone_name(z)
		if boss_view: break
		if zoom < .64 or z == 0: draw_pin(project_map(state.layout.ZONE_POINTS[z]),tag,MUTED,ZONE_LOCK+z,not state.zone_open(z),true)
	if zoom >= .64:
		if not state.away() or state.branch:
			draw_pin(project_map(state.layout.BASE_PT),"Filia" if state.away() else "Baza",MINT,BASE_ID,false,true)
		draw_pin(project_map(state.layout.SHOP_PT),"Sklep",Color("#b4d9f7"),SHOP_ID,false,true)
	draw_map_hud(w,h,board.size())
	if not sheet_mode.is_empty(): draw_sheet(w,h,board)

func draw_map_hud(w: float,h: float, count: int) -> void:
	box(Rect2(16,17,w-32,57),Color("#111d2ded"),17,Color("#315065"))
	box(Rect2(25,27,36,36),Color("#365c68"),11)
	roller(Vector2(43,42),GOLD,.45)
	strong(72,45,Cities.name_for(state.city_id),21)
	var brand: String = state.company_name
	while font.get_string_size(brand,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x > w-241: brand = brand.left(brand.length()-1)
	txt(73,62,brand,12,MUTED)
	var money := "%d zł" % state.cash
	var mlen := FONT_BOLD.get_string_size(money,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	strong(w-30-mlen,41,money,16,GOLD)
	var rep := "%d REP" % state.reputation
	var rlen := FONT_BOLD.get_string_size(rep,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	strong(w-30-rlen,60,rep,12,MINT)
	var overview_label := "Całość" if not overview_mode else "Wróć"
	button(Rect2(w-64,96,48,48),overview_label,"overview",-1,PANEL2,false,12)
	button(Rect2(w-64,150,48,48),"+","zoom",1,PANEL2,false,24)
	button(Rect2(w-64,204,48,48),"−","zoom",-1,PANEL2,false,24)
	button(Rect2(18,96,92,42),"Ranking","rank",-1,PANEL2,false,14)
	if state.branch:
		var bases: Array = state.other_bases()
		for bi in range(bases.size()):
			var other: int = bases[bi]
			var remote_seconds: int = state.branch_crew_seconds(other)
			var other_label := Cities.name_for(other)
			var oy := 145.0+bi*68.0
			var r := Rect2(18,oy,111,40)
			button(r,other_label,"visit",other,MINT,not state.can_visit(other),14)
			if remote_seconds > 0:
				box(Rect2(18,oy+43,111,20),Color("#142b36eb"),7)
				center_bold(73.5,oy+57,"PRACUJE · %d s" % remote_seconds,9,MINT)
	box(Rect2(16,h-91,w-32,74),Color("#111d2ded"),24,Color("#315065"))
	var segment := (w-48)/4.0
	var names := ["Baza","Oferty","Sklep","Opcje"]
	var actions := ["base","board","tools","shop"]
	if state.boss_here():
		names[1] = "Dzielnice"
		actions[1] = "boss_list"
		count = 0
	for i in range(4):
		var r := Rect2(24+segment*i,h-85,segment,62)
		var chosen: bool = i == 1 and not sheet_mode.is_empty()
		if chosen: box(r.grow(-3),Color("#2f4e5b"),17)
		var mid := r.get_center().x
		nav_icon(Vector2(mid,h-62),i,MINT if i == 1 else MUTED)
		center_bold(mid,h-34,names[i],13,MINT if i == 1 else TEXT)
		hits.append([r,actions[i],-1])
		if i == 1 and count > 0:
			draw_circle(Vector2(mid+17,h-69),9,GOLD,true,-1,true)
			center_bold(mid+17,h-66,str(count),9,DARK)
	var cr := Rect2(18,h-119,112,22)
	box(cr,Color("#172737ce"),8)
	center_bold(74,h-105,"BDOT10k · GUGiK",9,MUTED)
	hits.append([cr,"map_credits",-1])
	if state.active:
		if state.crew_until >= 0:
			button(Rect2(w-175,h-126,157,28),"Ekipa pracuje · %ds" % ceili(maxf(0,state.crew_until-state.market_time)),"resume",-1,MINT,true,12)
		else:
			button(Rect2(w-157,h-126,139,28),"Wróć do pracy","resume",-1,MINT,false,12)
	var side_n: int = state.side_crews_here().size()
	if side_n > 0:
		var total: int = side_n+int(state.active)
		var label := "W toku: %d %s" % [total,"robota" if total == 1 else ("roboty" if total < 5 else "robót")]
		box(Rect2(w-175,h-158 if state.active else h-126,157,26),Color("#153f42f0"),9,MINT)
		center_bold(w-96.5,(h-158 if state.active else h-126)+18,label,11,MINT)

func nav_icon(p: Vector2,index: int,c: Color) -> void:
	match index:
		0:
			draw_polyline(PackedVector2Array([p+Vector2(-11,-1),p+Vector2(0,-10),p+Vector2(11,-1)]),c,2,true)
			draw_rect(Rect2(p+Vector2(-7,-1),Vector2(14,10)),c,false,2)
		1:
			draw_rect(Rect2(p+Vector2(-8,-10),Vector2(16,20)),c,false,2)
			for i in range(3): draw_line(p+Vector2(-4,-5+i*5),p+Vector2(4,-5+i*5),c,2,true)
		2:
			draw_rect(Rect2(p+Vector2(-10,-5),Vector2(20,13)),c,false,2)
			draw_rect(Rect2(p+Vector2(-4,-9),Vector2(8,4)),c,false,2)
		3:
			for i in [-7,0,7]: draw_circle(p+Vector2(i,0),2,c,true,-1,true)

func draw_sheet(w: float,h: float,board: Array[int]) -> void:
	var shown := board.duplicate()
	if state.active: shown.push_front(state.job)
	var pane_w := minf(w-24,520)
	var pane_x := (w-pane_w)*.5
	var drawer_h := 286.0
	var valid_detail: bool = sheet_mode == "detail" and state.valid_job(focus)
	var active_quote: bool = valid_detail and state.active and state.job == focus
	var seconds: int = state.left(focus) if valid_detail and not active_quote and offer_sheet_is_current(focus) else 0
	var showing_referral: bool = valid_detail and (seconds > 0 or active_quote) and state.details(focus).has("referral_from")
	var requirements: Array[String] = []
	var payable := 0
	var material_cost := 0
	var travel_cost := 0
	var shortfall := 0
	var needs_tools := false
	if active_quote:
		payable = state.material_paid
		travel_cost = state.travel_paid
		material_cost = maxi(0,payable-travel_cost)
	elif seconds > 0:
		payable = state.materials(focus)
		material_cost = state.material_quote(focus)
		travel_cost = state.travel_fee(focus)
		shortfall = maxi(0,payable-state.cash)
		requirements = state.non_cash_requirements(focus)
		for tool_id in state.job_tools(focus):
			if tool_id not in state.gear:
				needs_tools = true
				break
		drawer_h = 324.0 + (23.0 if showing_referral else 0.0)
		if (requirements.is_empty() and shortfall == 0) or state.active: drawer_h += 25.0
		drawer_h += 23.0 if shortfall > 0 else 0.0
		if not requirements.is_empty():
			drawer_h += 21.0 + mini(5,requirements.size())*21.0
		if not showing_referral and (not state.away() or state.branch) and state.side_slots(state.staffed()) > 0: drawer_h += 74.0
	elif sheet_mode == "districts":
		drawer_h = 120+state.zone_count()*30.0
	elif state.boss_here() and focus >= ZONE_LOCK and focus < ZONE_LOCK+state.zone_count():
		drawer_h = 380.0
	elif sheet_mode == "board":
		drawer_h = 115+mini(5,shown.size())*50
		drawer_h += mini(3,state.side_crews_here().size())*50
		if shown.is_empty() and state.side_crews_here().is_empty(): drawer_h += 58.0
		drawer_h += mini(2,state.rival_taken.size())*24.0
	var top := maxf(94,h-103-drawer_h)+(1.0-ease(sheet_progress,0.29))*68.0
	var pane := Rect2(pane_x,top,pane_w,minf(drawer_h,h-100-top))
	if pane.size.y < 70: return
	sheet_area = pane
	box(Rect2(pane.position+Vector2(0,4),pane.size),Color("#071722ad"),24)
	box(pane,Color("#111e2df9"),24,Color("#456777"))
	box(Rect2(w*.5-19,top+9,38,4),Color("#6e8996"),3)
	var x := pane.position.x+20
	var close := Rect2(pane.end.x-55,top+19,40,40)
	button(close,"×","close_sheet",-1,PANEL2,false,20)
	var bottom := pane.end.y-63
	if sheet_mode == "districts":
		eyebrow(x,top+35,"TRYB PREZESA  /  DZIELNICE")
		strong(x,top+66,"Kto rządzi w mieście?",22)
		var rows := mini(state.zone_count(),int((pane.size.y-100)/30.0))
		for z in range(rows):
			var lead: Array = state.district_top(z)
			var r := Rect2(x,top+80+z*30,pane_w-40,27)
			var tint := leader_tint(int(lead[0]))
			box(r,Color("#1c2c3d"),8)
			draw_rect(Rect2(r.position+Vector2(0,4),Vector2(5,19)),tint)
			txt(x+14,r.position.y+19,state.zone_name(z).left(22),13,TEXT)
			var who: String = "Ty" if int(lead[0]) < 0 else state.firm_name(int(lead[0])).left(16)
			var tag := "%s · %d  |  Ty: %d" % [who,int(lead[1]),state.district_rep(z)]
			if not state.zone_open(z): tag = "%s · %d  |  do wykupu" % [who,int(lead[1])]
			var len := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
			txt(r.end.x-len-10,r.position.y+19,tag,12,tint)
			hits.append([r,"focus",ZONE_LOCK+z])
		return
	if sheet_mode == "board":
		eyebrow(x,top+35,"RYNEK ZLECEŃ")
		strong(x,top+66,"Co jest do zrobienia?",24)
		for n in range(mini(shown.size(),5)):
			var id: int = shown[n]
			var j: Dictionary = state.details(id)
			var r := Rect2(x,top+81+n*50,pane_w-40,44)
			var go: bool = state.active and state.job == id
			var ready: bool = go or state.missing_requirements(id).is_empty()
			var referred: bool = j.has("referral_from")
			box(r,Color("#312a4d") if referred else Color("#213748"),12)
			if referred:
				txt(x+12,r.position.y+15,"Z POLECENIA",10,Color("#e4caff"))
				strong(x+12,r.position.y+33,String(j.name).left(25),14,TEXT)
			else:
				strong(x+12,r.position.y+28,String(j.name).left(26),15,MINT if go else TEXT)
			var money_only: bool = not go and state.cash < state.materials(id) and state.non_cash_requirements(id).is_empty()
			var tag := "W toku" if go else ("%d zł" % j.pay if ready else ("Brak środków" if money_only else "Ma wymagania"))
			var len := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
			txt(r.end.x-len-11,r.position.y+28,tag,13,GOLD if ready else MUTED)
			hits.append([r,"locate_offer",id])
		# v0.32: pusta tura i oferty zabrane przez rywali są widoczne.
		var y := top+81+mini(shown.size(),5)*50
		# Kolejne ekipy (druga, trzecia) też pokazują swoje roboty w toku.
		var sides_here: Array = state.side_crews_here()
		for n in range(mini(3,sides_here.size())):
			var crew: Dictionary = sides_here[n]
			var r := Rect2(x,y+n*50,pane_w-40,44)
			box(r,Color("#1d3d3c"),12)
			txt(x+12,r.position.y+15,"EKIPA %d · W TOKU" % (n+2),10,MINT)
			strong(x+12,r.position.y+33,String(crew.quote.get("name","Zlecenie")).left(25),14,TEXT)
			var tag := "%d s" % ceili(maxf(0,float(crew.until)-state.market_time))
			var len := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
			txt(r.end.x-len-11,r.position.y+28,tag,13,MINT)
		y += mini(3,sides_here.size())*50
		if shown.is_empty() and sides_here.is_empty():
			strong(x,y+20,"Teraz brak zleceń. Nowe za %d s." % state.next_wave(),16,GOLD)
			txt(x,y+44,"Więcej dzielnic = więcej ofert (%d wykupione)." % state.unlocked.size(),13,MUTED)
			y += 58
		for n in range(mini(2,state.rival_taken.size())):
			var taken: Dictionary = state.rival_taken[state.rival_taken.size()-1-n]
			var line := "%s zabrał: %s" % [state.firm_name(int(taken.by)),state.zone_name(state.district_for_job(int(taken.id)))]
			txt(x,y+18+n*24,line.left(48),13,Color("#f0a99b"))
		return
	if state.valid_job(focus):
		var t: int = state.trade_id(focus)
		var j: Dictionary = state.details(focus) if active_quote or sheet_quote.is_empty() else sheet_quote
		var descriptor: String = "Z POLECENIA" if showing_referral else State.TRADES[t].to_upper()
		eyebrow(x,top+37,descriptor+"  /  "+String(j.client).to_upper().left(27))
		strong(x,top+69,String(j.name).left(33),24)
		var rooms: Array = j.get("rooms",[])
		if not rooms.is_empty():
			var scopes: Array = j.get("room_scopes",[])
			if scopes.size() == rooms.size():
				for i in range(rooms.size()):
					var item := "%s: %s" % [rooms[i],String(scopes[i]).to_lower()]
					txt(x,top+(94.0 if rooms.size() == 1 else 85.0+15*i),item,13,MUTED)
			else:
				var labels := PackedStringArray()
				for room in rooms: labels.append(String(room))
				txt(x,top+94,"  ·  ".join(labels),14,MUTED)
		var gap := (pane_w-52)*.5
		info_tile(Rect2(x,top+108,gap,56),"PRZYCHÓD","%d zł" % j.pay,GOLD)
		if active_quote or seconds > 0:
			info_tile(Rect2(x+gap+12,top+108,gap,56),"ZAROBEK PO KOSZTACH","%d zł" % (j.pay-payable),MINT)
		var breakdown := "Materiały: %d zł" % material_cost
		if travel_cost > 0: breakdown += "   ·   Dojazd: %d zł" % travel_cost
		if active_quote:
			txt(x,top+186,breakdown,14,MUTED)
			strong(x,top+208,"Opłacono przy przyjęciu: %d zł" % payable,16,MINT)
			if state.crew_until >= 0:
				button(Rect2(x,bottom,pane_w-40,47),"Ekipa pracuje","resume",-1,MINT,true)
			else:
				button(Rect2(x,bottom,pane_w-40,47),"Wróć do pracy","resume",-1,MINT)
		elif seconds <= 0:
			txt(x,top+191,"Ta oferta już wygasła.",15,MUTED)
			button(Rect2(x,bottom,pane_w-40,47),"Pokaż aktualne oferty","board",-1,MINT)
		else:
			txt(x,top+185,breakdown,14,MUTED)
			strong(x,top+207,"Do zapłaty przy przyjęciu: %d zł" % payable,16,GOLD)
			txt(x,top+229,"Gra pobierze tę kwotę automatycznie.",14,MUTED)
			txt(x,top+249,"Oferta ważna jeszcze %d s" % seconds,13,MUTED)
			var requirement_y := top+271.0
			if showing_referral:
				txt(x,requirement_y,"Polecił Cię klient: " + String(j.referral_from),13,Color("#e4caff"))
				requirement_y += 23.0
			if shortfall > 0:
				strong(x,requirement_y,"Brakuje %d zł do przyjęcia." % shortfall,15,GOLD)
				requirement_y += 23.0
			if not requirements.is_empty():
				strong(x,requirement_y,"Niespełnione wymagania:",14,MUTED)
				for n in range(mini(5,requirements.size())):
					txt(x,requirement_y+21.0*(n+1),"•  "+requirements[n],14,TEXT)
			var sides: int = state.side_slots(state.staffed()) if (not state.away() or state.branch) else 0
			var note_y := bottom-10.0
			if sides > 0 and not showing_referral:
				var free: int = state.side_slots_free_in(state.city_id,state.staffed())
				var why: String = state.side_block(focus)
				button(Rect2(x,bottom-54,pane_w-40,42),"Wyślij kolejną ekipę · wolne %d/%d" % [free,sides],"side_crew",focus,GOLD,not why.is_empty(),14)
				note_y = bottom-62.0
				if not why.is_empty() and free > 0: txt(x,note_y,why,12,MUTED)
				note_y -= 18.0
			if state.active:
				var busy_city := Cities.name_for(state.city_id)
				var local_text := "%s: oddaj zakończone zlecenie." % busy_city if state.ready_to_invoice() else "%s: główna ekipa ma zlecenie." % busy_city
				strong(x,note_y,local_text,14,MINT)
				button(Rect2(x,bottom,pane_w-40,47),"Pokaż zlecenie tej bazy","locate_offer",state.job,MINT)
			elif shortfall > 0 and needs_tools:
				var half := (pane_w-52)*.5
				button(Rect2(x,bottom,half,47),"Wróć do ofert","board",-1,MINT,false,14)
				button(Rect2(x+half+12,bottom,half,47),"Zobacz wyposażenie","tools",-1,PANEL2,false,13)
			elif shortfall > 0 or (not requirements.is_empty() and not needs_tools):
				button(Rect2(x,bottom,pane_w-40,47),"Wróć do ofert","board",-1,MINT)
			elif needs_tools:
				button(Rect2(x,bottom,pane_w-40,47),"Zobacz wyposażenie","tools",-1,PANEL2)
			else:
				var crew_reason: String = state.dispatch_requirements(focus)
				var can_accept: bool = state.can_begin(focus)
				if not crew_reason.is_empty(): txt(x,note_y,crew_reason,13,MUTED)
				var half := (pane_w-52)*.5
				button(Rect2(x,bottom,half,47),"Pracuj na miejscu","start",focus,GOLD,not can_accept,15)
				button(Rect2(x+half+12,bottom,half,47),"Zleć ekipie","crew_offer",focus,MINT,not can_accept or not crew_reason.is_empty(),15)
	elif focus >= ZONE_LOCK and focus < ZONE_LOCK+state.zone_count():
		var z := focus-ZONE_LOCK
		if state.boss_here():
			eyebrow(x,top+37,"TRYB PREZESA  /  DZIELNICA")
			strong(x,top+72,state.zone_name(z),23)
			var ranks: Array = state.ranking(z)
			for n in range(mini(5,ranks.size())):
				var row: Dictionary = ranks[n]
				var ry := top+92+n*34
				var tint := leader_tint(-1 if bool(row.player) else int(row.id))
				var top_rep: float = maxf(1.0,float(ranks[0].rep))
				box(Rect2(x,ry,pane_w-40,28),Color("#1c2c3d"),8)
				box(Rect2(x,ry,(pane_w-40)*clampf(float(row.rep)/top_rep,0.04,1.0),28),Color(tint.r,tint.g,tint.b,.28),8)
				txt(x+10,ry+19,"%d. %s" % [n+1,str(row.name).left(24)],13,TEXT if not bool(row.player) else MINT)
				var rt := "%d REP" % int(row.rep)
				txt(x+pane_w-50-font.get_string_size(rt,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x,ry+19,rt,13,tint)
			if state.zone_open(z):
				button(Rect2(x,bottom,pane_w-40,47),"Reputacja i kampanie","rank_district",z,GOLD,false,15)
			else:
				# Niewykupiona dzielnica: ekipy tu nie pracują, dopóki jej nie wykupisz.
				txt(x,bottom-38,state.zone_requirement(z).left(56),13,GOLD)
				button(Rect2(x,bottom,(pane_w-52)*.5,47),"Wykup obszar","unlock_zone",z,MINT,not state.zone_eligible(z),15)
				button(Rect2(x+(pane_w-52)*.5+12,bottom,(pane_w-52)*.5,47),"Ranking","rank_district",z,PANEL2,false,15)
			return
		eyebrow(x,top+37,"OBIEG ZLECEŃ  /  DZIELNICA")
		strong(x,top+75,state.zone_name(z),23)
		txt(x,top+110,"Rynek otwarty · Twoja reputacja: %d REP" % state.district_rep(z) if state.zone_open(z) else state.zone_requirement(z),16,MUTED)
		button(Rect2(x,top+174,pane_w-40,41),"Reputacja i kampanie","rank_district",z,PANEL2,false,15)
		if not state.zone_open(z): txt(x,top+138,state.zone_gear(z),15,MUTED)
		button(Rect2(x,bottom,pane_w-40,47),"Oferty" if state.zone_open(z) else "Wykup obszar","board" if state.zone_open(z) else "unlock_zone",z,MINT,not state.zone_open(z) and not state.zone_eligible(z))
	else:
		var is_base := focus == BASE_ID
		eyebrow(x,top+37,"TWOJA FIRMA")
		strong(x,top+76,("Filia ekipy" if state.away() else "Baza ekipy") if is_base else "Sklep narzędziowy",25)
		txt(x,top+116,"Zatrudnianie i rozwój dzielnic." if is_base else "Narzędzia odblokowują nowe rodzaje robót.",16,MUTED)
		button(Rect2(x,bottom,pane_w-40,47),"Otwórz","base" if is_base else "tools",-1,MINT)

func info_tile(r: Rect2,title: String,value: String,c: Color) -> void:
	box(r,Color("#203546"),12)
	txt(r.position.x+11,r.position.y+18,title,11,MUTED)
	strong(r.position.x+11,r.position.y+43,value,19,c)

func map_label(world_at: Vector2, label: String) -> void:
	var pos2 := project_map(world_at)
	var r := Rect2(pos2-Vector2(52,9),Vector2(104,18))
	if not map_view.encloses(r): return
	box(r,Color("#203b4ca0"),7)
	center_bold(pos2.x,pos2.y+3.5,label,11,Color("#eef7f3"))

func draw_zone_boundaries() -> void:
	if cam != shaped_cam or zoom != shaped_zoom:
		shaped_cam = cam
		shaped_zoom = zoom
		zone_shapes = []
		zone_lines = []
		var quad := PackedVector2Array([map_view.position,Vector2(map_view.end.x,map_view.position.y),map_view.end,Vector2(map_view.position.x,map_view.end.y)])
		# The geometry comes from named roads and local barriers rather than administrative borders.
		var constants: Dictionary = state.layout.get_script_constant_map()
		var polygons: Array = constants.get("ZONE_POLYGONS",[])
		for polygon in polygons:
			var shape := PackedVector2Array()
			for vertex in polygon: shape.append(project_map(vertex))
			zone_shapes.append(Geometry2D.intersect_polygons(shape,quad))
			shape.append(shape[0])
			zone_lines.append(Geometry2D.intersect_polyline_with_polygon(shape,quad))
	if state.boss_here():
		for z in range(zone_shapes.size()):
			var lead: Array = state.district_top(z)
			var tint := leader_tint(int(lead[0]))
			tint.a = 0.16+0.30*clampf(float(lead[2])/40.0,0.0,1.0)
			for fill in zone_shapes[z]:
				if fill.size() > 2: draw_colored_polygon(fill,tint)
	for z in range(zone_shapes.size()):
		if not state.zone_open(z) and not state.boss_here():
			for fill in zone_shapes[z]:
				if fill.size() > 2: draw_colored_polygon(fill,Color("#21394b60"))
		var color := Color("#365662be") if state.zone_open(z) else Color("#eecca3eb")
		for border in zone_lines[z]:
			if border.size() > 1: draw_polyline(border,color,2.0,true)

var site_map_key := -1
var site_arrived_in := 0.0
var service_trace: Array = []

func road_trace(way: Array) -> Array:
	var length := 0.0
	var edges: Array = []
	for i in range(way.size()-1):
		var a: Vector2 = way[i]
		var b: Vector2 = way[i+1]
		var span := a.distance_to(b)
		if span < .001: continue
		length += span
		edges.append([length,a,b,span,(b-a)/span])
	return [length,edges]

func init_traffic() -> void:
	traffic.clear()
	for way in state.layout.CITY_TRAFFIC:
		var trace := road_trace(way)
		if trace[0] > 30: traffic.append(trace)

func road_sample(trace: Array, distance: float) -> Array:
	var distance_on_road := clampf(distance,0.0,trace[0])
	var edges: Array = trace[1]
	var lower := 0
	var high := edges.size()-1
	# Split search so a long route from the base is cheap to sample on a phone.
	while lower < high:
		var mid := (lower+high)/2
		if distance_on_road <= float(edges[mid][0]): high = mid
		else: lower = mid+1
	var edge: Array = edges[lower]
	var a: Vector2 = edge[1]
	var b: Vector2 = edge[2]
	var f := clampf(1.0-(float(edge[0])-distance_on_road)/float(edge[3]),0,1)
	var axis: Vector2 = edge[4]
	var nearby := 3.1/float(edge[3])
	if f < nearby and lower > 0:
		var prev: Vector2 = edges[lower-1][4]
		var along := axis.lerp(prev,0.5*(1.0-f/nearby))
		if along.length_squared() > .02: axis = along.normalized()
	elif f > 1.0-nearby and lower+1 < edges.size():
		var next_axis: Vector2 = edges[lower+1][4]
		var along := axis.lerp(next_axis,0.5*(1.0-(1.0-f)/nearby))
		if along.length_squared() > .02: axis = along.normalized()
	return [a.lerp(b,f),axis]

func draw_traffic() -> void:
	if overview_mode or zoom < .82: return
	var colors := [Color("#f0deba"),Color("#688e9d"),Color("#c46f56"),Color("#dfebdc"),Color("#879e75")]
	for i in range(traffic.size()):
		var route: Array = traffic[i]
		var length: float = route[0]
		var speed := 13.5+float(i%7)*1.4
		var clock := fposmod(elapsed*speed+float(i)*122.0,length+36.0)
		if clock >= length: continue
		var forward := i%2 == 0
		var distance := clock if forward else length-clock
		var sample := road_sample(route,distance)
		var heading: Vector2 = sample[1] if forward else -sample[1]
		var shoulder := Vector2(-heading.y,heading.x)*1.37
		var c: Color = colors[i%colors.size()]
		# Fade at path entries and exits instead of jumping to an unrelated street.
		var alpha := minf(1.0,minf(clock,length-clock)/9.0)
		map_vehicle(sample[0]+shoulder,heading,Color(c,alpha),false)

func map_vehicle(world: Vector2, axis: Vector2, color: Color, van: bool) -> void:
	var p := project_map(world)
	if not map_view.grow(-20).has_point(p): return
	draw_set_transform(p,axis.angle(),Vector2(.86,.67)*clampf(zoom,.65,2.7))
	var len := 14.0 if van else 10.0
	box(Rect2(-len*.5+1,-2,len+1,7),Color(0.16,0.21,0.19,.40*color.a),2)
	draw_rect(Rect2(-len*.34,-3.3,2.2,6.6),Color(0.14,0.18,0.19,color.a))
	draw_rect(Rect2(len*.23,-3.3,2.2,6.6),Color(0.14,0.18,0.19,color.a))
	box(Rect2(-len*.5,-3,len,6),color,2)
	draw_rect(Rect2(len*.23,-2.7,2.3,5.4),Color(0.20,0.33,0.37,color.a))
	if van: draw_line(Vector2(-4,-2),Vector2(0,2),Color(.32,.50,.48,color.a),1.1,true)
	draw_line(Vector2(len*.45,-1.7),Vector2(len*.45,1.7),Color(.97,.93,.82,color.a),1,true)
	draw_set_transform(Vector2.ZERO)

func map_work_progress() -> float:
	var sum := 0.0
	for v in state.progress: sum += float(v)
	return sum/maxi(1,state.progress.size())

func refresh_map_trip() -> void:
	if not state.active:
		site_map_key = -1
		service_trace.clear()
		return
	var current_key: int = state.job+state.city_id*10000
	if current_key == site_map_key: return
	site_map_key = current_key
	site_arrived_in = elapsed+3.45
	var parcel: int = state.lot_for_job(state.job)
	service_trace = road_trace(state.layout.SERVICE_ROUTES[parcel])

func draw_map_work() -> void:
	refresh_map_trip()
	if not state.active or zoom < .82: return
	var world := lot_world(state.job)
	var at := project_map(world)
	var finished: bool = state.ready_to_invoice()
	var progress := map_work_progress()
	if not finished and not service_trace.is_empty() and float(service_trace[0]) > 0:
		var remaining := clampf((site_arrived_in-elapsed)/3.45,0,1)
		var length: float = service_trace[0]
		# Show the final approach along the connected route, rather than a sped-up trip across town.
		var distance := length-minf(length*.98,85.0)*remaining
		var sample := road_sample(service_trace,distance)
		var direction: Vector2 = sample[1]
		var curb := Vector2(-direction.y,direction.x)
		if remaining < .22:
			var end := road_sample(service_trace,length)
			var side: float = (world-Vector2(end[0])).dot(Vector2(-end[1].y,end[1].x))
			var target := 2.45 if side >= 0 else -2.45
			var offset := lerpf(target,1.37,remaining/.22)
			map_vehicle(sample[0]+curb*offset,direction,Color("#f4d293"),true)
		else:
			map_vehicle(sample[0]+curb*1.37,direction,Color("#f4d293"),true)
	if not map_view.grow(-23).has_point(at): return
	var radius := clampf(zoom*9,8,19)
	draw_arc(at,radius,0,TAU,32,Color("#1a3b3b90"),2.6,true)
	var ink := Color("#b2f3c7") if finished else Color("#ffcf83")
	var complete := 1.0 if finished else progress
	if complete > 0.0: draw_arc(at,radius,-PI*.5,-PI*.5+TAU*complete,32,ink,2.8,true)
	if zoom < 1.12: return
	var gear_at := at+Vector2(radius*.69,radius*.73)
	if not finished:
		for i in range(3):
			var p := gear_at+Vector2(i*5,0)
			site_polygon([p+Vector2(-2,2),p+Vector2(0,-3),p+Vector2(2,2)],Color("#ec9c57"))
		var m := gear_at+Vector2(-10+4*sin(elapsed*3),-3)
		draw_circle(m+Vector2(1,2),2.7,Color("#3f463d88"),true,-1,true)
		draw_circle(m,2.2,Color("#fce5a4"),true,-1,true)

func draw_lot(i: int) -> void:
	var is_active: bool = state.active and state.job == i
	var t: int = state.trade_id(i)
	var referred: bool = state.is_referral(i)
	var label := "Polecenie" if referred else "%d zł" % state.details(i).pay
	if is_active:
		label = "GOTOWE" if state.ready_to_invoice() else ("EKIPA" if state.crew_until >= 0 else "W TOKU · %d%%" % floori(map_work_progress()*100))
	var tint: Color = [GOLD,Color("#b6dcaa"),Color("#b9ddf5"),Color("#efb3a7"),Color("#d9c5f2")][t]
	var locked: bool = not is_active and not state.missing_requirements(i).is_empty()
	draw_pin(project_map(lot_world(i)),label,MINT if is_active else (Color("#d5b9ff") if referred else tint),i,locked)

func draw_pin(a: Vector2, badge: String, tint: Color, id: int, locked := false, small := false) -> void:
	if not map_view.grow(-11).has_point(a): return
	var selected := focus == id
	var ht := 29.0 if small else 37.0
	var fs := 11 if small else 14
	var w := maxf(50.0,FONT_BOLD.get_string_size(badge,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+(30.0 if locked else 18.0))
	var p := a + Vector2(0,-17)
	var r := Rect2()
	for shift in [Vector2.ZERO,Vector2(0,-38),Vector2(0,42),Vector2(56,0),Vector2(-56,0),Vector2(43,42),Vector2(-43,42),Vector2(0,79),Vector2(0,-74)]:
		var opt := Rect2(p+shift-Vector2(w*.5,ht*.5),Vector2(w,ht))
		if not map_view.grow(-6).encloses(opt): continue
		var overlaps := false
		for obstacle in pin_bounds:
			if opt.grow(4).intersects(obstacle):
				overlaps = true
				break
		if overlaps: continue
		r = opt
		break
	if not r.has_area(): return
	pin_bounds.append(r)
	var color := Color("#f4cfc1") if locked else tint
	draw_line(a,r.get_center(),Color("#263d4cf0"),2,true)
	draw_circle(a,4,color,true,-1,true)
	var fill := color if selected else Color("#162635f5")
	box(Rect2(r.position+Vector2(0,3),r.size),Color("#0c172486"),12)
	box(r,fill,12,color,2 if selected else 1)
	var ink := DARK if selected else color
	if locked:
		var q := r.position+Vector2(13,ht*.5)
		draw_arc(q-Vector2(0,2),3.2,PI,TAU,16,ink,1.5,true)
		draw_rect(Rect2(q-Vector2(4,2),Vector2(8,7)),ink,false,1.5)
	center_bold(r.get_center().x+(7 if locked else 0),r.get_center().y+fs*.34,badge,fs,ink)
	hits.append([r.grow(4),"focus",id])

func draw_base() -> void:
	# Zakładki w dwóch rzędach z pełnymi nazwami (wcześniej 7 małych przycisków
	# ze skrótami), więc tytuł ekranu jest tylko w nagłówku.
	eyebrow(24,152,"BAZA FIRMY  /  " + Cities.name_for(state.city_id).to_upper())
	if state.expanded:
		var other: int = state.other_city()
		var bases: Array = state.other_bases()
		if state.branch and not bases.is_empty():
			other = bases[0]
			for c in bases:
				if c > state.city_id:
					other = c
					break
		button(Rect2(292,134,164,28),"Przełącz: " + Cities.name_for(other),"base_visit",other,MINT,not state.can_visit(other),12)
	var rows := [[6,0,1,2],[3,4,5]]
	var labels := ["Ekipa","Garaż","Hurtownia","Ekspansja","Dzielnice","Finanse","Firma"]
	for r in range(rows.size()):
		var row: Array = rows[r]
		var w := (432.0-8.0*(row.size()-1))/row.size()
		for i in range(row.size()):
			var t: int = row[i]
			button(Rect2(24+(w+8.0)*i,168+46.0*r,w,40),labels[t],"base_tab",t,MINT if t == base_tab else PANEL2,false,14)
	match base_tab:
		6: draw_firm()
		0: draw_base_crew()
		1: draw_garage()
		2: draw_suppliers()
		3: draw_expansion()
		4: draw_districts()
		5: draw_finance()
	button(Rect2(24,719,432,51),"Wróć na mapę","city",-1,PANEL2)

func draw_firm() -> void:
	var lv: int = state.firm_level
	box(Rect2(24,266,432,126),PANEL,18,GOLD,1)
	eyebrow(43,292,"POZIOM FIRMY  /  %d Z %d" % [lv,State.LV_MAX])
	strong(43,322,State.LV_NAMES[lv],22,GOLD)
	var have := ""
	for l in range(1,lv+1):
		for perk in State.LV_PERKS[l]: have += ("" if have.is_empty() else " · ") + perk
	var parts := wrap_plain(have,394,12)
	for i in range(mini(3,parts.size())): txt(43,344+i*16,parts[i],12,MUTED)
	if lv >= State.LV_MAX:
		var rows: Array = state.boss_checklist()
		var shown_rows := mini(rows.size(),8)
		box(Rect2(24,402,432,96+shown_rows*18),PANEL,18,GOLD if state.boss_ready() else Color.TRANSPARENT,1)
		eyebrow(43,428,"TRYB PREZESA")
		strong(43,454,"Gotowy!" if state.boss_ready() else "Warunki wejścia",19,MINT if state.boss_ready() else TEXT)
		for i in range(shown_rows):
			var ok: bool = rows[i][1]
			if ok: draw_circle(Vector2(49,474+i*18),4.5,MINT,true,-1,true)
			else: draw_arc(Vector2(49,474+i*18),4.5,0,TAU,16,MUTED,1.4,true)
			txt(61,478+i*18,str(rows[i][0]),12,MINT if ok else MUTED)
		var label := "Wyłącz tryb prezesa" if state.boss_on else ("Włącz tryb prezesa" if state.boss_ready() else "Najpierw spełnij warunki")
		button(Rect2(260,410,180,34),label,"toggle_boss",-1,MINT if state.boss_on else GOLD,not state.boss_on and not state.boss_ready(),12)
	else:
		var n := lv+1
		box(Rect2(24,402,432,226),PANEL,18,MINT,1)
		eyebrow(43,428,"NASTĘPNY POZIOM  /  %d" % n)
		strong(43,456,State.LV_NAMES[n],20)
		txt(43,480,"Koszt: %d REP + %d zł  (masz %d REP, %d zł)" % [State.LV_REP_COST[n],State.LV_CASH_COST[n],state.reputation,state.cash],12,MUTED)
		var y := 496.0
		for perk in State.LV_PERKS[n]:
			txt(55,y+12,"+  " + String(perk),12,MINT)
			y += 17.0
		var why: String = state.next_level_block()
		if not why.is_empty(): txt(43,y+14,why,12,GOLD)
		button(Rect2(43,588,394,34),"Awansuj firmę · %d REP + %d zł" % [State.LV_REP_COST[n],State.LV_CASH_COST[n]],"level_up",-1,GOLD,not why.is_empty(),14)
	# Drabina poziomów
	var top := 640.0 if lv < State.LV_MAX else 520.0+mini(state.boss_checklist().size(),8)*18.0
	for l in range(1,State.LV_MAX+1):
		var r := Rect2(24+(l-1)*72.5,top,69,62)
		box(r,PANEL2 if l <= lv else PANEL,10,GOLD if l == lv else Color.TRANSPARENT,1)
		center_bold(r.get_center().x,top+24,"%d" % l,16,GOLD if l <= lv else MUTED)
		center(r.get_center().x,top+44,"zdobyty" if l <= lv else "%d REP" % State.LV_REP_COST[l],10,MINT if l <= lv else MUTED)

func wrap_plain(words: String, width: float, size: int) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for word in words.split(" ",false):
		var next := word if line.is_empty() else line + " " + word
		if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x > width and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = next
	if not line.is_empty(): out.append(line)
	return out

func draw_base_crew() -> void:
	box(Rect2(24,272,432,161),PANEL,18)
	strong(43,304,"Twoja ekipa",24)
	if state.helper:
		var kit := "Zestaw do malowania kupisz w sklepie."
		if not state.crew_ready() and 3 in state.gear: kit = "Pomocnik korzysta z firmowej pilarki."
		if state.crew_kit == 1: kit = "Pomocnik: zestaw podstawowy"
		if state.crew_kit >= 2: kit = "Pomocnik: zestaw PRO · poz. %d/%d" % [state.crew_kit,State.CREW_KIT_MAX]
		if 7 in state.gear: kit = "Pomocnik: narzędzia fachowe"
		txt(43,330,kit,14,MUTED)
		var sides: int = state.side_slots(state.staffed())
		var crews := "Ekipy: główna %d os. (tempo ×%.2f)" % [state.main_crew_size(),state.crew_size_factor()]
		if sides > 0: crews += " + %d × %d os. (w pracy %d)" % [sides,State.SIDE_CREW_SIZE,state.side_busy_in(state.city_id)]
		else: crews += " · druga ekipa od %d osób" % State.CREW_SPLIT
		txt(43,352,crews,12,MINT)
		var limit: int = state.staff_limit()
		button(Rect2(43,366,177 if limit > 1 else 394,44),"Kup sprzęt","tools",-1,MINT)
		if limit > 1:
			button(Rect2(228,366,209,44),"Zatrudnij (%d/%d)" % [state.staffed(),limit],"hire",-1,MINT,state.staffed() >= limit or not state.can_spend(state.price(State.HIRE_COST)),15)
			if not state.hire_block().is_empty(): txt(228,424,state.hire_block().get_slice(" (",0),11,GOLD)
	else:
		txt(43,336,"Każda osoba w ekipie przyspiesza pracę." if state.firm_level >= State.LV_HIRE else "Zatrudnij pomocnika (od poziomu firmy 2).",16,MUTED)
		button(Rect2(43,366,394,44),"Zatrudnij  /  %d zł" % state.price(State.HIRE_COST),"hire",-1,MINT,not state.hire_block().is_empty())
		if not state.hire_block().is_empty(): txt(43,424,state.hire_block(),11,GOLD)
	draw_workers()

func dots(x: float, y: float, value: int, color: Color) -> void:
	for i in range(5):
		draw_circle(Vector2(x+i*9,y),3.2,color if i < value else Color(1,1,1,.14))

func draw_workers() -> void:
	state.sync_workers()
	var list: Array = state.workers
	box(Rect2(24,447,432,265),PANEL,17)
	eyebrow(43,474,"PRACOWNICY  /  PENSJA %d ZŁ TYGODNIOWO + 45 ZŁ ZA POZIOM" % State.WAGE)
	if list.is_empty():
		txt(43,505,"Nikogo jeszcze nie zatrudniasz.",15,MUTED)
		txt(43,530,"Każdy pracownik ma swoją szybkość i jakość pracy.",14,MUTED)
		return
	if list.size() > 6:
		for i in range(list.size()):
			var w: Dictionary = list[i]
			var col := i % 2
			var x0 := 43.0 + col*204.0
			var y0 := 484.0 + floori(i/2.0)*37.0
			strong(x0,y0+15,String(w.name).left(12),13)
			txt(x0,y0+31,"poz. %d · sz %d · ja %d" % [int(w.level),int(w.speed),int(w.quality)],10,MINT)
			var top_level: bool = int(w.level) >= State.WORKER_MAX_LEVEL
			button(Rect2(x0+118,y0+3,74,30),"Maks." if top_level else "%d zł" % state.train_cost(i),"train",i,GOLD,top_level or not state.can_spend(state.train_cost(i)),10)
		return
	for i in range(list.size()):
		var w: Dictionary = list[i]
		var y := 486.0 + i*37.0
		strong(43,y+15,String(w.name),15)
		txt(43,y+31,"poz. %d" % int(w.level),11,MINT)
		txt(118,y+14,"szybkość",11,MUTED)
		dots(124,y+25,int(w.speed),GOLD)
		txt(186,y+14,"jakość",11,MUTED)
		dots(190,y+25,int(w.quality),MINT)
		var maxed: bool = int(w.level) >= State.WORKER_MAX_LEVEL
		button(Rect2(300,y+2,137,31),"Maks. poziom" if maxed else "Szkolenie · %d zł" % state.train_cost(i),"train",i,GOLD,maxed or not state.can_spend(state.train_cost(i)),11)

func draw_finance() -> void:
	var costs: Dictionary = state.weekly_costs()
	var e: Dictionary = state.event()
	var left: int = state.week_seconds_left()
	box(Rect2(24,262,432,118),PANEL,16)
	eyebrow(41,287,"TYDZIEŃ %d  /  ROZLICZENIE ZA %d:%02d" % [state.current_week()+1,left/60,left%60])
	strong(41,316,String(e.name),19,GOLD if e.id != "calm" else TEXT)
	txt(41,338,String(e.desc),13,MUTED)
	txt(41,364,"Koszty stałe: pensje %d · leasing %d · czynsz %d · kredyt %d = %d zł" % [costs.wages,costs.lease,costs.rent,costs.loan,costs.total],11,MUTED)
	# Wykres zysku z ostatnich tygodni (zielone = zysk, czerwone = strata).
	box(Rect2(24,388,432,144),PANEL,16)
	eyebrow(41,412,"ZYSK TYGODNIOWO")
	var weeks: Array = state.week_history.duplicate()
	var live: Dictionary = state.week_stats.duplicate()
	live["end_cash"] = state.cash
	weeks.append(live)
	var values: Array = []
	for w in weeks: values.append(int(w.get("end_cash",0))-int(w.get("start_cash",0)))
	var top := 1.0
	for v in values: top = maxf(top,absf(float(v)))
	var base_y := 466.0
	draw_line(Vector2(41,base_y),Vector2(439,base_y),Color(1,1,1,.18),1)
	var bar_w := 398.0/maxf(1.0,values.size())
	for i in range(values.size()):
		var v: int = values[i]
		var h := 34.0*absf(float(v))/top
		var x := 41.0+i*bar_w+4.0
		var r := Rect2(x,base_y-h if v >= 0 else base_y,bar_w-8.0,maxf(2.0,h))
		box(r,(MINT if v >= 0 else Color("#f87171")).darkened(0.0 if i == values.size()-1 else 0.25),4)
		center(x+(bar_w-8.0)/2.0,525,("teraz" if i == values.size()-1 else "t%d" % (int(weeks[i].get("week",0))+1)),10,MUTED)
		center(x+(bar_w-8.0)/2.0,(base_y-h-4 if v >= 0 else base_y+h+12),"%+d" % v,10,TEXT)
	box(Rect2(24,540,432,172),PANEL,16)
	var stars: float = state.average_rating()
	eyebrow(41,562,"OPINIE  /  STAWKI %+d%%  /  KREDYT" % roundi((state.rating_pay()-1.0)*100.0))
	draw_stars(41,582,stars,15)
	txt(140,587,"%.1f · %d ocen" % [stars,state.ratings.size()],13,MUTED)
	if pending_loan >= 0:
		txt(41,610,"Bierzesz %d zł: oddasz %d zł, rata +%d zł/tydz." % [state.loan_amount(pending_loan),state.loan_owed(pending_loan),state.loan_new_rate(pending_loan)],12,GOLD)
	elif state.loan_left > 0:
		txt(41,610,"Kredyt: zostało %d zł, rata %d zł/tydz. Limit %d zł." % [state.loan_left,state.loan_rate,state.loan_cap()],12,GOLD)
	else:
		txt(41,610,"Kredyt: koszt 18%%, raty co tydzień. Limit %d zł." % state.loan_cap(),12,MUTED)
	for i in range(State.LOAN_PARTS.size()):
		var amount: int = state.loan_amount(i)
		var label := ("Tak · %d zł" % amount) if pending_loan == i else ("Weź %d zł" % amount)
		button(Rect2(41+i*134,620,126,36),label,"take_loan",i,GOLD if pending_loan == i else PANEL2,not state.loan_block(i).is_empty(),12)
	if state.loan_left > 0:
		var part: int = state.part_repay_amount()
		var part_ok: bool = part > 0 and part < state.loan_left
		button(Rect2(41,664,195,38),("Nadpłać %d zł" % part) if part_ok else "Nadpłać (brak gotówki)","repay_part",-1,PANEL2,not part_ok,12)
		button(Rect2(244,664,195,38),"Spłać całość · %d zł" % state.loan_left,"repay_loan",-1,GOLD,state.cash < state.loan_left,12)
	else:
		txt(41,688,"Gdy zabraknie gotówki na koszty, bank sam da debet (30%).",11,MUTED)

func draw_stars(x: float, y: float, value: float, size: float) -> void:
	for i in range(5):
		var c := Vector2(x+i*(size+4)+size/2,y)
		var pts := PackedVector2Array()
		for k in range(10):
			var r := size/2.0 if k % 2 == 0 else size/4.6
			var a := -PI/2 + k*PI/5
			pts.append(c+Vector2(cos(a),sin(a))*r)
		var fill := GOLD if value >= i+0.75 else (GOLD.darkened(0.45) if value >= i+0.25 else Color(1,1,1,.16))
		draw_colored_polygon(pts,fill)

func draw_districts() -> void:
	var count: int = state.zone_count()
	if count > 10:
		draw_district_grid(count)
		return
	var compact := count > 6
	for z in range(count):
		var top := 269.0 + z*(44.0 if compact else 71.0)
		box(Rect2(24,top,432,40 if compact else 64),PANEL,10 if compact else 15)
		var war: bool = not state.active_campaigns(z).is_empty()
		if war: box(Rect2(24,top,432,40 if compact else 64),Color(0,0,0,0),10 if compact else 15,Color("#f87171"),2)
		var status: String = "Ty %d" % state.district_rep(z) if state.zone_open(z) else state.zone_requirement(z)
		var rivals := rival_line(z,15 if compact else 20) if state.zone_open(z) else ""
		var leader: int = state.district_leader(z)
		var name_col: Color = GOLD if leader == -1 else (Color("#f87171") if leader >= 0 else TEXT)
		if compact:
			strong(38,top+18,state.zone_name(z),14,name_col)
			if war: txt(250,top+18,"KAMPANIA",11,Color("#f87171"))
			txt(38,top+34,status + rivals,11,MINT if state.zone_open(z) else MUTED)
			button(Rect2(345,top+5,100,30),"Na mapie","district",z,PANEL2,false,12)
		else:
			strong(42,top+24,state.zone_name(z),17,name_col)
			if war: txt(225,top+24,"KAMPANIA",12,Color("#f87171"))
			txt(42,top+47,status + rivals,11,MINT if state.zone_open(z) else MUTED)
			button(Rect2(319,top+13,118,36),"Na mapie","district",z,PANEL2,false,13)

func draw_district_grid(count: int) -> void:
	var rows := ceili(count/2.0)
	var step := minf(55.0,446.0/rows)
	for z in range(count):
		var r := Rect2(24+(z%2)*220,266+floori(z/2.0)*step,212,step-5)
		var war: bool = not state.active_campaigns(z).is_empty()
		var leader: int = state.district_leader(z)
		box(r,PANEL,10,Color("#f87171") if war else Color.TRANSPARENT,2 if war else 0)
		strong(r.position.x+10,r.position.y+19,state.zone_name(z).left(21),12,GOLD if leader == -1 else (Color("#f87171") if leader >= 0 else TEXT))
		var line := ""
		if state.zone_open(z):
			var best := 0
			for id in state.rival_ids():
				if state.rival_district_rep(z,id) > state.rival_district_rep(z,best): best = id
			line = "Ty %d · %s %d" % [state.district_rep(z),state.firm_name(best).left(11).strip_edges(),state.rival_district_rep(z,best)]
			if war: line += " · KAMPANIA"
		else:
			line = "Zablokowana · %d rep · %d zł" % [State.ZONE_REP[z],state.zone_fee(z)]
			if state.zone_level_need(z) > 0: line += " · poz. %d" % state.zone_level_need(z)
		txt(r.position.x+10,r.position.y+37,line,10,MINT if state.zone_open(z) else MUTED)
		hits.append([r,"district",z])

func rival_line(z: int,width: int) -> String:
	if state.away() and not state.branch: return ""
	var out := ""
	if state.rival_count() > 2:
		var best := 0
		for id in state.rival_ids():
			if state.rival_district_rep(z,id) > state.rival_district_rep(z,best): best = id
		return "  ·  lider rywali: %s %d" % [state.firm_name(best).left(width).strip_edges(),state.rival_district_rep(z,best)]
	for id in range(2):
		out += "  ·  %s %d" % [state.firm_name(id).left(width).strip_edges(),state.rival_district_rep(z,id)]
	return out

func draw_garage() -> void:
	var level: int = state.van_level()
	box(Rect2(24,272,432,259),PANEL,18)
	eyebrow(43,303,"TRANSPORT  /  " + Cities.name_for(state.city_id).to_upper())
	strong(43,341,"Brak dostawczaka" if level == 0 else ("Dostawczak" if level == 1 else "Dostawczak PRO") + " · %d/%d" % [level,State.VAN_MAX_LEVEL],25)
	if state.away() and not state.branch:
		txt(43,375,"Na razie dojeżdżasz autem z głównej bazy.",15,MUTED)
		txt(43,405,"Dojazd do zlecenia: %d zł." % state.commute_rate(),15,MUTED)
		button(Rect2(43,448,394,48),"Przejdź do ekspansji","base_tab",3,MINT,false,16)
	elif level == 0:
		var note := "Bez auta: %d zł za lokalny dowóz." % State.LOCAL_TRAVEL if state.away() else "Pozwala otworzyć rynek w drugim mieście."
		txt(43,375,note,15,MUTED)
		txt(43,405,"Od poziomu firmy %d." % State.LV_VAN,15,MUTED)
		button(Rect2(43,448,394,48),"Kup dostawczak · %d zł" % state.price(State.VAN_COST),"van",-1,GOLD,not state.van_eligible(),16)
		if not state.van_eligible(): txt(43,516,state.van_block(),12,GOLD)
	elif level < State.VAN_MAX_LEVEL:
		var now := roundi((1.0-float(State.VAN_CREW_FACTORS[level]))*100.0)
		var next := roundi((1.0-float(State.VAN_CREW_FACTORS[level+1]))*100.0)
		txt(43,375,"Ekipa ma własny transport w tej bazie." if level == 1 else "Zlecenia oddane ekipie trwają o %d%% krócej." % now,15,MINT)
		txt(43,405,"Poziom %d: zlecenia ekipy o %d%% krótsze." % [level+1,next],15,MUTED)
		button(Rect2(43,448,394,48),("Ulepsz do PRO" if level == 1 else "Ulepsz do poz. %d" % (level+1)) + " · %d zł" % state.van_upgrade_cost(),"van_upgrade",-1,GOLD,not state.van_upgrade_eligible(),16)
		if not state.van_upgrade_eligible(): txt(43,516,state.van_block(),12,GOLD)
	else:
		txt(43,375,"Zlecenia oddane ekipie trwają o %d%% krócej." % roundi((1.0-float(State.VAN_CREW_FACTORS[level]))*100.0),15,MINT)
		txt(43,405,"Dojazd przed otwarciem filii też jest tańszy." if not state.away() else "Bez opłaty za lokalny dowóz.",15,MUTED)
		button(Rect2(43,448,394,48),"Najwyższy poziom","",-1,PANEL2,true,16)

var pending_wholesale := -1
var pending_loan := -1

func switch_warning() -> String:
	var old: Dictionary = state.supplier_list()[state.supplier]
	return "Uwaga: zerwiesz kontrakt z %s (poz. %d, −%d%%)." % [String(old.name),state.wholesale,state.wholesale_rate()]

func draw_suppliers() -> void:
	var list: Array = state.supplier_list()
	if list.size() > 2:
		draw_suppliers_compact(list)
		return
	var h := 440.0 if list.size() == 1 else 214.0
	for sup in range(list.size()):
		var info: Dictionary = list[sup]
		var y: float = 266.0 + sup*(h+8.0)
		var mine: bool = state.supplier == sup and state.wholesale > 0
		box(Rect2(24,y,432,h),PANEL,18,MINT if mine else Color.TRANSPARENT,2)
		eyebrow(41,y+27,"HURTOWNIA  /  " + ("TWÓJ KONTRAKT" if mine else String(info.note).to_upper()))
		strong(41,y+60,String(info.name),20)
		var level: int = state.wholesale if mine else 0
		var rates := ""
		for l in range(1,State.WHOLESALE_MAX+1): rates += ("  " if l > 1 else "") + ("[%d%%]" if l == level else "%d%%") % int(info.rates[l])
		txt(41,y+88,"Kontrakt %d/%d  ·  rabaty: %s" % [level,State.WHOLESALE_MAX,rates],13,MINT if mine else MUTED)
		var next: int = level+1 if mine else 1
		if next > State.WHOLESALE_MAX:
			txt(41,y+116,"Najlepszy możliwy kontrakt.",14,MINT)
			continue
		var need := "Poziom %d: −%d%% · firma poz. %d" % [next,int(info.rates[next]),State.LV_WHOLESALE[next]]
		if State.WHOLESALE_STAFF[next] > 0: need += " · %d os. w ekipach" % State.WHOLESALE_STAFF[next]
		txt(41,y+116,need,13,MUTED)
		var block: String = state.wholesale_block(next,sup)
		if not block.is_empty(): txt(41,y+138,block,12,GOLD)
		elif not mine and state.wholesale > 0: txt(41,y+138,switch_warning(),12,GOLD)
		var label := ("Podpisz" if next == 1 else "Lepszy kontrakt") + " · %d zł" % int(info.fees[next])
		if pending_wholesale == sup*10+next: label = "Tak, zmień hurtownię · %d zł" % int(info.fees[next])
		button(Rect2(41,y+h-62,398,44),label,"wholesale",sup*10+next,GOLD,not block.is_empty(),15)
	if list.size() == 1:
		txt(41,266+300,"W małym mieście jest jedna hurtownia.",14,MUTED)
		txt(41,266+324,"Rozbudowuj ekipy, by negocjować lepsze ceny.",14,MUTED)

func draw_suppliers_compact(list: Array) -> void:
	for sup in range(list.size()):
		var info: Dictionary = list[sup]
		var h := 142.0
		var y: float = 264.0 + sup*(h+6.0)
		var mine: bool = state.supplier == sup and state.wholesale > 0
		box(Rect2(24,y,432,h),PANEL,15,MINT if mine else Color.TRANSPARENT,2)
		eyebrow(41,y+22,"HURTOWNIA  /  " + ("TWÓJ KONTRAKT" if mine else String(info.note).to_upper()))
		strong(41,y+46,String(info.name),17)
		var level: int = state.wholesale if mine else 0
		var rates := ""
		for l in range(1,State.WHOLESALE_MAX+1): rates += ("  " if l > 1 else "") + ("[%d%%]" if l == level else "%d%%") % int(info.rates[l])
		txt(41,y+67,"Kontrakt %d/%d  ·  rabaty: %s" % [level,State.WHOLESALE_MAX,rates],12,MINT if mine else MUTED)
		var next: int = level+1 if mine else 1
		if next > State.WHOLESALE_MAX:
			txt(41,y+90,"Najlepszy możliwy kontrakt.",13,MINT)
			continue
		var need := "Poziom %d: −%d%% · firma poz. %d" % [next,int(info.rates[next]),State.LV_WHOLESALE[next]]
		if State.WHOLESALE_STAFF[next] > 0: need += " · %d os." % State.WHOLESALE_STAFF[next]
		var block: String = state.wholesale_block(next,sup)
		if not block.is_empty(): need += "  ·  " + block
		elif not mine and state.wholesale > 0: need = switch_warning()
		txt(41,y+87,need,11,GOLD if not block.is_empty() or (not mine and state.wholesale > 0) else MUTED)
		var label := ("Podpisz" if next == 1 else "Lepszy kontrakt") + " · %d zł" % int(info.fees[next])
		if pending_wholesale == sup*10+next: label = "Tak, zmień hurtownię · %d zł" % int(info.fees[next])
		button(Rect2(41,y+97,398,36),label,"wholesale",sup*10+next,GOLD,not block.is_empty(),14)

func draw_expansion() -> void:
	var target: int = state.expansion_city()
	var name := Cities.name_for(target)
	if state.branch:
		draw_branch_list()
	else:
		box(Rect2(24,272,432,209),PANEL,18)
		eyebrow(43,303,"DRUGI RYNEK" if state.expanded else "DRUGI RYNEK  /  WYBIERZ MIASTO")
		strong(43,339,name if state.expanded else "Gdzie rozwijasz firmę?",27 if state.expanded else 22)
	if state.branch:
		pass
	elif not state.expanded:
		txt(43,364,"Firma poz. %d, dostawczak, %d zleceń, %d zł. Dojazd %d zł." % [State.LV_EXPANSION,State.EXPANSION_JOBS,state.price(State.EXPANSION_COST),state.remote_travel()],13,MUTED)
		var why_exp: String = state.expansion_block()
		if not why_exp.is_empty(): txt(43,400,why_exp,13,GOLD)
		# Bez spełnionych warunków przycisk tylko pokazuje miasta, więc nie świeci na złoto.
		var exp_label := "Wybierz miasto" if why_exp.is_empty() else "Zobacz miasta"
		button(Rect2(43,417,394,45),"%s  ·  %d do wyboru" % [exp_label,state.expansion_options().size()],"region",-1,GOLD if why_exp.is_empty() else PANEL2,false,15)
	else:
		txt(43,368,"Wspólny budżet. Każda baza ma własne zasoby." if state.branch else "Przed otwarciem filii: wspólna ekipa i sprzęt.",15,MUTED)
		txt(43,396,"Dokończ pracę albo oddaj ją wyposażonej ekipie." if state.active and state.crew_until < 0 else "Przełącz bazę, nie zmieniając firmy.",15,MUTED)
		var dest: int = state.home_city if state.away() else target
		button(Rect2(43,417,394,45),"Jedź do: " + Cities.name_for(dest),"visit",dest,MINT,not state.can_visit(dest),16)
	box(Rect2(24,499,432,194),PANEL,18)
	eyebrow(43,531,"AUTOMATYZACJA  /  " + Cities.name_for(state.city_id).to_upper() if state.branch else "FILIA  /  " + name.to_upper())
	if state.branch:
		draw_automation()
	else:
		strong(43,562,"Lokalna baza",24)
		txt(43,590,"Zlecenia w drugim mieście: %d/%d." % [mini(state.away_jobs,State.BRANCH_JOBS),State.BRANCH_JOBS],14,MUTED)
		var why_branch: String = state.branch_block()
		if not why_branch.is_empty(): txt(43,612,why_branch,12,GOLD)
		button(Rect2(43,623,394,46),"Otwórz filię  /  %d zł" % state.price(State.BRANCH_COST),"branch",-1,GOLD,not state.branch_eligible(),16)

func draw_region() -> void:
	eyebrow(24,157,"REGION  /  WOJEWÓDZTWO ZACHODNIOPOMORSKIE")
	strong(24,193,"Miasta dla firmy",28)
	var head := ""
	if not state.expanded: head = "Wybierz drugi rynek. " + (state.expansion_block() if not state.expansion_block().is_empty() else "Koszt %d zł." % state.price(State.EXPANSION_COST))
	elif not state.branch: head = "Drugi rynek: %s. Kolejne miasta po otwarciu filii." % Cities.name_for(state.expansion_city())
	else: head = "Oddział: od %d zł, firma poz. %d." % [State.MORE_BRANCH_COST,State.LV_MORE_BRANCHES]
	txt(24,217,head.left(70),12,GOLD if head.contains("Brak") or head.contains("Najpierw") or head.contains("Potrzeba") or head.contains("poziom") else MUTED)
	var total := Cities.PLAYABLE.size()
	var pages := ceili(float(total)/REGION_PAGE_SIZE)
	region_page = clampi(region_page,0,pages-1)
	var first := region_page*REGION_PAGE_SIZE
	var bases: Array = state.base_cities()
	for c in range(first,mini(first+REGION_PAGE_SIZE,total)):
		var top := 230.0+(c-first)*58.0
		var here: bool = c == state.city_id
		box(Rect2(24,top,432,53),PANEL,14,MINT if here else Color("#42566b"),2 if here else 1)
		strong(40,top+23,Cities.name_for(c),17,MINT if here else TEXT)
		var info := "%s · %d dzielnic" % [Cities.size_label(c),Cities.PLAYABLE[c].zones.size()]
		var ps := Cities.price_scale(c)
		if ps > 1.0: info += " · ceny ×%s" % str(snappedf(ps,0.01))
		var why := ""
		var label := ""
		var act := ""
		var col := MINT
		var off := false
		if c == state.home_city: info = "Siedziba · " + info
		elif c in bases: info = ("Filia · " if c == state.expansion_city() else "Oddział · ") + info
		elif state.expanded and c == state.expansion_city(): info = "Drugi rynek · " + info
		if here:
			label = "Jesteś tu"; off = true; col = PANEL2
		elif c in bases or (state.expanded and c == state.expansion_city()) or c == state.home_city:
			label = "Jedź"; act = "visit"; off = not state.can_visit(c)
			if off and state.active: why = "Najpierw dokończ pracę."
		elif not state.expanded:
			label = "Wybierz"; act = "expansion"; col = GOLD; off = not state.expansion_eligible()
		elif not state.branch:
			label = "Po filii"; off = true; col = PANEL2
		else:
			label = "%d zł" % state.more_branch_cost(c); act = "more_branch"; col = GOLD
			why = state.more_branch_block(c).get_slice(" (",0)
			off = not why.is_empty()
		txt(40,top+43,why if not why.is_empty() else info,11,GOLD if not why.is_empty() else MUTED)
		button(Rect2(336,top+8,108,37),label,act,c,col,off,13)
	if pages > 1:
		button(Rect2(24,640,128,40),"Poprzednia","region_page",-1,PANEL2,region_page == 0,14)
		button(Rect2(328,640,128,40),"Następna","region_page",1,PANEL2,region_page >= pages-1,14)
		center(240,666,"%d / %d" % [region_page+1,pages],15,MUTED)
	button(Rect2(24,692,432,46),"Wróć do bazy","region_back",-1,PANEL2)

func draw_branch_list() -> void:
	box(Rect2(24,272,432,209),PANEL,18)
	eyebrow(43,300,"ODDZIAŁY FIRMY  /  KOLEJNY: OD %d ZŁ · FIRMA POZ. %d" % [State.MORE_BRANCH_COST,State.LV_MORE_BRANCHES])
	var bases: Array = state.base_cities()
	var rows: Array[int] = [state.home_city]
	for c in bases:
		if c != state.home_city and rows.size() < 2: rows.append(c)
	for i in range(rows.size()):
		var c: int = rows[i]
		var y := 312.0+i*38.0
		strong(43,y+22,Cities.name_for(c),16,MINT if c == state.city_id else TEXT)
		var label := "Siedziba" if c == state.home_city else ("Oddział" if c in bases else "Oddział: %d zł" % state.more_branch_cost(c))
		var secs: int = state.branch_crew_seconds(c) if c != state.city_id else 0
		if secs > 0: label += " · pracuje %d s" % secs
		if c in bases or c == state.home_city:
			txt(170,y+22,label,12,MUTED)
		else:
			var why: String = state.more_branch_block(c)
			txt(170,y+15,label,12,MUTED)
			if not why.is_empty(): txt(170,y+31,why.get_slice(" (",0),11,GOLD)
		if c == state.city_id:
			button(Rect2(322,y+2,115,32),"Jesteś tu","",-1,PANEL2,true,12)
		elif c in bases:
			button(Rect2(322,y+2,115,32),"Jedź","visit",c,MINT,not state.can_visit(c),13)
		else:
			button(Rect2(322,y+2,115,32),"Otwórz oddział","more_branch",c,GOLD,not state.more_branch_block(c).is_empty(),11)
	var ry := 312.0+rows.size()*38.0
	var more := "Województwo  ·  oddziały: %d" % (bases.size()-1)
	button(Rect2(43,ry+2,394,32),more,"region",-1,GOLD,false,13)
	var by := ry+38.0+6.0
	if state.boss_unlocked():
		txt(43,by+21,"Tryb prezesa: " + ("włączony" if state.boss_on else ("gotowy do włączenia" if state.boss_ready() else "warunki w zakładce Firma")),12,GOLD)
		button(Rect2(322,by+2,115,32),"Włączony" if state.boss_on else "Wyłączony","toggle_boss",-1,MINT if state.boss_on else PANEL2,not state.boss_on and not state.boss_ready(),12)
	else:
		txt(43,by+14,"Tryb prezesa od poziomu firmy %d (masz %d)." % [State.LV_BOSS,state.firm_level],12,MUTED)
		txt(43,by+31,"Wtedy siedziba pracuje samymi ekipami.",12,MUTED)

func draw_automation() -> void:
	var level: int = state.auto_level
	var target: int = mini(level+1,State.AUTO_MAX_LEVEL)
	var descriptions := ["","Drobne malowanie","Większe malowanie i małe podłogi","Także mieszane remonty i płytki","Wszystkie podłogi i więcej płytek","Wszystkie płytki","Także dachy"]
	strong(43,562,"Automat zleceń · %d/%d" % [level,State.AUTO_MAX_LEVEL] if level > 0 else "Automat zleceń",24)
	if level > 0:
		button(Rect2(303,539,134,30),"Włączony" if state.auto_on else "Wyłączony","toggle_auto",-1,MINT if state.auto_on else PANEL2,false,13)
		txt(43,591,"Przyjmuje oferty, gdy zarządzasz drugim miastem.",14,MUTED)
	if level < State.AUTO_MAX_LEVEL:
		var info := "%d/%d: %s · %ds" % [target,State.AUTO_MAX_LEVEL,descriptions[target],State.AUTO_WAIT[target]]
		var why_auto: String = state.auto_block()
		if not why_auto.is_empty(): info = why_auto
		txt(43,619,info,14 if why_auto.is_empty() else 12,MINT if why_auto.is_empty() else GOLD)
		button(Rect2(43,635,394,40),("Kup automat" if level == 0 else "Ulepsz automat") + " · %d zł" % state.price(State.AUTO_FEES[target]),"buy_auto",-1,GOLD,not state.can_upgrade_auto(),15)
	else:
		txt(43,619,"Budowy domów wybierasz ręcznie.",14,MUTED)


func draw_tools() -> void:
	eyebrow(24,155,"SKLEP  /  ZOSTAW %d ZŁ NA MATERIAŁY" % State.RESERVE)
	strong(24,191,"Narzędzia i wyposażenie",26)
	button(Rect2(24,206,137,45),"Remont","shop_tab",0,MINT if shop_tab == 0 else PANEL2,false,14)
	button(Rect2(172,206,137,45),"Budowa","shop_tab",1,MINT if shop_tab == 1 else PANEL2,false,14)
	button(Rect2(319,206,137,45),"Ekipa","shop_tab",2,MINT if shop_tab == 2 else PANEL2,false,14)
	match shop_tab:
		0:
			var roller: int = state.tool_level(0)
			tool_row(266,"Wałek · poziom %d/%d" % [roller,State.TOOL_MAX_LEVEL],speed_note(roller),"upgrade",-1,state.tool_upgrade_cost(0),roller >= State.TOOL_MAX_LEVEL,false,"Ulepsz")
			gear_row(355,3)
			gear_row(444,2)
			gear_row(533,1)
			gear_row(622,4)
		1:
			gear_row(266,5)
			gear_row(355,6)
			box(Rect2(24,448,432,103),PANEL,14)
			eyebrow(40,476,"BUDOWA DOMÓW")
			txt(40,503,"Betoniarka, laser i 22 reputacji.",16,MUTED)
			txt(40,528,"Budowy na działkach w otwartych dzielnicach.",14,MUTED)
		2:
			if state.crew_kit == 0:
				tool_row(266,"Zestaw pomocnika","Potrzebny do malowania.","equip",-1,state.price(State.KIT_COST),false,not state.helper)
			else:
				tool_row(266,"Zestaw pomocnika · poz. %d/%d" % [state.crew_kit,State.CREW_KIT_MAX],"Kolejny poziom: pomocnik pracuje szybciej.","crew_pro",-1,state.crew_upgrade_cost(),state.crew_kit >= State.CREW_KIT_MAX,false,"Ulepsz")
			txt(39,383,"Do podłóg może używać firmowej pilarki.",15,MUTED)
			gear_row(444,7)
	button(Rect2(24,727,432,48),"Wróć na mapę","city",-1,PANEL2)

func gear_row(y: float,id: int) -> void:
	for g in State.GEAR:
		if g.id == id:
			var level: int = state.tool_level(id)
			if level == 0:
				var need: int = state.gear_level(id)
				if state.firm_level < need:
					tool_row(y,g.name,"Od poziomu firmy %d" % need,"gear",id,state.price(g.cost),false,true)
				else:
					tool_row(y,g.name,g.desc,"gear",id,state.price(g.cost),false,id == 7 and not state.crew_ready())
			else:
				var reason := "Poziom %d/%d  ·  %s" % [level,State.TOOL_MAX_LEVEL,speed_note(level)]
				tool_row(y,g.name,reason,"gear_pro",id,state.tool_upgrade_cost(id),level >= State.TOOL_MAX_LEVEL,false,"Ulepsz")
			return

func speed_note(level: int) -> String:
	var now := roundi((float(State.TOOL_SPEEDS[level])-1.0)*100.0)
	if level >= State.TOOL_MAX_LEVEL: return "Praca szybsza o %d%%" % now
	var next := roundi((float(State.TOOL_SPEEDS[level+1])-1.0)*100.0)
	return "Następny poziom: szybciej o %d%%" % next

func tool_row(y: float, name: String, reason: String, action: String, id: int, cost: int, own: bool, locked := false, verb := "") -> void:
	box(Rect2(24,y,432,80),PANEL,14)
	strong(39,y+28,name,17)
	txt(39,y+58,reason,12,MUTED)
	var label := "%d zł" % cost if verb.is_empty() else "%s %d zł" % [verb,cost]
	if own: label = "Poziom maks." if not verb.is_empty() else "Kupiono"
	elif locked: label = "Zablokowane"
	button(Rect2(315,y+12,129,52),label,action,id,GOLD,own or locked or not state.can_spend(cost),12)

# ---------------------------------------------------------------------------
# v0.33: samouczek. Karty z podświetleniem pokazują się raz, w chwili gdy
# gracz pierwszy raz trafia na daną funkcję. Pełny opis gry: Opcje -> Pomoc.
const COACH_FILE = "user://crew_tutorial.json"
const START_COACH := ["map","board","detail","play","invoice","after_first"]
var coach_on := true
var coach_key := ""
var coach_seen: Dictionary = {}
var coach_skip := false
var coach_hits: Array = []
var help_page := -1

func coach_load() -> void:
	var d := read_data(COACH_FILE)
	coach_seen = d.get("seen",{}) if d.get("seen",{}) is Dictionary else {}
	coach_skip = bool(d.get("skip",false))

func coach_save() -> void:
	if qa or not coach_on: return
	write_data(COACH_FILE,{"seen":coach_seen,"skip":coach_skip})

# Gracze z wcześniejszych wersji nie dostają kart startowych ani awansów,
# które już mają za sobą.
func coach_init_career() -> void:
	var key := "init_%d" % state.home_city
	if coach_seen.has(key): return
	coach_seen[key] = true
	for n in range(2,state.firm_level+1): coach_seen["lv%d_%d" % [n,state.home_city]] = true
	if state.jobs_done > 0:
		for k in START_COACH: coach_seen[k] = true
	coach_save()

func coach_level_key() -> String:
	for n in range(2,state.firm_level+1):
		var key := "lv%d_%d" % [n,state.home_city]
		if not coach_seen.has(key): return key
	return ""

func coach_next() -> String:
	if not has_career or screen in ["profile","company_input","reset","help","about"]: return ""
	var city_calm: bool = screen == "city" and sheet_mode.is_empty()
	var want: Array[String] = []
	if not coach_skip:
		if city_calm and state.jobs_done == 0 and not state.active: want.append("map")
		if screen == "city" and sheet_mode == "board" and sheet_progress >= 1.0 and state.jobs_done == 0: want.append("board")
		if screen == "city" and sheet_mode == "detail" and sheet_progress >= 1.0 and state.jobs_done == 0 and not state.active: want.append("detail")
		if screen == "play" and state.jobs_done == 0 and not state.ready_to_invoice(): want.append("play")
		if screen == "play" and state.jobs_done == 0 and state.ready_to_invoice(): want.append("invoice")
		if city_calm and state.jobs_done >= 1 and not state.active: want.append("after_first")
	if screen == "play" and state.helper and not state.ready_to_invoice(): want.append("helper")
	if screen == "base": want.append("base")
	if screen == "rank": want.append("rank")
	if screen == "region": want.append("region")
	if screen == "city" and sheet_mode == "board" and sheet_progress >= 1.0 and state.jobs_done >= 2 and state.offers().is_empty(): want.append("empty")
	if city_calm and not state.rival_taken.is_empty(): want.append("rival")
	if screen == "city" and state.boss_here(): want.append("boss_view")
	if screen == "base" and state.boss_ready() and not state.boss_on: want.append("boss_ready")
	if (city_calm or screen == "base") and state.jobs_done > 0:
		var lv := coach_level_key()
		if not lv.is_empty(): want.append(lv)
	for k in want:
		if not coach_seen.has(k): return k
	return ""

func coach_update() -> void:
	if not coach_on or qa: return
	if coach_key.is_empty() and has_career and not state.alerts.is_empty() and screen not in ["profile","company_input","reset"]:
		coach_key = "alert"
	if coach_key.is_empty(): coach_key = coach_next()

func coach_text(key: String) -> Array:
	if key == "alert":
		if state.alerts.is_empty(): return ["",""]
		return [str(state.alerts[0].get("title","")),str(state.alerts[0].get("text",""))]
	match key:
		"map": return ["Witaj w firmie!","To mapa Twojego miasta. Pinezki z kwotą to zlecenia od klientów. Dotknij „Oferty” na dole, żeby zobaczyć listę."]
		"board": return ["Rynek zleceń","Tu są wszystkie oferty. Dotknij zlecenia: zobaczysz przychód, koszt materiałów i zarobek. Oferty znikają po chwili, a nowe przychodzą co turę (ok. 1 min)."]
		"detail": return ["Szczegóły zlecenia","Na górze przychód, niżej koszty. Przycisk na dole przyjmuje zlecenie: płacisz za materiały i jedziesz na budowę."]
		"play": return ["Budowa","Dotknij zadania na liście: pójdziesz tam i zaczniesz pracę. Zadania w tym samym pokoju idą po kolei. Dotknięcie podłogi tylko przesuwa postać."]
		"invoice": return ["Wszystko gotowe!","Oddaj zlecenie klientowi i odbierz pieniądze. Dobra robota podnosi reputację w tej dzielnicy."]
		"after_first": return ["Reputacja i dzielnice","Każde zlecenie daje reputację (REP). Szare dzielnice wykupisz w Bazie albo dotykając nazwy na mapie. Każda dzielnica to więcej ofert. Pełny opis gry znajdziesz w Opcje → Pomoc."]
		"helper": return ["Twoja ekipa","„Zleć”: ekipa robi zadanie sama, a Ty możesz robić inne. „Pomóż”: robicie razem, szybciej. Każda osoba w ekipie przyspiesza pracę."]
		"base": return ["Baza firmy","Zakładki: Firma (awans i poziomy), Ekipa (ludzie i szkolenia), Garaż (auto), Hurtownia (tańsze materiały), Ekspansja (inne miasta), Dzielnice i Finanse."]
		"rank": return ["Ranking i rywale","Tu widać reputację Twojej firmy i rywali w każdej dzielnicy. Silniejszy rywal częściej zabiera zlecenia. Kampania obniża jego reputację, ale kosztuje gotówkę i Twoje REP. Możesz prowadzić kilka kampanii naraz, każdą przeciw innej firmie."]
		"region": return ["Województwo","Lista 20 miast. Możesz wybrać drugi rynek, jechać tam do pracy albo otworzyć oddział. Szary przycisk mówi, czego jeszcze brakuje."]
		"empty": return ["Brak zleceń","To normalne: przy małej liczbie dzielnic czasem nic nie ma. Poczekaj na nową turę albo wykup kolejną dzielnicę, żeby ofert było więcej."]
		"boss_ready": return ["Możesz zostać prezesem!","Wszystkie bazy mają automat na maksa. W zakładce Firma włączysz tryb prezesa: ekipy same biorą zlecenia, a Ty walczysz o dzielnice."]
		"boss_view": return ["Tryb prezesa","Nie widzisz już pojedynczych zleceń. Kolor dzielnicy to firma, która w niej prowadzi, a mocniejszy kolor oznacza większą przewagę. Dotknij dzielnicy: ranking, kampania, a dzielnicę z kłódką możesz wykupić. Filie i oddziały otwierasz jak dotąd w Baza → Ekspansja."]
		"rival": return ["Rywal zabrał zlecenie","Konkurencja też walczy o klientów. Pinezka „Zabrał” pokazuje, gdzie. Przyjmuj oferty szybko i buduj reputację, a rywale będą zabierać rzadziej."]
	if key.begins_with("lv"):
		var n := int(key.substr(2).get_slice("_",0))
		var perks := ""
		for p in State.LV_PERKS[clampi(n,1,State.LV_MAX)]: perks += ("" if perks.is_empty() else " · ") + str(p)
		return ["Nowe! Poziom %d: %s" % [n,State.LV_NAMES[clampi(n,1,State.LV_MAX)]],"Odblokowane: %s. Szczegóły w Bazie i w Opcje → Pomoc." % perks]
	return ["",""]

func coach_target(key: String) -> Rect2:
	var w := map_view.size.x
	var h := map_view.size.y
	var segment := (w-48)/4.0
	match key:
		"map", "empty", "boss_view": return Rect2(24+segment,h-85,segment,62)
		"board", "detail": return sheet_area
		"play", "helper":
			var n: int = state.progress.size()
			var stride := 31 if n > 4 else 46
			return Rect2(24,600,432,stride*n)
		"invoice": return Rect2(24,669,432,65)
		"after_first": return Rect2(24,h-85,segment,62)
		"base": return Rect2(24,168,432,86)
		"rival": return Rect2(18,96,92,42)
	return Rect2()

func draw_coach() -> void:
	coach_hits.clear()
	if coach_key.is_empty(): return
	var area := Rect2(-position,get_viewport_rect().size.max(SCREEN)) if screen != "city" else Rect2(Vector2.ZERO,map_view.size)
	var target := coach_target(coach_key)
	var dim := Color(0,0,0,.58)
	if target.has_area():
		var t := target.grow(6)
		draw_rect(Rect2(area.position,Vector2(area.size.x,t.position.y-area.position.y)),dim)
		draw_rect(Rect2(Vector2(area.position.x,t.end.y),Vector2(area.size.x,area.end.y-t.end.y)),dim)
		draw_rect(Rect2(Vector2(area.position.x,t.position.y),Vector2(t.position.x-area.position.x,t.size.y)),dim)
		draw_rect(Rect2(Vector2(t.end.x,t.position.y),Vector2(area.end.x-t.end.x,t.size.y)),dim)
		box(t,Color.TRANSPARENT,12,GOLD,3)
	else:
		draw_rect(area,dim)
	var texts := coach_text(coach_key)
	var x := 24.0 if screen != "city" else 16.0
	var cw := (432.0 if screen != "city" else map_view.size.x-32.0)
	var lines := wrap_words(str(texts[1]),cw-40,15)
	var ch := 70.0+lines.size()*21.0+56.0
	var bottom_space := (area.end.y if screen != "city" else map_view.size.y)
	var y := 96.0
	if not target.has_area() or target.get_center().y < bottom_space*.5:
		y = minf(bottom_space-ch-20.0,maxf(target.end.y+18.0,96.0)) if target.has_area() else (bottom_space-ch)*.5
	else:
		y = maxf(96.0 if screen == "city" else 140.0,target.position.y-ch-18.0)
	var card := Rect2(x,y,cw,ch)
	box(card,Color("#14273af8"),18,GOLD,2)
	var alert: Dictionary = state.alerts[0] if coach_key == "alert" and not state.alerts.is_empty() else {}
	eyebrow(x+20,y+28,("WYMAGA DECYZJI" if alert.has("alt") else "WAŻNE") if not alert.is_empty() else ("SAMOUCZEK" if coach_key in START_COACH else "PODPOWIEDŹ"))
	strong(x+20,y+56,str(texts[0]),20,Color("#f87171") if str(alert.get("id","")) == "claim" else TEXT)
	for i in range(lines.size()): txt(x+20,y+82+i*21,lines[i],15,TEXT)
	var by := y+ch-52
	if not alert.is_empty():
		var main := Rect2(x+cw-210,by,190,40)
		button(main,str(alert.get("ok","Rozumiem")),"coach_ok",-1,GOLD,false,14)
		coach_hits.append([main,"alert_ok"])
		if alert.has("alt"):
			var alt := Rect2(x+20,by,cw-250,40)
			button(alt,str(alert.alt),"coach_skip",-1,PANEL2,false,13)
			coach_hits.append([alt,"alert_alt"])
		hits.clear()
		return
	var ok := Rect2(x+cw-150,by,130,40)
	button(ok,"Rozumiem","coach_ok",-1,GOLD,false,15)
	coach_hits.append([ok,"ok"])
	if coach_key in START_COACH:
		var skip := Rect2(x+20,by,170,40)
		button(skip,"Pomiń samouczek","coach_skip",-1,PANEL2,false,13)
		coach_hits.append([skip,"skip"])
	# Karta zasłania resztę: przyciski gry pod nią nie działają.
	hits.clear()

func coach_tap(p: Vector2) -> void:
	for h in coach_hits:
		if h[0].has_point(p):
			play(sfx_click)
			if h[1] in ["alert_ok","alert_alt"]:
				state.resolve_alert(h[1] == "alert_ok")
				coach_key = ""
				save_game()
				queue_redraw()
				return
			if h[1] == "skip":
				coach_skip = true
				for k in START_COACH: coach_seen[k] = true
			coach_seen[coach_key] = true
			coach_key = ""
			coach_save()
			queue_redraw()
			return

# ---------------------------------------------------------------------------
# Pomoc: opis wszystkich funkcji gry (Opcje -> Pomoc).
const HELP := [
	["Zlecenia i mapa","Pinezki z kwotą na mapie to zlecenia. Listę otwiera „Oferty”. Każda oferta pokazuje przychód, koszt materiałów, dojazd i zarobek. Nowe oferty przychodzą co turę (ok. 1 min), a stare znikają. Im więcej masz dzielnic, tym więcej ofert. Czasem przez chwilę nie ma nic: wtedy czekaj albo wykup kolejną dzielnicę. Fioletowe „Z polecenia” to zlecenia od zadowolonych klientów."],
	["Praca na budowie","Dotknij zadania, żeby pójść i pracować. Zadania w jednym pokoju idą po kolei, w różnych pokojach można równolegle. Gdy wszystko ma 100%, oddaj zlecenie klientowi i odbierz zapłatę. Lepsze narzędzia ze sklepu przyspieszają pracę."],
	["Ekipa i pracownicy","Od poziomu 2 zatrudnisz pomocnika w Bazie (Ekipa). „Zleć”: ekipa robi zadanie sama. „Pomóż”: robicie razem, szybciej. Każda kolejna osoba przyspiesza ekipę o 35%. Zestaw do malowania pozwala ekipie malować samodzielnie. Szkolenia podnoszą tempo i jakość. Ekipę możesz też wysłać na całe zlecenie bez Ciebie."],
	["Reputacja i dzielnice","Każde zlecenie daje reputację (REP) w firmie i w dzielnicy. Wysoka reputacja w dzielnicy daje polecenia i lepsze oferty. Szare dzielnice wykupisz w Bazie (Dzielnice) albo dotykając nazwy na mapie. Niektóre wymagają sprzętu albo wyszkolonej ekipy."],
	["Rywale i kampanie","Każde miasto ma firmy rywali. Rywal może zabrać ofertę z tablicy, częściej tam, gdzie ma więcej reputacji niż Ty. Widać to w komunikacie i na mapie („Zabrał”). W Rankingu sprawdzisz siłę rywali. Od poziomu 3 możesz prowadzić kampanie, które obniżają ich reputację. Kampania kosztuje gotówkę i REP Twojej firmy (także gdy się nie uda). Naraz możesz prowadzić kilka kampanii, ale każdą przeciw innej firmie. Groźny rywal goni Cię tam, gdzie jesteś najsilniejszy."],
	["Sprzęt, auto, hurtownia","Sklep: narzędzia odblokowują nowe roboty (podłogi, płytki, dachy, budowy) i przyspieszają pracę. Garaż: dostawczak skraca dojazdy i przyspiesza ekipę. Hurtownia daje rabat na materiały, a wyższe poziomy wymagają więcej ludzi w firmie."],
	["Poziomy firmy","W Bazie, zakładka „Firma”, awansujesz za reputację i gotówkę: awans zużywa REP. 1: pracujesz sam. 2: pomocnik, auto, hurtownia. 3: reszta sprzętu, wyjazdy, kampanie, do 3 osób. 4: filia, automat zleceń, do 6 osób. 5: oddziały w województwie, budowy domów, druga i trzecia ekipa. 6: tryb prezesa."],
	["Finanse","Zakładka „Finanse” w Bazie pokazuje przychody, koszty i wynik tygodnia. Pracownicy dostają pensje co tydzień. Kredyt weźmiesz sam (limit rośnie z poziomem firmy, koszt 18%), a nadpłacisz go z wolnej gotówki. Gdy na koniec tygodnia brakuje pieniędzy, bank sam daje drogi debet (30%) i pokazuje komunikat. Rata idzie tylko z wolnej gotówki: jak jej brak, rata przesuwa się na później. Reklamacja klienta wymaga decyzji: poprawka za gotówkę albo odmowa za REP i ocenę 1★. Pilnuj, żeby zlecenia dawały zysk po kosztach."],
	["Tryb prezesa","Na poziomie 6, gdy każda baza firmy ma automat zleceń na maksymalnym poziomie, włączysz tryb prezesa (Baza → Firma). Ekipy same biorą zlecenia, a mapa pokazuje całe dzielnice w kolorze firmy, która w nich prowadzi. Twoim zadaniem jest walka o dzielnice: reputacja i kampanie przeciw rywalom. Dzielnice z kłódką wykupisz, dotykając ich na mapie albo w Baza → Dzielnice. Nowe filie i oddziały otwierasz w Baza → Ekspansja. Kolejne narzędzia prezesa pojawią się w następnych wersjach."],
	["Województwo i oddziały","Od poziomu 3 możesz pracować w innym mieście (Baza → Ekspansja → Województwo). Od poziomu 4 otworzysz filię, a od poziomu 5 kolejne oddziały. Ekipy w oddziałach pracują same, a automat zleceń bierze dla nich oferty. Na poziomie 6 tryb prezesa: siedziba pracuje samymi ekipami."],
]

func draw_help() -> void:
	box(Rect2(24,150,432,650),PANEL,19)
	eyebrow(44,184,"POMOC")
	if help_page < 0:
		strong(44,220,"Jak grać",30)
		for i in range(HELP.size()):
			button(Rect2(44,236+i*49,392,43),str(HELP[i][0]),"help_page",i,PANEL2,false,15)
		button(Rect2(44,736,190,46),"Podpowiedzi od nowa","coach_reset",-1,PANEL2,false,13)
		button(Rect2(246,736,190,46),"Wróć","cancel",-1,MINT,false,15)
		return
	var page: Array = HELP[clampi(help_page,0,HELP.size()-1)]
	strong(44,220,str(page[0]),26)
	var lines := wrap_words(str(page[1]),380,16)
	for i in range(lines.size()): txt(44,258+i*24,lines[i],16,TEXT)
	button(Rect2(44,736,120,46),"‹ Wstecz","help_page",help_page-1 if help_page > 0 else -1,PANEL2,false,14)
	button(Rect2(180,736,120,46),"Lista","help_page",-1,PANEL2,false,14)
	button(Rect2(316,736,120,46),"Dalej ›","help_page",help_page+1,MINT,help_page >= HELP.size()-1,14)

# ---------------------------------------------------------------------------
# Marka Wosprout Games: ekran "O grze i kontakt" w Opcjach.
const BRAND_EMAIL := "wosproutgames@gmail.com"
const BRAND_LOGO = preload("res://art/wosprout_logo.webp")
var splash_t := 0.0

# Krótka plansza z logo przy uruchomieniu (dotknięcie ją pomija).
func draw_splash() -> void:
	var area := Rect2(-position,get_viewport_rect().size.max(SCREEN))
	draw_rect(area,Color("#001119"))
	var a := clampf(minf(splash_t/0.35,1.0),0.0,1.0)
	var size := 300.0
	draw_texture_rect(BRAND_LOGO,Rect2(Vector2(240-size*.5,400-size*.5),Vector2(size,size)),false,Color(1,1,1,a))
	center(240,620,"przedstawia",15,Color(MUTED.r,MUTED.g,MUTED.b,a))
	center_bold(240,660,"Od Wałka do Ekipy",26,Color(1,1,1,a))
const BRAND_FACEBOOK := "https://www.facebook.com/share/1CoB91YdkB/"
const BRAND_PLAY := "https://play.google.com/store/apps/developer?id=Wosprout+Games"
const BRAND_PRIVACY := "https://prz3m0.github.io/polityka-prywatnosci/"

func draw_about() -> void:
	box(Rect2(24,150,432,600),PANEL,19)
	draw_texture_rect(BRAND_LOGO,Rect2(344,160,96,96),false)
	eyebrow(44,184,"O GRZE")
	strong(44,222,"Od Wałka do Ekipy",28)
	txt(44,252,"Gra studia Wosprout Games",16,GOLD)
	var lines := wrap_words("Prosta gra o rozwijaniu firmy remontowej w miastach województwa zachodniopomorskiego. Mapy: BDOT10k, GUGiK. Masz pomysł albo znalazłeś błąd? Napisz do nas!",380,15)
	for i in range(lines.size()): txt(44,286+i*22,lines[i],15,TEXT)
	var y := 300.0+lines.size()*22.0
	strong(44,y,"Kontakt: " + BRAND_EMAIL,15,MINT)
	y += 22
	button(Rect2(44,y,392,46),"Napisz e-mail","open_link",3,MINT,false,15)
	y += 56
	if not BRAND_FACEBOOK.is_empty():
		button(Rect2(44,y,392,46),"Facebook: Wosprout Games","open_link",0,PANEL2,false,15)
		y += 56
	button(Rect2(44,y,392,46),"Nasze gry w Google Play","open_link",1,PANEL2,false,15)
	y += 56
	button(Rect2(44,y,392,46),"Polityka prywatności","open_link",2,PANEL2,false,15)
	button(Rect2(44,688,392,46),"Wróć","shop",-1,GOLD,false,15)

const RIVAL_TINTS := [Color("#efb3a7"),Color("#d9c5f2"),Color("#b9ddf5"),Color("#f6d38a")]
func leader_tint(id: int) -> Color:
	if id < 0: return MINT
	return RIVAL_TINTS[id % RIVAL_TINTS.size()]
