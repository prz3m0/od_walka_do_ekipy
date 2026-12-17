extends RefCounted
const JOBS = [
	{"name":"Odświeżenie kawalerki", "client":"Słoneczna 8", "pay":380, "rep":1, "gate":0, "tasks":[["Zabezpiecz podłogę",0,2.4],["Pomaluj salon",0,5.6]]},
	{"name":"Mieszkanie po najmie", "client":"Klonowa 4", "pay":560, "rep":2, "gate":0, "tasks":[["Przygotuj ściany",1,3.4],["Pomaluj sypialnię",1,6.4]]},
	{"name":"Remont na dwa pokoje", "client":"Parkowa 12", "pay":950, "rep":3, "gate":2, "tasks":[["Pomaluj salon",0,12.0],["Zabezpiecz podłogę",1,3.8],["Pomaluj sypialnię",1,6.5]]},
	{"name":"Lokal na otwarcie", "client":"Rzemieślnicza 6", "pay":1480, "rep":4, "gate":4, "tasks":[["Przygotuj salę",0,5.0],["Pomaluj salę",0,13.5],["Przygotuj zaplecze",1,5.6],["Pomaluj zaplecze",1,11.0]]}
]
const Layout = preload("res://city_layout.gd")
const Cities = preload("res://city_catalog.gd")
const DEFAULT_COMPANY := "Moja ekipa"
const LADDER_COST := 890
const RENOVATION_COST := 1550
const RESERVE := 185
const HIRE_MIN_REP := 5
const GEAR := [
	{"id":1,"name":"Drabina i podest","desc":"Dostęp do prac na wysokości.","cost":LADDER_COST},
	{"id":3,"name":"Pilarka i wyrzynarka","desc":"Wymiana paneli i listew.","cost":980},
	{"id":2,"name":"Przecinarka do płytek","desc":"Glazura i terakota.","cost":RENOVATION_COST},
	{"id":4,"name":"Zestaw dekarski","desc":"Wkrętarka, nożyce i uprząż.","cost":2200},
	{"id":5,"name":"Betoniarka","desc":"Fundamenty i prace murarskie.","cost":3600},
	{"id":6,"name":"Niwelator laserowy","desc":"Pomiary i budowa domów.","cost":1750},
	{"id":7,"name":"Zestaw fachowy dla ekipy","desc":"Własne narzędzia do nowych fachów.","cost":1750}
]
# Szczecin ma 10 dzielnic, więc progi sięgają dalej.
const ZONE_FEES := [0,1000,2500,2700,3400,4300,5200,6200,7400,8800,9800,10900,12000,13200,14500,15800]
const ZONE_REP := [0,7,16,19,23,29,34,40,46,52,58,64,70,77,84,91]
const ZONE_JOBS := [0,4,9,12,16,21,26,32,38,45,52,59,66,74,82,90]
const TRADES := ["Malowanie","Podłogi","Płytki","Dachy","Budowa domów"]
const WINDOW := 64.0
# v0.19: wszystkie prace trwają 2x dłużej (ręczne, pomocnik i wysłana ekipa).
const WORK_TIME_SCALE := 2.0
const SAVE_VERSION := 14
const CAMPAIGN_UPGRADE := [0,900,1750,2950,4400,6200,8500]
const CAMPAIGN_FEE := [0,220,440,680,900,1150,1400]
const CAMPAIGN_ODDS := [0,58,70,82,86,90,94]
const CAMPAIGN_IMPACT := [0,3,7,13,18,24,30]
const CAMPAIGN_MAX := 6
# Kampania kosztuje też reputację firmy (płacisz nawet, gdy się nie uda).
const CAMPAIGN_REP := [0,4,6,9,12,15,18]
const AUTO_COST := 1500
const AUTO_FEES := [0,AUTO_COST,2300,3600,5200,7400,9800]
const AUTO_WAIT := [0,30,15,5,5,4,3]
const AUTO_MAX_LEVEL := 6
const RIVAL_NAMES := ["Solidny Fach","Remont Patrol","Metr i Młotek","Brygada Nova","Majster Projekt","Pion i Poziom","Kąt Prosty","Dom na Tip-Top"]
const REFERRAL_WINDOW := 180.0
# v0.21: dominacja w dzielnicy dopiero od 100 REP (wcześniej 50).
const DOMINANCE := 100
const TOWN_RIVAL_NAMES := ["Fachowcy z Rynku","Ekipa Pomorska","Wałek i Spółka","Remonty Bryza","Murarz Plus","Złota Kielnia","Dobry Tynk","Bud-Mistrz","Farba i Fuga","Nowy Dach"]
const EXTRA_RIVAL_NAMES := ["Odra Remonty","Portowa Ekipa","Pędzel Północ","Baszta Bud"]
const RIVAL_DISTRICT_LAG := [2,6,4,8]
const RIVAL_CITY_LAG := [3,8,5,10]
const RIVAL_CITY_COEF := [.23,.44,.33,.5]
const RIVAL_TOTAL_LAG := [3,9,6,11]
const RIVAL_TOTAL_COEF := [.28,.55,.4,.6]
const RIVAL_CAP := 160
const RIVAL_CAMPAIGN_CHANCE := 12
const CAMPAIGN_SHOW := 96.0
var rivals_grow := true
const REFERRAL_RADIUS := 215.0
const VAN_COST := 1800
const VAN_UPGRADE := 2450
# v0.19: dwa razy więcej poziomów ulepszeń.
const VAN_MAX_LEVEL := 4
const VAN_UPGRADES := [0,0,VAN_UPGRADE,3900,5900]
const VAN_CREW_FACTORS := [1.0,1.0,0.85,0.75,0.65]
const VAN_COMMUTE := [1.0,1.0,0.65,0.50,0.35]
const LOCAL_TRAVEL := 55
const VAN_CREW_FACTOR := 0.85
const VAN_REP := 5
const EXPANSION_COST := 1450
const EXPANSION_REP := 9
const EXPANSION_JOBS := 5
const BRANCH_COST := 1900
const BRANCH_JOBS := 3
const COMMUTE := 110
const WHOLESALE_FEES := [0,450,1050,2100,3800]
const WHOLESALE_REP := [0,4,12,20,28]
const WHOLESALE_RATES := [0,12,22,28,33]
const WHOLESALE_MAX := 4
# v0.20: hurtownie są lokalne. Lepszy kontrakt wymaga większej firmy (ludzi w ekipach).
const WHOLESALE_STAFF := [0,0,1,3,5]
const TUTORIAL_LOTS := [3,4,9,7]
const TRADE_TOOLS := [[],[3],[2],[1,4],[5,6]]
const PAINT_ROOMS := [
	["Pokój"], ["Pokój dzienny","Sypialnia"], ["Kuchnia"], ["Łazienka"],
	["Kuchnia","Pokój"], ["Łazienka","Kuchnia"]
]
const LOT_START := 4
const LEGACY_KINDS := [0, 1, 0, 0, 1, 1, 1, 1, 1, 2, 0, 1, 0, 0, 0, 0, 1, 1, 0, 2, 3, 3, 3, 3, 1, 3, 3, 3, 3, 2, 3, 3, 3, 1, 3, 3, 3, 3, 1, 3]
const HIRE_COST = 900
const UPGRADE_COST = 790
const KIT_COST = 680
const CREW_PRO_COST = 950
const CREW_KIT_MAX := 4
const CREW_KIT_COSTS := [0,0,CREW_PRO_COST,1700,2700]
const STAFF_MAX := 12
# v0.22: druga i trzecia ekipa w jednej bazie (co 6 osób), więcej ludzi w siedzibie,
# kolejne oddziały w innych miastach i tryb prezesa (same ekipy w siedzibie).
const CREW_SPLIT := 6
const SIDE_CREW_SIZE := 3
const HOME_STAFF_EARLY := 3
const MORE_BRANCH_COST := 6500
const MORE_BRANCH_REP := 120
const BOSS_REP := 300
const BOSS_BRANCHES := 3
const TOOL_MAX_LEVEL := 4
const TOOL_SPEEDS := [1.0,1.0,1.45,1.75,2.10]
var city_id := 0
var home_city := 0
var van := false
var home_van_level := 0
var branch_van_level := 0
var extra_branches: Array[int] = []
var branch_vans: Dictionary = {}
var side_crews: Array = []
var boss_on := false
var legacy_districts := false
var wholesale := 0
# Hurtownia, z którą firma ma kontrakt w bieżącym mieście; legacy_wholesale to dawny wspólny kontrakt.
var supplier := 0
var legacy_wholesale := 0
var expanded := false
var branch := false
var away_jobs := 0
var travel_paid := 0
var last_travel := 0
var city_records: Dictionary = {}
var referral: Dictionary = {}
var referral_count := 0
var jobs_since_referral := 0
var last_new_referral := -1
var company_name := DEFAULT_COMPANY
var layout: Script = Layout
var gear: Array[int] = []
var pro_tools: Array[int] = []
# Poziomy 3-4 narzędzi: str(id) -> poziom (id 0 = wałek).
var tool_tiers: Dictionary = {}
var unlocked: Array[int] = [0]
var legacy_active := false
var original_details: Dictionary = {}
var career_seed := (randi() & 0x7fffffff) + 1
var market_wave := -1
var market: Dictionary = {}
var material_paid := 0
var last_material := 0
var ladder := false
var renovation := false
var market_time := 0.0
var jobs_done := 0
var last_closed: Dictionary = {}
var detail_cache: Dictionary = {}
var job: int = -1
var completed: Array[int] = []
var cash: int = 260
var reputation: int = 0
var helper: bool = false
var crew_kit: int = 0
var upgraded: bool = false
var active: bool = false
var progress: Array[float] = []
var parallel_time: float = 0.0
var staff := 0
var local_rep := 0
var district_points: Dictionary = {}
var rival_wins: Dictionary = {}
var rival_losses: Dictionary = {}
var campaign_waves: Dictionary = {}
var campaign_level := 0
var campaigns: Array = []
var rival_growth_wave := -1
var rival_wave := -1
var rival_steps := 0
# v0.32: rzadszy rynek. Stare testy (WALEK_TEST_LEVEL) sprawdzają mechaniki na
# dawnym, stałym rynku 2-3 ofert, więc tam jest wyłączony.
var sparse_market := true
var rival_taken: Array = [] # v0.32: zlecenia zabrane przez rywali w tej turze ofert (tylko do pokazania)
var auto_level := 0
var auto_last_finish := -1.0
var auto_on := false
var crew_until := -1.0
var branch_events: Array[String] = []

func use_city(id: int) -> bool:
	if not load_city_layout(id): return false
	home_city = id
	return true

func load_city_layout(id: int) -> bool:
	if not Cities.valid(id): return false
	var path: String = Cities.PLAYABLE[id].layout
	var resource := load(path) as Script if id != 0 else Layout
	if resource == null: return false
	city_id = id
	layout = resource
	detail_cache.clear()
	market_wave = -1
	return true

func away() -> bool:
	return city_id != home_city

var expansion_pick := -1

func expansion_city() -> int:
	if Cities.valid(expansion_pick) and expansion_pick != home_city: return expansion_pick
	return Cities.expansion_for(home_city)

func expansion_options() -> Array[int]:
	var out: Array[int] = []
	for c in range(Cities.PLAYABLE.size()):
		if c != home_city: out.append(c)
	return out

func other_city() -> int:
	return home_city if away() else expansion_city()

func branch_cities() -> Array[int]:
	var out: Array[int] = []
	if branch: out.append(expansion_city())
	for c in extra_branches:
		if c not in out and c != home_city: out.append(c)
	return out

func base_cities() -> Array[int]:
	var out: Array[int] = [home_city]
	out.append_array(branch_cities())
	return out

func other_bases() -> Array[int]:
	var out: Array[int] = []
	for c in base_cities():
		if c != city_id: out.append(c)
	return out

func city_van_level(c: int) -> int:
	if c == home_city: return maxi(home_van_level,int(van))
	if c == expansion_city(): return branch_van_level
	return int(branch_vans.get(str(c),0))

func set_van_level(level: int) -> void:
	if not away():
		home_van_level = level
		van = true
	elif city_id == expansion_city(): branch_van_level = level
	else: branch_vans[str(city_id)] = level

func van_level() -> int:
	if away() and branch: return city_van_level(city_id)
	return maxi(home_van_level,int(van))

func more_branch_options() -> Array[int]:
	var out: Array[int] = []
	if not branch: return out
	for c in range(Cities.PLAYABLE.size()):
		if c != home_city and c not in branch_cities(): out.append(c)
	return out

func more_branch_block(c: int) -> String:
	if c not in more_branch_options(): return "Niedostępne."
	if firm_level < LV_MORE_BRANCHES: return level_note(LV_MORE_BRANCHES)
	return cash_block(more_branch_cost(c))

func more_branch_cost(c: int) -> int:
	return roundi(MORE_BRANCH_COST*Cities.price_scale(c)/10.0)*10

func buy_more_branch(c: int) -> bool:
	if not more_branch_block(c).is_empty(): return false
	cash -= more_branch_cost(c)
	extra_branches.append(c)
	branch_events.append("Nowy oddział: %s" % Cities.name_for(c))
	return true

func boss_needed_branches() -> int:
	return mini(BOSS_BRANCHES,Cities.PLAYABLE.size()-1)

func boss_unlocked() -> bool:
	return firm_level >= LV_BOSS

# v0.33: tryb prezesa wymaga maksymalnego automatu w każdej bazie firmy.
func base_auto_level(c: int) -> int:
	if c == city_id: return auto_level
	var e: Dictionary = city_records.get(str(c),{}).get("equipment",{})
	return clampi(int(e.get("auto_level",int(bool(e.get("auto_bought",false))))),0,AUTO_MAX_LEVEL)

func boss_checklist() -> Array:
	var out: Array = [["Poziom firmy %d (masz %d)" % [LV_BOSS,firm_level],firm_level >= LV_BOSS]]
	for c in base_cities():
		var lvl := base_auto_level(c)
		out.append(["Automat zleceń: %s %d/%d" % [Cities.name_for(c),lvl,AUTO_MAX_LEVEL],lvl >= AUTO_MAX_LEVEL])
	return out

func boss_ready() -> bool:
	for row in boss_checklist():
		if not bool(row[1]): return false
	return true

# Kto prowadzi w dzielnicy: -1 = Ty, 0.. = rywal. Zwraca [lider, jego REP, przewaga].
func district_top(z: int) -> Array:
	var best := -1
	var best_rep := district_rep(z)
	var second := -1
	for r in rival_ids():
		var v := rival_district_rep(z,r)
		if v > best_rep:
			second = best_rep
			best = r
			best_rep = v
		elif v > second: second = v
	return [best,best_rep,best_rep-maxi(0,second)]

func boss_here() -> bool:
	return boss_on and boss_unlocked() and not away()

func van_eligible() -> bool:
	return (not away() or branch) and van_level() == 0 and firm_level >= LV_VAN and can_spend(price(VAN_COST))

func buy_van() -> bool:
	if not van_eligible(): return false
	cash -= price(VAN_COST)
	set_van_level(1)
	return true

func van_upgrade_eligible() -> bool:
	return (not away() or branch) and van_level() >= 1 and van_level() < VAN_MAX_LEVEL and can_spend(van_upgrade_cost())

func upgrade_van() -> bool:
	if not van_upgrade_eligible(): return false
	var next := van_level()+1
	cash -= van_upgrade_cost()
	set_van_level(next)
	return true

func van_upgrade_cost() -> int:
	return price(VAN_UPGRADES[mini(van_level()+1,VAN_MAX_LEVEL)])

func supplier_list() -> Array:
	return Cities.suppliers(city_id)

func supplier_fee(sup: int, level: int) -> int:
	var list := supplier_list()
	if sup < 0 or sup >= list.size() or level < 1 or level > WHOLESALE_MAX: return 0
	return int(list[sup].fees[level])

func supplier_rate(sup: int, level: int) -> int:
	var list := supplier_list()
	if sup < 0 or sup >= list.size() or level < 1 or level > WHOLESALE_MAX: return 0
	return int(list[sup].rates[level])

func wholesale_rate() -> int:
	return supplier_rate(supplier,wholesale)

func company_staff() -> int:
	var total := staffed()
	if branch:
		for c in other_bases():
			var other: Dictionary = city_records.get(str(c),{}).get("equipment",{})
			total += int(other.get("staff",0))
	return total

func wholesale_block(level: int, sup := -1) -> String:
	if sup < 0: sup = supplier
	if sup >= supplier_list().size() or level < 1 or level > WHOLESALE_MAX: return "Brak oferty."
	var switching := sup != supplier and wholesale > 0
	var next := 1 if switching else wholesale+1
	if level != next: return "Najpierw poprzedni poziom." if level > next else "Podpisano."
	if firm_level < LV_WHOLESALE[level]: return level_note(LV_WHOLESALE[level])
	if company_staff() < WHOLESALE_STAFF[level]: return "Wymaga %d osób w ekipach firmy." % WHOLESALE_STAFF[level]
	if not can_spend(supplier_fee(sup,level)): return "Za mało gotówki."
	return ""

func wholesale_eligible(level: int, sup := -1) -> bool:
	return wholesale_block(level,sup).is_empty()

func buy_wholesale(level: int, sup := -1) -> bool:
	if sup < 0: sup = supplier
	if not wholesale_eligible(level,sup): return false
	cash -= supplier_fee(sup,level)
	supplier = sup
	wholesale = level
	return true

func expansion_eligible() -> bool:
	return van and not expanded and firm_level >= LV_EXPANSION and jobs_done >= EXPANSION_JOBS and can_spend(price(EXPANSION_COST))

func unlock_expansion(c := -1) -> bool:
	if not expansion_eligible(): return false
	if c >= 0:
		if c == home_city or not Cities.valid(c): return false
		expansion_pick = c
	cash -= price(EXPANSION_COST)
	expanded = true
	return true

func branch_eligible() -> bool:
	return expanded and firm_level >= LV_BRANCH and not branch and not active and away_jobs >= BRANCH_JOBS and can_spend(price(BRANCH_COST))

func buy_branch() -> bool:
	if not branch_eligible(): return false
	cash -= price(BRANCH_COST)
	branch = true
	var home: Dictionary = city_records.get(str(home_city),{})
	home["equipment"] = equipment_record()
	city_records[str(home_city)] = home
	if away(): restore_equipment({})
	return true

func market_board() -> Array:
	var board: Array = []
	for offer in market: board.append([offer,market[offer]])
	return board

func capture_city_record() -> Dictionary:
	return {
		"unlocked":unlocked.duplicate(),"last_closed":last_closed.duplicate(),
		"market_wave":market_wave,"market_board":market_board(),
		"referral":referral.duplicate(true) if referral_id() >= 0 else {},
		"referral_count":referral_count,"jobs_since_referral":jobs_since_referral,
		"equipment":equipment_record(),"completed":completed.duplicate(),"local_rep":local_rep,"rival_wave":rival_wave,"rival_steps":rival_steps,
		"supplier":supplier,"wholesale":wholesale,
		"district_points":district_points.duplicate(),"rival_wins":rival_wins.duplicate(),
		"rival_losses":rival_losses.duplicate(),"campaign_waves":campaign_waves.duplicate(),
		"campaigns":campaigns.duplicate(true),"rival_growth_wave":rival_growth_wave,"aggressor":aggressor,
		"last_material":last_material,"last_travel":last_travel,
		"work":{"id":job,"quote":original_details.duplicate(true),"progress":progress.duplicate(),
			"paid":material_paid,"travel":travel_paid,"legacy":legacy_active,"until":crew_until} if active else {}
	}

func restore_zones(value: Variant) -> void:
	unlocked = [0]
	if not value is Array: return
	var ids: Array[int] = []
	for v in value: ids.append(int(v))
	for z in range(1,zone_count()):
		if not zone_open(int(layout.ZONE_PARENTS[z])): continue
		if z in ids or (legacy_districts and z >= 3 and int(layout.DISTRICT_OLD_ZONE[z]) in ids):
			unlocked.append(z)

func restore_board(value: Variant, wave: int) -> void:
	market.clear()
	market_wave = -1
	# Limit tylko na wypadek uszkodzonego zapisu: tablica może mieć 2 + liczba
	# dzielnic ofert (rzadszy rynek) albo 3 + dodatkowe oferty miasta (Szczecin).
	var cap := 3 + zone_count() + int(Cities.PLAYABLE[city_id].get("extra_offers",0))
	if wave != market_cycle() or not value is Array or value.size() > cap: return
	market_wave = wave
	for row in value:
		if row is Array and row.size() == 2 and valid_job(int(row[0])):
			market[int(row[0])] = clampi(int(row[1]),0,int(WINDOW))

func equipment_record() -> Dictionary:
	return {"gear":gear.duplicate(),"pro_tools":pro_tools.duplicate(),"staff":maxi(staff,int(helper)),
		"kit":crew_kit,"tool_tiers":tool_tiers.duplicate(),"upgraded":upgraded,"ladder":ladder,"renovation":renovation,
		"auto_level":auto_level,"auto_bought":auto_level > 0,"auto_on":auto_on,"auto_last_finish":auto_last_finish,
		"workers":workers.duplicate(true)}

func restore_equipment(e: Dictionary) -> void:
	gear.clear()
	for item in e.get("gear",[]): gear.append(int(item))
	pro_tools.clear()
	for item in e.get("pro_tools",[]): pro_tools.append(int(item))
	staff = clampi(int(e.get("staff",0)),0,STAFF_MAX)
	helper = staff > 0
	crew_kit = clampi(int(e.get("kit",0)),0,CREW_KIT_MAX)
	restore_tool_tiers(e.get("tool_tiers",{}))
	upgraded = bool(e.get("upgraded",false))
	ladder = bool(e.get("ladder",false))
	renovation = bool(e.get("renovation",false))
	# Existing branches with a purchased automation module start at level 1.
	auto_level = clampi(int(e.get("auto_level",int(bool(e.get("auto_bought",false))))),0,AUTO_MAX_LEVEL)
	auto_last_finish = float(e.get("auto_last_finish",-1.0))
	auto_on = auto_level > 0 and bool(e.get("auto_on",false))
	workers.clear()
	for w in e.get("workers",[]):
		if w is Dictionary: workers.append({"name":str(w.get("name","Pracownik")),"speed":clampi(int(w.get("speed",3)),1,5),"quality":clampi(int(w.get("quality",3)),1,5),"level":clampi(int(w.get("level",1)),1,WORKER_MAX_LEVEL)})
	sync_workers()

func can_visit(id: int) -> bool:
	return id != city_id and (id == home_city or (expanded and id == expansion_city()) or id in extra_branches) and (not active or (branch and crew_until >= 0.0))

func visit_city(id: int) -> bool:
	if not can_visit(id): return false
	return switch_city(id)

func switch_city(id: int) -> bool:
	city_records[str(city_id)] = capture_city_record()
	if not load_city_layout(id): return false
	var record: Dictionary = city_records.get(str(id),{})
	restore_zones(record.get("unlocked",[0]))
	var closed: Variant = record.get("last_closed",{})
	last_closed = closed.duplicate() if closed is Dictionary else {}
	restore_board(record.get("market_board",[]),int(record.get("market_wave",-1)))
	restore_referral(record)
	local_rep = int(record.get("local_rep",0))
	restore_rivals(record)
	restore_supplier(record)
	if branch:
		restore_equipment(record.get("equipment",{}))
		completed.clear()
		for value in record.get("completed",[]): completed.append(int(value))
	last_material = int(record.get("last_material",0))
	last_travel = int(record.get("last_travel",0))
	restore_work(record.get("work",{}))
	return true

func restore_work(w: Dictionary) -> void:
	active = false
	job = -1
	progress.clear()
	original_details.clear()
	crew_until = -1.0
	material_paid = 0
	travel_paid = 0
	legacy_active = false
	var id := int(w.get("id",-1))
	if not valid_job(id): return
	var quote := parse_saved_quote(w.get("quote",{}))
	if quote.is_empty(): return
	legacy_active = bool(w.get("legacy",false))
	open_job(id,quote)
	var values: Array = w.get("progress",[])
	for i in range(mini(values.size(),progress.size())): progress[i] = clampf(float(values[i]),0,1)
	material_paid = maxi(0,int(w.get("paid",0)))
	travel_paid = clampi(int(w.get("travel",0)),0,material_paid)
	crew_until = float(w.get("until",-1.0))

func staffed() -> int: return maxi(staff,int(helper))

func handoff_possible() -> bool:
	if not active or not helper or crew_until >= 0.0 or ready_to_invoice(): return false
	for i in range(progress.size()):
		if progress[i] < 1 and not crew_can_do(i): return false
	return true

func dispatch_requirements(id: int) -> String:
	if active: return "Ekipa ma już zlecenie."
	if not helper: return "Najpierw zatrudnij pomocnika w Bazie."
	if not valid_job(id): return "Oferta już niedostępna."
	var quote := details(id)
	for i in range(quote.tasks.size()):
		if not crew_has_tool(job_task_tool(id,quote.tasks[i],i)):
			var tool := job_task_tool(id,quote.tasks[i],i)
			return "Ekipa potrzebuje własnego zestawu fachowego." if tool > 0 else "Ekipa potrzebuje własnego zestawu do malowania."
	return ""

func dispatch_crew(id: int) -> bool:
	if not can_begin(id) or not dispatch_requirements(id).is_empty(): return false
	if not begin(id): return false
	return send_crew()

func send_crew() -> bool:
	if not handoff_possible(): return false
	var seconds := 0.0
	for i in range(progress.size()):
		var task: Array = original_details.tasks[i]
		seconds += (1.0-progress[i])*float(task[2])*WORK_TIME_SCALE / (.8*tool_speed(task_tool(i)))
	seconds *= float(VAN_CREW_FACTORS[van_level()])
	seconds *= event_slow(int(original_details.get("trade",0)))/crew_speed()
	crew_until = market_time + maxf(4.0*WORK_TIME_SCALE,seconds/crew_size_factor())
	branch_events.append("%s: ekipa zaczęła zlecenie" % Cities.name_for(city_id))
	return true

func can_upgrade_auto() -> bool:
	return branch and firm_level >= LV_AUTO and helper and auto_level < AUTO_MAX_LEVEL and can_spend(price(AUTO_FEES[auto_level+1]))

func buy_auto() -> bool:
	if not can_upgrade_auto(): return false
	cash -= price(AUTO_FEES[auto_level+1])
	auto_level += 1
	# First purchase enables automation. Upgrading respects the existing toggle.
	if auto_level == 1: auto_on = true
	return true

func auto_offer_allowed(id: int, quote: Dictionary) -> bool:
	var steps: int = quote.tasks.size()
	var trade := trade_id(id)
	match auto_level:
		1: return trade == 0 and steps <= 2
		2: return (trade == 0 and steps <= 4) or (trade == 1 and quote.rooms.size() == 1)
		3: return trade == 0 or (trade == 1 and steps <= 5) or (trade == 2 and quote.rooms.size() == 1)
		4: return trade <= 1 or (trade == 2 and steps <= 5)
		5: return trade <= 2
		6: return trade <= 3
	return false

func try_auto() -> bool:
	if not branch or not auto_on or auto_level <= 0 or not helper or active: return false
	if auto_last_finish >= 0.0 and market_time < auto_last_finish + float(AUTO_WAIT[auto_level]): return false
	var best_id := -1
	var best_profit := 0
	for id in offers():
		if is_referral(id) or not can_begin(id): continue
		var quote := details(id)
		if not auto_offer_allowed(id,quote) or not dispatch_requirements(id).is_empty(): continue
		var cost := materials(id)
		var profit := int(quote.pay) - cost
		if profit <= best_profit or not can_spend(cost): continue
		best_profit = profit
		best_id = id
	if best_id < 0 or not dispatch_crew(best_id): return false
	auto_last_finish = crew_until
	return true

func settle_crew() -> bool:
	if not active or crew_until < 0 or market_time < crew_until: return false
	for i in range(progress.size()): progress[i] = 1.0
	crew_until = -1.0
	var reward := invoice()
	branch_events.append("%s: zlecenie gotowe · +%d zł" % [Cities.name_for(city_id),reward])
	return true

func branch_crew_seconds(id: int) -> int:
	if not branch or not Cities.valid(id): return 0
	var deadline := crew_until
	if id != city_id:
		var record: Dictionary = city_records.get(str(id),{})
		var work: Dictionary = record.get("work",{})
		deadline = float(work.get("until",-1.0))
	return maxi(0,ceili(deadline-market_time))

func tick_branches(allow_auto := true, allow_here_auto := true) -> bool:
	var changed := process_weeks()
	if settle_crew(): changed = true
	# Druga ekipa może ruszyć z siedziby jeszcze przed otwarciem filii,
	# więc rozliczamy ją także wtedy (wcześniej nigdy nie kończyła roboty).
	if settle_side_crews(): changed = true
	if not branch: return changed
	if allow_auto and allow_here_auto and try_auto(): changed = true
	if allow_auto and boss_here() and try_auto(): changed = true
	if allow_auto and (allow_here_auto or boss_here()) and try_side_auto(): changed = true
	var here := city_id
	# Przełączenie w tle czyści to, co gracz właśnie widzi w swoim mieście
	# (komunikaty "rywal zabrał", świeże polecenie), więc to zachowujemy.
	var keep_taken: Array = rival_taken.duplicate(true)
	var keep_new_referral := last_new_referral
	for other in other_bases():
		var stored: Dictionary = city_records.get(str(other),{})
		var work: Dictionary = stored.get("work",{})
		var equipment: Dictionary = stored.get("equipment",{})
		var due := float(work.get("until",-1.0))
		var level := clampi(int(equipment.get("auto_level",int(bool(equipment.get("auto_bought",false))))),0,AUTO_MAX_LEVEL)
		var last_finish := float(equipment.get("auto_last_finish",-1.0))
		var other_auto := allow_auto and work.is_empty() and level > 0 and bool(equipment.get("auto_on",false)) and (last_finish < 0.0 or market_time >= last_finish + float(AUTO_WAIT[level]))
		var side_auto := allow_auto and level > 0 and bool(equipment.get("auto_on",false)) and side_slots_free_in(other,int(equipment.get("staff",0))) > 0
		if (due >= 0.0 and market_time >= due) or other_auto or side_auto:
			if switch_city(other):
				if settle_crew(): changed = true
				if allow_auto and try_auto(): changed = true
				if allow_auto and try_side_auto(): changed = true
				switch_city(here)
				rival_taken = keep_taken.duplicate(true)
				last_new_referral = keep_new_referral
	if settle_side_crews(): changed = true
	return changed

func clean_scores(value: Variant) -> Dictionary:
	var out := {}
	if value is Dictionary:
		for key in value:
			out[str(key)] = clampi(int(value[key]),0,100000000)
	return out

func restore_rivals(record: Dictionary) -> void:
	district_points = clean_scores(record.get("district_points",{}))
	rival_wins = clean_scores(record.get("rival_wins",{}))
	rival_losses = clean_scores(record.get("rival_losses",{}))
	campaign_waves = clean_scores(record.get("campaign_waves",{}))
	rival_wave = int(record.get("rival_wave",-1))
	rival_steps = int(record.get("rival_steps",2))
	rival_taken.clear()
	rival_growth_wave = int(record.get("rival_growth_wave",-1))
	aggressor = int(record.get("aggressor",-1))
	campaigns.clear()
	var saved: Variant = record.get("campaigns",[])
	if saved is Array:
		for c in saved:
			if c is Dictionary and c.has("z") and c.has("by") and c.has("target"):
				campaigns.append({"z":int(c.z),"by":int(c.by),"target":int(c.target),"until":float(c.get("until",0.0)),"loss":int(c.get("loss",0))})

func district_rep(z: int) -> int:
	return int(district_points.get(str(z),0))

func rival_names() -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = career_seed*1000003 + 38431
	var names := RIVAL_NAMES.duplicate()
	var result: Array[String] = []
	# Pierwsze 3 miasta: nazwy jak w 0.21-0.26 (zapisy), dalsze miasta z osobnej puli.
	for i in range(6):
		var next_name: String = names.pop_at(rng.randi_range(0,names.size()-1))
		if i/2 == city_id: result.append(next_name)
	if city_id >= 3:
		var pool := TOWN_RIVAL_NAMES.duplicate()
		var r2 := RandomNumberGenerator.new()
		r2.seed = career_seed*7919 + city_id*104729
		for i in range(2): result.append(pool.pop_at(r2.randi_range(0,pool.size()-1)))
	var extra := EXTRA_RIVAL_NAMES.duplicate()
	while result.size() < rival_count() and not extra.is_empty():
		result.append(extra.pop_at(rng.randi_range(0,extra.size()-1)))
	return result

func rival_count() -> int:
	return clampi(int(Cities.PLAYABLE[city_id].get("rivals",2)),2,4)

func rival_ids() -> Array[int]:
	var out: Array[int] = []
	for i in range(rival_count()): out.append(i)
	return out

func rival_key(z: int,id: int) -> String:
	return "%d:%d" % [z,id]

func rival_district_rep(z: int,id: int) -> int:
	if z < 0 or z >= zone_count() or id < 0 or id >= rival_count() or (away() and not branch): return 0
	var key := rival_key(z,id)
	var rng := wave_rng(0,21201+z*13+id*57)
	var seed_points := rng.randi_range(4,12) + (2 if away() else 0)
	var wins := mini(RIVAL_CAP,int(rival_wins.get(key,0)))
	var city_growth := mini(18,floori(sqrt(float(maxi(0,local_rep)))*.8))
	var entry_head_start := mini(8,floori(float(reputation)/12.0)) if away() else 0
	var lag := int(RIVAL_DISTRICT_LAG[id])+z%2
	var base := maxi(seed_points+wins+city_growth+entry_head_start+aggressor_start(z,id),district_rep(z)-lag)
	return maxi(0,base-int(rival_losses.get(key,0)))

func max_rival_district_rep(z: int) -> int:
	var best := 0
	for id in rival_ids(): best = maxi(best,rival_district_rep(z,id))
	return best

func rival_city_rep(id: int) -> int:
	var lag := int(RIVAL_CITY_LAG[id]) + floori(sqrt(float(maxi(0,local_rep)))*float(RIVAL_CITY_COEF[id]))
	return maxi(0,local_rep-lag)

func rival_total_rep(id: int) -> int:
	var lag := int(RIVAL_TOTAL_LAG[id]) + floori(sqrt(float(maxi(0,reputation)))*float(RIVAL_TOTAL_COEF[id]))
	return maxi(0,reputation-lag)

func ranking(z := -1) -> Array:
	var result := [{"name":company_name,"rep":local_rep if z<0 else district_rep(z),"overall":reputation,"player":true,"id":-1}]
	if away() and not branch: return result
	var names := rival_names()
	for i in rival_ids():
		result.append({"name":names[i],"rep":rival_city_rep(i) if z<0 else rival_district_rep(z,i),"overall":rival_total_rep(i),"player":false,"id":i})
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a.rep) != int(b.rep): return int(a.rep)>int(b.rep)
		return int(a.id)<int(b.id))
	return result

func can_upgrade_campaign() -> bool:
	return campaign_level < CAMPAIGN_MAX and firm_level >= LV_CAMPAIGN and can_spend(price(CAMPAIGN_UPGRADE[campaign_level+1]))

func upgrade_campaign() -> bool:
	if not can_upgrade_campaign(): return false
	campaign_level += 1
	cash -= price(CAMPAIGN_UPGRADE[campaign_level])
	return true

func campaign_block(z: int,id: int) -> String:
	if z < 0 or z >= zone_count() or id < 0 or id >= rival_count() or (away() and not branch): return "Nie ma tu lokalnej rywalizacji."
	if not zone_open(z): return "Najpierw odblokuj dzielnicę."
	if campaign_level == 0: return "Najpierw kup poziom kampanii."
	# Kilka kampanii naraz, ale każda przeciw innej firmie: jedna na rywala na rundę ofert.
	if int(campaign_waves.get("r%d" % id,0)) > market_cycle(): return "Kampania przeciw tej firmie już trwa. Kolejna w następnej rundzie."
	if rival_district_rep(z,id) == 0: return "Ten rywal ma tu już 0 REP."
	if not can_spend(price(CAMPAIGN_FEE[campaign_level])): return "Za mało gotówki na kampanię."
	if reputation < int(CAMPAIGN_REP[campaign_level]): return "Kampania kosztuje %d REP (masz %d)." % [int(CAMPAIGN_REP[campaign_level]),reputation]
	return ""

func launch_campaign(z: int,id: int) -> int:
	if not campaign_block(z,id).is_empty(): return -1
	cash -= price(CAMPAIGN_FEE[campaign_level])
	reputation -= int(CAMPAIGN_REP[campaign_level])
	var wave := market_cycle()
	campaign_waves["r%d" % id] = wave+1
	var rng := wave_rng(wave,31220+z*19+id*49+campaign_level)
	if rng.randi_range(1,100) > int(CAMPAIGN_ODDS[campaign_level]):
		add_campaign(z,-1,id,0)
		return 0
	var loss := mini(int(CAMPAIGN_IMPACT[campaign_level]),rival_district_rep(z,id))
	var key := rival_key(z,id)
	rival_losses[key] = int(rival_losses.get(key,0))+loss
	add_campaign(z,-1,id,loss)
	return loss


func zone_count() -> int:
	return Cities.PLAYABLE[city_id].zones.size()

func lot_district(k: int) -> int:
	return int(layout.LOTS[k].district)

func district_for_job(id: int) -> int:
	return lot_district(lot_for_job(id)) if valid_job(id) else 0

func zone_has_building(z: int) -> bool:
	for k in layout.BUILD_PLOTS:
		if lot_district(k) == z: return true
	return false

func zone_name(z: int) -> String:
	return Cities.PLAYABLE[city_id].zones[z]

func lot_count() -> int: return layout.LOTS.size()
func total_jobs() -> int: return LOT_START + lot_count()*TRADES.size()
func valid_job(id: int) -> bool: return id >= 0 and id < total_jobs()
func lot_id(id: int) -> int: return (id-LOT_START) % lot_count()
func trade_id(id: int) -> int: return floori(float(id-LOT_START)/lot_count()) if id >= LOT_START else 0
func zone_open(z: int) -> bool: return z in unlocked
func can_spend(cost: int) -> bool: return cash >= cost + RESERVE

func zone_requirement(z: int) -> String:
	var text := "%d ukończonych · %d zł" % [ZONE_JOBS[z],zone_fee(z)]
	if zone_level_need(z) > 0: text += " · poz. %d" % zone_level_need(z)
	return text

func zone_gear(z: int) -> String:
	var parent := int(layout.ZONE_PARENTS[z])
	if not zone_open(parent): return "Najpierw otwórz: " + zone_name(parent)
	var need := "Wymaga pilarki do podłóg." if z == 1 else "Wymaga podestu i wyposażonego pomocnika."
	if zone_level_need(z) > 0 and not zone_level_ok(z):
		need += " Oraz pracownika albo sprzętu na poziomie %d (masz %d)." % [zone_level_need(z),crew_tier()]
	return need

func zone_eligible(z: int) -> bool:
	if z < 1 or z >= zone_count() or zone_open(z): return false
	if not zone_open(int(layout.ZONE_PARENTS[z])) or jobs_done < ZONE_JOBS[z] or not can_spend(zone_fee(z)) or not zone_level_ok(z): return false
	return 3 in gear if z == 1 else (1 in gear and crew_ready())

func unlock_zone(z: int) -> bool:
	if not zone_eligible(z): return false
	cash -= zone_fee(z)
	unlocked.append(z)
	return true

func buy_gear(id: int) -> bool:
	for x in GEAR:
		if x.id != id: continue
		if id in gear or not can_spend(price(x.cost)) or firm_level < gear_level(id): return false
		if id == 7 and not crew_ready(): return false
		cash -= price(x.cost)
		gear.append(id)
		ladder = 1 in gear
		renovation = 2 in gear
		return true
	return false

func can_trade(t: int) -> bool:
	match t:
		0: return true
		1: return 3 in gear
		2: return 2 in gear
		3: return 1 in gear and 4 in gear
		4: return 5 in gear and 6 in gear and not build_districts().is_empty() and firm_level >= LV_BUILD
	return false

func build_districts() -> Array[int]:
	var result: Array[int] = []
	for z in unlocked:
		if zone_has_building(z): result.append(z)
	return result

func trade_hint(t: int) -> String:
	return ["Podstawowy wałek", "Pilarka + wyrzynarka", "Przecinarka do płytek", "Podest + zestaw dekarski", "Betoniarka + laser · 22 rep"][t]

func tool_level(id: int) -> int:
	var base := 0
	if id == 0: base = 2 if upgraded else 1
	elif id not in gear: return 0
	else: base = 2 if id in pro_tools else 1
	if base < 2: return base
	return clampi(int(tool_tiers.get(str(id),2)),2,TOOL_MAX_LEVEL)

func restore_tool_tiers(value: Variant) -> void:
	tool_tiers.clear()
	if not value is Dictionary: return
	for key in value:
		var level := clampi(int(value[key]),2,TOOL_MAX_LEVEL)
		if level > 2: tool_tiers[str(key)] = level

func tool_upgrade_cost(id: int) -> int:
	var base := UPGRADE_COST
	if id != 0:
		base = 0
		for tool in GEAR:
			if int(tool.id) == id: base = roundi(float(tool.cost)*.70/10)*10
	match tool_level(id):
		2: return price(roundi(float(base)*1.8/10)*10)
		3: return price(roundi(float(base)*3.0/10)*10)
	return price(base)

func upgrade_tool(id: int) -> bool:
	var level := tool_level(id)
	if id == 0 and level == 1: return upgrade()
	var cost := tool_upgrade_cost(id)
	if level < 1 or level >= TOOL_MAX_LEVEL or cost <= 0 or not can_spend(cost): return false
	cash -= cost
	if level == 1: pro_tools.append(id)
	else: tool_tiers[str(id)] = level+1
	return true

func job_task_tool(id: int, task: Array, i: int, legacy := false) -> int:
	if task.size() > 3: return int(task[3])
	if legacy: return 0
	match trade_id(id):
		0: return 0
		1: return 3
		2: return 2
		3: return 1 if i < 2 else 4
		4: return 5 if i < 2 else 6
	return -1

func task_tool(i: int) -> int:
	if not active or i < 0 or i >= progress.size(): return -1
	return job_task_tool(job,original_details.tasks[i],i,legacy_active)

func crew_has_tool(tool: int) -> bool:
	if not helper: return false
	if tool == 3: return 3 in gear
	if tool <= 0: return crew_ready()
	return crew_ready() and 7 in gear and tool in gear

func crew_can_do(i: int) -> bool:
	return active and i >= 0 and i < progress.size() and crew_has_tool(task_tool(i))

func crew_can_work() -> bool:
	for i in range(progress.size()):
		if available(i) and crew_can_do(i): return true
	return false

func can_team_up(i: int) -> bool:
	if not active or not helper or i < 0 or i >= progress.size(): return false
	var tool := task_tool(i)
	# v0.31: przy malowaniu i innych pracach ręcznych pomocnik zawsze może
	# dołączyć do Ciebie (pracujecie razem Twoim sprzętem).
	if tool <= 0: return true
	if tool == 3: return tool in gear
	return tool in [1,2,4,5,6] and tool in gear

func shared_tool_busy(player: int, crew: int) -> bool:
	return player != crew and available(player) and available(crew) and task_tool(player) > 0 and task_tool(player) == task_tool(crew) and 7 not in gear

func tool_speed(id: int) -> float:
	return float(TOOL_SPEEDS[tool_level(id)])

func old_details(id: int, from_v04 := false) -> Dictionary:
	if id < LOT_START: return JOBS[id]
	var l: Dictionary = layout.LOTS[lot_id(id)]
	var z := int(l.zone)
	var k := int(LEGACY_KINDS[lot_id(id)]) if from_v04 and lot_id(id) < LEGACY_KINDS.size() else int(l.kind)
	var tasks: Array = [["Zabezpiecz podłogę",0,2.2],["Pomaluj pokój",0,5.1]]
	var title := ["Malowanie pokoju", "Odświeżenie domu", "Remont kamienicy", "Odnowienie lokalu"][k] as String
	if k > 0 or z > 0:
		tasks.append_array([["Przygotuj ściany",1,3.4 + z],["Pomaluj drugi pokój",1,5.4 + z * 2.0]])
	if z == 1:
		tasks[0] = ["Osłoń klatkę schodową",0,4.0]
		tasks[1] = ["Pomaluj przy suficie",0,8.0]
	if z == 2:
		title = "Remont większego lokalu" if k == 3 else "Remont generalny"
		tasks[0] = ["Oczyść stare ściany",0,6.4]
		tasks[1] = ["Wyrównaj i pomaluj",0,12.0]
	var data := {"name":title,"client":"%s · budynek %02d" % [zone_name(z), lot_id(id)+1],"pay":260+100*k+410*z+20*(id%5),"rep":1+z,"gate":0,"tasks":tasks}
	return data

func previous_details(id: int) -> Dictionary:
	var t := trade_id(id)
	var z := int(layout.LOTS[lot_id(id)].zone) if id >= LOT_START else 0
	var j: Dictionary = old_details(id).duplicate(true)
	match t:
		0:
			j["cost"] = 145 if id < LOT_START else 150 + 45*z
			if id >= LOT_START: j["pay"] = 430 + 90*(lot_id(id)%3) + z*290
		1:
			j.merge({"name":"Wymiana podłogi","pay":1460+250*z,"cost":620+90*z,"rep":2+z,
				"tasks":[["Zerwij starą podłogę",0,6.0],["Ułóż nowe panele",0,10.0],["Dotnij i załóż listwy",1,8.0]]},true)
		2:
			j.merge({"name":"Układanie płytek","pay":2380+310*z,"cost":1100+115*z,"rep":3+z,
				"tasks":[["Wyrównaj podłoże",0,7.0],["Dotnij i ułóż płytki",0,13.0],["Zafuguj narożniki",1,9.0]]},true)
		3:
			j.merge({"name":"Wymiana pokrycia dachu","pay":4280+380*z,"cost":2110+130*z,"rep":4+z,
				"tasks":[["Zdejmij stare pokrycie",0,9.0],["Załóż membranę i łaty",0,11.0],["Ułóż nowe pokrycie",1,15.0],["Zrób obróbki blacharskie",1,9.0]]},true)
		4:
			j.merge({"name":"Budowa domu","pay":7950,"cost":4050,"rep":6,
				"tasks":[["Wytycz i wylej fundament",0,14.0],["Wymuruj ściany",0,18.0],["Zamontuj konstrukcję",1,16.0],["Zamknij stan surowy",1,14.0]]},true)
	if id == 0: j["client"] = "Klient na osiedlu"
	if t == 4: j["client"] = "Działka budowlana %02d" % (lot_id(id)+1)
	j["trade"] = t
	j["rooms"] = previous_rooms(id,j)
	return j

func previous_rooms(id: int, quote: Dictionary) -> Array:
	var t := trade_id(id)
	if t == 1: return ["Podłoga", "Listwy"]
	if t == 2: return ["Płytki", "Fugowanie"]
	if t == 3: return ["Stare pokrycie", "Nowe pokrycie"]
	if t == 4: return ["Fundament i ściany", "Konstrukcja"]
	if id == 1: return ["Pokój", "Sypialnia"]
	if id == 3: return ["Sala", "Zaplecze"]
	for task in quote.tasks:
		if task[1] == 1: return ["Pokój", "Sypialnia"]
	return ["Pokój"]

func wave_rng(wave: int, stream: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = career_seed*1000003 + (city_id+1)*961748941 + (wave+1)*104729 + (stream+1)*15485863
	return rng

func flooring_tasks(room: int) -> Array:
	return [["Zerwij starą podłogę",room,6.0,3],
		["Dotnij i ułóż panele",room,10.0,3],["Załóż listwy",room,4.8,3]]

func flooring_scope(d: Dictionary,rng: RandomNumberGenerator) -> void:
	var labels := ["Salon","Sypialnia","Pokój","Przedpokój"]
	var first := rng.randi_range(0,labels.size()-1)
	var second := (first+rng.randi_range(1,labels.size()-1))%labels.size()
	var choice := rng.randi_range(0,5)
	var tasks: Array = []
	if choice <= 1:
		d["rooms"] = [labels[first]]
		d["room_scopes"] = ["Wymiana podłogi"]
		d["room_trades"] = [1]
		tasks = flooring_tasks(0)
	elif choice <= 3:
		var floor_room := rng.randi_range(0,1)
		var paint_room := 1-floor_room
		d["name"] = "Podłoga i malowanie"
		d["rooms"] = [labels[first],labels[second]]
		var scopes: Array = ["Malowanie","Malowanie"]
		scopes[floor_room] = "Wymiana podłogi"
		d["room_scopes"] = scopes
		d["room_trades"] = [1,0] if floor_room == 0 else [0,1]
		var painting_steps: Array = [["Przygotuj ściany",paint_room,3.8,0],["Pomaluj ściany",paint_room,7.0,0]]
		if rng.randi_range(1,100) <= 42:
			painting_steps.insert(1,["Nałóż i wyrównaj tynk",paint_room,9.0,0])
			scopes[paint_room] = "Tynkowanie i malowanie"
			d["name"] = "Podłoga, tynk i malowanie"
			d["pay"] += 200
			d["cost"] += 80
		if floor_room == 0:
			tasks = flooring_tasks(floor_room)
			tasks.append_array(painting_steps)
		else:
			tasks = painting_steps
			tasks.append_array(flooring_tasks(floor_room))
		d["pay"] += 310
		d["cost"] += 135
		d["rep"] += 1
	else:
		d["name"] = "Podłogi w dwóch pokojach"
		d["rooms"] = [labels[first],labels[second]]
		d["room_scopes"] = ["Wymiana podłogi","Wymiana podłogi"]
		d["room_trades"] = [1,1]
		tasks = flooring_tasks(0)
		tasks.append_array(flooring_tasks(1))
		d["pay"] += 890
		d["cost"] += 430
		d["rep"] += 1
	d["tasks"] = tasks

func details(id: int) -> Dictionary:
	if not valid_job(id): return {}
	if active and id == job and not original_details.is_empty(): return original_details
	if is_referral(id): return referral.quote
	refresh_market()
	if detail_cache.has(id): return detail_cache[id]
	var d := previous_details(id)
	if id >= LOT_START:
		var rng := wave_rng(market_cycle(),id+10)
		var scope_rng := wave_rng(market_cycle(),id+5010)
		var t := trade_id(id)
		var zone := int(layout.LOTS[lot_id(id)].zone)
		# Only fresh quotes: saved progress and accepted crew deadlines retain
		# their original tasks. Both manual work and dispatch read these durations.
		if t == 4:
			for task in d.tasks: task[2] = float(task[2])*5.0
		if t == 0:
			var variant := rng.randi_range(0,PAINT_ROOMS.size()-1)
			var rooms: Array = PAINT_ROOMS[variant].duplicate()
			var painting := ["Pomaluj pokój","Pomaluj pokój dzienny","Pomaluj kuchnię","Pomaluj łazienkę","Pomaluj kuchnię","Pomaluj łazienkę"]
			var tasks: Array = [["Zabezpiecz " + ("blat i szafki" if rooms[0] == "Kuchnia" else "podłogę"),0,3.5,0],
				[painting[variant],0,[5.4,5.8,6.2,6.6,7.0,7.4][variant],0]]
			if rooms.size() == 2:
				var second := "Pomaluj sypialnię" if variant == 1 else ("Pomaluj kuchnię" if variant == 5 else "Pomaluj pokój")
				tasks.append_array([["Przygotuj ściany",1,3.8,0],[second,1,6.8,0]])
			d["name"] = ["Malowanie pokoju","Malowanie dwóch pokoi","Malowanie kuchni","Malowanie łazienki","Malowanie kuchni i pokoju","Malowanie łazienki i kuchni"][variant]
			d["rooms"] = rooms
			d["tasks"] = tasks
			d["pay"] = (530 if rooms.size() == 2 else 390) + zone*210 + 10*rng.randi_range(0,18)
			d["cost"] = 115 + zone*45 + 5*rng.randi_range(0,13)
			d["rep"] = (2 if rooms.size() == 2 else 1) + zone
			var scopes: Array = ["Malowanie"] if rooms.size() == 1 else ["Malowanie","Malowanie"]
			var trades: Array = [0] if rooms.size() == 1 else [0,0]
			var surface_roll := scope_rng.randi_range(1,100)
			if surface_roll <= 34:
				var surface := scope_rng.randi_range(0,rooms.size()-1)
				var insert_at := surface*2 + 1
				if surface_roll <= 18:
					tasks.insert(insert_at,["Nałóż gładź na ściany",surface,6.0,0])
					tasks.insert(insert_at+1,["Wyszlifuj gładź",surface,4.2,0])
					scopes[surface] = "Gładź i malowanie"
					d["name"] = "Gładź i malowanie"
					d["pay"] += 110
				else:
					tasks.insert(insert_at,["Nałóż tynk",surface,8.4,0])
					tasks.insert(insert_at+1,["Wyrównaj tynk",surface,5.5,0])
					scopes[surface] = "Tynkowanie i malowanie"
					d["name"] = "Tynkowanie i malowanie"
					d["pay"] += 150
				# Hand-finishing is part of the starter kit. Keep every paint-only
				# starter quote cheaper than the 185 zł shopping reserve.
				d["cost"] = mini(180+45*zone,int(d.cost)+15)
			d["room_scopes"] = scopes
			d["room_trades"] = trades
		else:
			d["pay"] += 20*rng.randi_range(-10,13)
			d["cost"] += 10*rng.randi_range(-5,7)
			if t == 1:
				flooring_scope(d,scope_rng)
			elif t == 2:
				var tiled_room := "Kuchnia" if rng.randi_range(0,1) == 0 else "Łazienka"
				d["name"] = "Płytki w kuchni" if tiled_room == "Kuchnia" else "Płytki w łazience"
				d["rooms"] = [tiled_room]
				d["room_scopes"] = ["Układanie płytek"]
				d["room_trades"] = [2]
				d["tasks"] = [["Wyrównaj podłoże",0,7.0,2],["Dotnij i ułóż płytki",0,13.0,2],["Zafuguj narożniki",0,9.0,2]]
	var big := Cities.pay_scale(city_id)*event_pay()*rating_pay()
	var dear := (1.0+(Cities.pay_scale(city_id)-1.0)*.5)*event_materials()
	if big != 1.0: d["pay"] = roundi(float(d.pay)*big/10.0)*10
	if dear != 1.0: d["cost"] = roundi(float(d.cost)*dear/10.0)*10
	if away(): d["pay"] += maxi(80,roundi(int(d.pay)*0.12/10)*10)
	detail_cache[id] = d
	return d


func referral_id() -> int:
	if referral.is_empty() or float(referral.until) <= market_time: return -1
	return int(referral.id)

func is_referral(id: int) -> bool:
	return id >= LOT_START and id == referral_id()

func referral_key(id: int) -> float:
	return float(referral.until) if is_referral(id) else -1.0

func restore_referral(record: Dictionary) -> void:
	referral.clear()
	last_new_referral = -1
	referral_count = maxi(0,int(record.get("referral_count",0)))
	jobs_since_referral = maxi(0,int(record.get("jobs_since_referral",0)))
	var data: Variant = record.get("referral",{})
	if not data is Dictionary or data.is_empty(): return
	var id := int(data.get("id",-1))
	var until := float(data.get("until",0.0))
	if id < LOT_START or not valid_job(id) or until <= market_time: return
	if is_build_site(lot_id(id)) != (trade_id(id)==4): return
	if not zone_open(district_for_job(id)): return
	var quote := parse_saved_quote(data.get("quote",{}))
	if not quote.is_empty() and not String(quote.get("referral_from","")).is_empty():
		referral = {"id":id,"until":until,"quote":quote}

func suggested_addresses(source: int) -> Array[int]:
	var origin: Dictionary = layout.LOTS[source]
	var p := Vector2(origin.x,origin.y)
	var candidates: Array = []
	var occupied: Array[int] = []
	for offer in market:
		if quote_visible(offer): occupied.append(lot_for_job(offer))
	var source_district := lot_district(source)
	for k in range(lot_count()):
		var lot: Dictionary = layout.LOTS[k]
		if k == source or k in occupied or is_build_site(k) or not zone_open(lot_district(k)): continue
		var distance := p.distance_to(Vector2(lot.x,lot.y))
		var same_district := lot_district(k) == source_district
		if distance <= REFERRAL_RADIUS or (same_district and district_rep(source_district) >= 8):
			var preference := (20.0 if int(lot.kind) == 3 else 0.0) + (1000.0 if not same_district else 0.0)
			candidates.append([distance+preference,k])
	candidates.sort_custom(func(a: Array,b: Array) -> bool: return a[0] < b[0])
	var result: Array[int] = []
	for entry in candidates: result.append(int(entry[1]))
	return result

func referral_chance_for_rep(rep: int) -> int:
	# Reputation replaces some public offers, never all. A local score of 8
	# unlocks an occasional customer lead; 30 points gives a substantial share.
	if rep >= DOMINANCE: return 92
	return mini(65,floori(maxi(0,rep-7)*0.9))

func activate_referral(id: int, from_label: String, after_job: bool) -> void:
	var quote := details(id).duplicate(true)
	quote["pay"] += maxi(60,roundi(int(quote.pay)*.08/10)*10)
	quote["rep"] += 1
	quote["referral_from"] = from_label
	referral = {"id":id,"until":market_time+REFERRAL_WINDOW,"quote":quote}
	referral_count += 1
	jobs_since_referral = 0
	if after_job: last_new_referral = id

func try_referral(source: int, from_label: String) -> void:
	jobs_since_referral += 1
	if referral_id() >= 0: return
	var live_public := 0
	for candidate in market:
		if quote_visible(candidate): live_public += 1
	# Don't push an already advertised public offer off the board.
	if live_public >= 3: return
	var source_district := district_for_job(source)
	var local := district_rep(source_district)
	var rng := wave_rng(market_cycle(),jobs_done*13 + 19011)
	if referral_count > 0:
		var cooldown := 1 if local >= 12 else 2
		var guarantee := 2 if local >= 20 else (3 if local >= 12 else 4)
		if jobs_since_referral < cooldown: return
		if jobs_since_referral < guarantee and rng.randi_range(1,100) > mini(90,40+referral_chance_for_rep(local)): return
	var recent_trade := trade_id(source)
	var trades: Array[int] = [0]
	if recent_trade in [1,2] and can_trade(recent_trade) and rng.randi_range(0,2) != 0:
		trades.push_front(recent_trade)
	var addresses := suggested_addresses(lot_for_job(source))
	# Address order keeps the reputation benefit local, even when the previous trade
	# can be repeated only just across a district boundary. No gear/cash exceptions.
	for k in addresses:
		for trade in trades:
			var id := LOT_START + k + trade*lot_count()
			if int(last_closed.get(str(id),-1)) == market_cycle() or not missing_requirements(id).is_empty(): continue
			activate_referral(id,from_label,true)
			return

func market_cycle() -> int: return floori(market_time/WINDOW)

func market_district_order(options: Array[int],offset: int,used: Array[int]) -> Array[int]:
	var order: Array[int] = []
	if options.is_empty(): return order
	var rotation := posmod(market_wave+career_seed+offset,options.size())
	for i in range(options.size()): order.append(options[(i+rotation)%options.size()])
	# Spread simultaneous offers across districts without distorting the long-term
	# rotation. A live referral already counts as a slot in its own district.
	var ordered: Array[int] = []
	for z in order:
		if z not in used: ordered.append(z)
	for z in order:
		if z in used: ordered.append(z)
	return ordered

func add_market_slot(t: int,options: Array[int],offset: int,rng: RandomNumberGenerator,selected: Array[int],stop_at: int,affordable := false,respect_dominance := true) -> bool:
	var used: Array[int] = []
	for k in selected: used.append(lot_district(k))
	if referral_id() >= 0: used.append(district_for_job(referral_id()))
	for z in market_district_order(options,offset,used):
		var player_rep := district_rep(z)
		var dominant := maxi(player_rep,max_rival_district_rep(z)) >= DOMINANCE
		if respect_dominance and dominant and rng.randi_range(1,100) > 8:
			# Strong local names get most leads privately. Convert the slot only
			# if our company qualifies; a rival's lead is not on our map.
			if player_rep >= DOMINANCE and jobs_done > 0 and referral_id() < 0:
				if add_quote(t,z,rng,selected,stop_at,true) or (t != 0 and add_quote(0,z,rng,selected,stop_at,true)):
					var id := int(market.keys().back())
					activate_referral(id,"Mieszkańcy · "+zone_name(z),false)
					market.erase(id)
					return true
			continue
		if add_quote(t,z,rng,selected,stop_at,affordable): return true
	return false

func reserve_district_referral() -> void:
	if referral_count == 0 or referral_id() >= 0: return
	var rng := wave_rng(market_wave,4811)
	for candidate in market.keys():
		var id := int(candidate)
		var t := trade_id(id)
		if id < LOT_START or t > 2 or not quote_visible(id): continue
		var player_rep := district_rep(district_for_job(id))
		if player_rep >= DOMINANCE: continue # the 100+ conversion was already rolled for this slot
		var chance := referral_chance_for_rep(player_rep)
		if chance <= 0 or rng.randi_range(1,100) > chance or not missing_requirements(id).is_empty(): continue
		# This is a new wave, so it hasn't advertised its public offers yet.
		# Keep the address and proposal, moving this one slot to the private list.
		activate_referral(id,"Mieszkańcy · "+zone_name(district_for_job(id)),false)
		market.erase(id)
		return

func refresh_market() -> void:
	var wave := market_cycle()
	if market_wave == wave: return
	market_wave = wave
	market.clear()
	detail_cache.clear()
	var rng := wave_rng(wave,0)
	rival_taken.clear()
	var slots := offer_slots(rng)
	var selected: Array[int] = []
	var tutorial := jobs_done == 0 and wave == 0 and 0 not in completed and job != 0
	if slots <= 0 and not tutorial: return
	if tutorial:
		market[0] = int(WINDOW)
		selected.append(TUTORIAL_LOTS[0])
		add_quote(0,0,rng,selected,int(WINDOW))
	else:
		add_market_slot(0,unlocked,0,rng,selected,int(WINDOW))
	var ready: Array[int] = []
	var locked: Array[int] = []
	for t in range(1,TRADES.size()):
		if can_trade(t): ready.append(t)
		elif t < 4 or not build_districts().is_empty(): locked.append(t)
	while market.size()+int(referral_id() >= 0) < slots:
		var slot := market.size()+int(referral_id() >= 0)
		var t := 0
		if not ready.is_empty() and (not tutorial or slot > 1):
			t = ready[(wave+slot-1) % ready.size()]
		var preview_chance := 60 if tutorial else (30 if slot == 2 else 22)
		if not locked.is_empty() and rng.randi_range(1,100) <= preview_chance and (not tutorial or slot > 1) and (ready.is_empty() or slot > 1):
			t = locked[rng.randi_range(0,locked.size()-1)]
		var options := unlocked if t != 4 else build_districts()
		if not add_market_slot(t,options,slot,rng,selected,50-slot*3+rng.randi_range(0,5)):
			if not add_market_slot(0,unlocked,slot,rng,selected,51-slot*3): break
	if not tutorial: reserve_district_referral()

# v0.32: liczba ofert zależy od wykupionych dzielnic. Każda dzielnica w każdej
# turze daje ofertę z szansą OFFER_CHANCE, plus mała szansa na dodatkową. Przy
# jednej dzielnicy co trzecia tura bywa pusta; więcej dzielnic = więcej ofert.
const OFFER_CHANCE := 55
const OFFER_BONUS_CHANCE := 25
func offer_slots(rng: RandomNumberGenerator) -> int:
	if not sparse_market: return rng.randi_range(2,3) + int(Cities.PLAYABLE[city_id].get("extra_offers",0))
	var rolls := unlocked.size() + int(Cities.PLAYABLE[city_id].get("extra_offers",0))
	var n := 0
	for i in range(rolls):
		if rng.randi_range(1,100) <= OFFER_CHANCE: n += 1
	if rng.randi_range(1,100) <= OFFER_BONUS_CHANCE: n += 1
	# Początek gry: zawsze coś do zrobienia, żeby nauczyć się podstaw.
	if jobs_done < 2: n = maxi(n,2)
	return mini(n,2+unlocked.size())

func add_quote(t: int,z: int,rng: RandomNumberGenerator,selected: Array[int],stop_at: int,affordable := false) -> bool:
	var start := rng.randi_range(0,lot_count()-1)
	for retry in range(lot_count()):
		var k := (start+retry) % lot_count()
		if lot_district(k) != z or k in selected or (t == 4) != is_build_site(k): continue
		if referral_id() >= 0 and lot_for_job(referral_id()) == k: continue
		if active and lot_for_job(job) == k: continue
		if k in side_lots(): continue
		var id := LOT_START + t*lot_count()+k
		if int(last_closed.get(str(id),-1)) == market_wave: continue
		if affordable and not missing_requirements(id).is_empty(): continue
		market[id] = stop_at
		selected.append(k)
		return true
	return false

func lot_for_job(id: int) -> int:
	return int(TUTORIAL_LOTS[id]) if id >= 0 and id < LOT_START else lot_id(id)

func quote_visible(id: int) -> bool:
	var phase := fposmod(market_time,WINDOW)
	return id != job and id not in completed and phase < float(market.get(id,0)) and int(last_closed.get(str(id),-1)) != market_wave

func ensure_actionable() -> void:
	if active: return
	var referred := referral_id()
	if referred >= 0 and missing_requirements(referred).is_empty(): return
	var visible := 0
	for id in market:
		if quote_visible(id) and missing_requirements(id).is_empty(): return
		if quote_visible(id): visible += 1
	# v0.32: pusta tura (brak ofert albo zabrali je rywale) to normalna przerwa.
	# Zastępczą tanią ofertę dajemy tylko, gdy oferty są, ale żadnej nie da się
	# przyjąć (np. brak pieniędzy), albo na samym początku gry.
	if sparse_market and visible == 0 and jobs_done >= 2: return
	# Just like the main board, the emergency low-cost offer can originate in
	# any open district. Check the actual budget rather than guessing by district.
	for id in market.keys():
		if not quote_visible(id): market.erase(id)
	var occupied: Array[int] = []
	for id in market: occupied.append(lot_for_job(id))
	var rng := wave_rng(market_wave,market.size()+2)
	var limit := 3-int(referred >= 0)
	# If all slots are unworkable, reserve one for the emergency quote.
	if market.size() >= limit:
		market.erase(market.keys().back())
		occupied.pop_back()
	if not add_market_slot(0,unlocked,0,rng,occupied,int(WINDOW),true) and not add_market_slot(0,unlocked,0,rng,occupied,int(WINDOW),true,false):
		# Every affordable address can be used up in a single very fast wave.
		market_time = float(market_wave+1)*WINDOW
		refresh_market()

func is_build_site(k: int) -> bool:
	return k in layout.BUILD_PLOTS

func left(id: int) -> int:
	if not valid_job(id) or (active and job == id) or id in completed: return 0
	if is_referral(id): return maxi(0,ceili(float(referral.until)-market_time))
	refresh_market()
	ensure_actionable()
	if not quote_visible(id): return 0
	return maxi(0,ceili(float(market.get(id,0)) - fposmod(market_time,WINDOW)))

func remote_travel() -> int:
	return roundi(COMMUTE*float(VAN_COMMUTE[home_van_level])) if home_van_level >= 2 else COMMUTE

func commute_rate() -> int:
	if not away(): return 0
	if not branch: return remote_travel()
	return LOCAL_TRAVEL if city_van_level(city_id) == 0 else 0

func customer_supplies(id: int, list_cost: int) -> bool:
	# Keeps a basic job feasible even when an old save has an empty cash reserve.
	return valid_job(id) and trade_id(id) == 0 and list_cost + commute_rate() > cash and cash < RESERVE + commute_rate()

func material_quote(id: int) -> int:
	if not valid_job(id): return 0
	if active and job == id: return material_paid-travel_paid
	var cost := int(details(id).get("cost",0))
	var discounted := cost - floori(float(cost*wholesale_rate())/100.0)
	return 0 if customer_supplies(id,discounted) else discounted

func travel_fee(id: int = -1) -> int:
	if id < 0: return commute_rate()
	if not valid_job(id): return 0
	if active and job == id: return travel_paid
	var cost := int(details(id).get("cost",0))
	var discounted := cost - floori(float(cost*wholesale_rate())/100.0)
	return 0 if customer_supplies(id,discounted) else commute_rate()

func restore_supplier(record: Dictionary) -> void:
	if record.has("supplier"):
		supplier = clampi(int(record.supplier),0,maxi(0,supplier_list().size()-1))
		wholesale = clampi(int(record.get("wholesale",0)),0,WHOLESALE_MAX)
	else:
		supplier = 0
		wholesale = legacy_wholesale

func materials(id: int) -> int:
	return material_quote(id) + travel_fee(id)

# v0.32: rywale zabierają oferty z tablicy do 2 razy w turze (po 18 s i 38 s;
# drugi raz tylko, gdy zostały co najmniej 2 oferty).
# Szansa rośnie, gdy rywal ma w tej dzielnicy więcej reputacji niż Ty.
const RIVAL_TAKE_CHANCE := 35
# Łagodny start: do 5 zleceń rywale mają 30% siły i próbują raz na turę,
# do 11 zleceń 60%, od 12 zleceń pełna siła. Puste tury przy 1 dzielnicy zostają.
const RIVAL_RAMP_JOBS := [6,12]
func rival_ramp() -> float:
	if jobs_done < RIVAL_RAMP_JOBS[0]: return 0.3
	if jobs_done < RIVAL_RAMP_JOBS[1]: return 0.6
	return 1.0
func rival_take() -> void:
	if not sparse_market:
		rival_take_classic()
		return
	if jobs_done < 2 or (away() and not branch) or market_wave < 0: return
	if rival_wave != market_wave:
		rival_wave = market_wave
		rival_steps = 0
	var phase := fposmod(market_time,WINDOW)
	var due := 2 if phase >= 38.0 else (1 if phase >= 18.0 else 0)
	if jobs_done < RIVAL_RAMP_JOBS[1]: due = mini(due,1)
	while rival_steps < due:
		rival_steps += 1
		rival_attempt(rival_steps)

func rival_take_classic() -> void:
	if jobs_done == 0 or (away() and not branch): return
	if fposmod(market_time,WINDOW) < 20.0 or market_wave == rival_wave or market_wave % 2 != 1: return
	var rng := wave_rng(market_wave,41)
	var rival := rng.randi_range(0,rival_count()-1)
	var zone := rng.randi_range(0,zone_count()-1)
	rival_wave = market_wave
	# Each rival has its own private lead. Those leads do not consume the player's
	# referral or the same public listing, even when both firms know the district.
	if rng.randi_range(1,100) <= referral_chance_for_rep(rival_district_rep(zone,rival)):
		var referral_district := rival_key(zone,rival)
		rival_wins[referral_district] = mini(RIVAL_CAP,int(rival_wins.get(referral_district,0))+2)
		return
	var doable := 0
	for id in market:
		if quote_visible(id) and missing_requirements(id).is_empty(): doable += 1
	for id in market.keys():
		if not quote_visible(id) or id < LOT_START or is_referral(id) or district_for_job(id) != zone: continue
		# Never take the last job the player can do.
		if doable <= 1 and missing_requirements(id).is_empty(): continue
		market[id] = 0
		var key := rival_key(zone,rival)
		rival_wins[key] = mini(RIVAL_CAP,int(rival_wins.get(key,0))+1)
		return

func rival_attempt(step: int) -> void:
	var rng := wave_rng(market_wave,41+step*7)
	var options: Array[int] = []
	for id in market:
		if id >= LOT_START and quote_visible(id) and not is_referral(id) and not (active and job == id): options.append(id)
	if options.is_empty() or (step >= 2 and options.size() < 2): return
	var id := options[rng.randi_range(0,options.size()-1)]
	var zone := district_for_job(id)
	var by := 0
	for r in rival_ids():
		if rival_district_rep(zone,r) > rival_district_rep(zone,by): by = r
	if rng.randi_range(1,100) <= 35: by = rng.randi_range(0,rival_count()-1)
	var mine := district_rep(zone)
	var chance := RIVAL_TAKE_CHANCE + clampi((rival_district_rep(zone,by)-mine)/2,-25,25)
	if by == aggressor_id(): chance += 10
	if mine >= DOMINANCE: chance = mini(chance,15)
	chance = roundi(chance*rival_ramp())
	if rng.randi_range(1,100) > chance: return
	market[id] = 0
	var key := rival_key(zone,by)
	rival_wins[key] = mini(RIVAL_CAP,int(rival_wins.get(key,0))+1)
	rival_taken.append({"id":id,"by":by})
	branch_events.append("%s zabrał zlecenie: %s" % [firm_name(by),zone_name(zone)])

func offers() -> Array[int]:
	refresh_market()
	ensure_actionable()
	rival_take()
	rival_tick()
	var ids: Array[int] = []
	if referral_id() >= 0: ids.append(referral_id())
	for id in market:
		if quote_visible(id) and id not in ids: ids.append(id)
	return ids

func next_wave() -> int: return ceili(WINDOW-fposmod(market_time,WINDOW))

func job_tools(id: int) -> Array[int]:
	var needed: Array[int] = []
	if not valid_job(id): return needed
	needed.assign(TRADE_TOOLS[trade_id(id)])
	var d := details(id)
	for task in d.get("tasks",[]):
		if task.size() <= 3: continue
		var tool := int(task[3])
		if tool > 0 and tool not in needed: needed.append(tool)
	return needed

func non_cash_requirements(id: int) -> Array[String]:
	var missing: Array[String] = []
	if not valid_job(id): return missing
	var t := trade_id(id)
	for tool_id in job_tools(id):
		if tool_id in gear: continue
		for x in GEAR:
			if int(x.id) == tool_id:
				missing.append(str(x.name))
				break
	if t == 4:
		if reputation < 22: missing.append("22 pkt reputacji")
	if id >= LOT_START:
		var zone := district_for_job(id)
		if not zone_open(zone): missing.append("Odblokuj: " + zone_name(zone))
	if id < LOT_START and reputation < int(JOBS[id].gate):
		missing.append("%d pkt reputacji" % JOBS[id].gate)
	return missing

func missing_requirements(id: int) -> Array[String]:
	var missing := non_cash_requirements(id)
	var cost := materials(id)
	if cash < cost: missing.append("Budżet: %d zł (brakuje %d zł)" % [cost,cost-cash])
	return missing

func can_begin(id: int) -> bool:
	return not active and left(id) > 0 and missing_requirements(id).is_empty()

func begin(id: int) -> bool:
	if not can_begin(id): return false
	snapshot_job_cost(id)
	cash -= material_paid
	ledger("materials",material_paid)
	var from_referral := is_referral(id)
	open_job(id)
	if from_referral: referral.clear()
	return true

func snapshot_job_cost(id: int) -> void:
	travel_paid = travel_fee(id)
	material_paid = material_quote(id) + travel_paid

func open_job(id: int, quote: Dictionary = {}) -> void:
	original_details = (details(id) if quote.is_empty() else quote).duplicate(true)
	job = id
	active = true
	progress.clear()
	for _t in original_details.tasks: progress.append(0.0)

func hire() -> bool:
	if staffed() >= staff_limit() or not can_spend(price(HIRE_COST)) or firm_level < LV_HIRE: return false
	cash -= price(HIRE_COST)
	staff = staffed()+1
	helper = true
	sync_workers()
	return true

func staff_limit() -> int:
	var cap := int(LV_STAFF[clampi(firm_level,1,LV_MAX)])
	if away() and not branch: return mini(cap,1)
	return cap

func upgrade() -> bool:
	if upgraded: return upgrade_tool(0)
	if not can_spend(price(UPGRADE_COST)): return false
	cash -= price(UPGRADE_COST)
	upgraded = true
	return true

func equip_crew() -> bool:
	if not helper or crew_kit != 0 or not can_spend(price(KIT_COST)): return false
	cash -= price(KIT_COST)
	crew_kit = 1
	return true

func upgrade_crew() -> bool:
	if crew_kit < 1 or crew_kit >= CREW_KIT_MAX or not can_spend(crew_upgrade_cost()): return false
	cash -= crew_upgrade_cost()
	crew_kit += 1
	return true

func crew_upgrade_cost() -> int:
	return price(CREW_KIT_COSTS[mini(crew_kit+1,CREW_KIT_MAX)])

func crew_ready() -> bool:
	return helper and crew_kit > 0

func available(i: int) -> bool:
	if not active or i < 0 or i >= progress.size() or progress[i] >= 1.0: return false
	var tasks: Array = details(job).tasks
	for before in range(i):
		if (trade_id(job) == 4 or tasks[before][1] == tasks[i][1]) and progress[before] < 1.0: return false
	return true

func step(dt: float, player: int, crew: int) -> void:
	if not active: return
	var p := available(player)
	var h := available(crew) and (crew_can_do(crew) or (p and player == crew and can_team_up(crew)))
	if p and h:
		if player == crew:
			h = can_team_up(crew)
		elif shared_tool_busy(player,crew):
			h = false
	if p and h: parallel_time += dt
	var slow := event_slow(int(original_details.get("trade",0)))
	if p:
		var rate := tool_speed(task_tool(player))/slow
		if h and player == crew:
			rate *= [1.55,1.55,1.70,1.85,2.00][clampi(maxi(crew_kit,tool_level(7)),0,4)] + CREW_EXTRA*(main_crew_size()-1)
		progress[player] = minf(1.0, progress[player] + dt * rate / (float(original_details.tasks[player][2])*WORK_TIME_SCALE))
	if h and (not p or crew != player):
		var tool := task_tool(crew)
		var rate := .8*tool_speed(tool)
		if tool <= 0 and crew_kit >= 2: rate = [0.8,0.8,1.15,1.35,1.55][crew_kit]
		elif tool > 0 and tool_level(7) >= 2: rate *= [1.0,1.0,1.25,1.40,1.55][tool_level(7)]
		rate *= crew_speed()*crew_size_factor()/slow
		progress[crew] = minf(1.0, progress[crew] + dt * rate / (float(original_details.tasks[crew][2])*WORK_TIME_SCALE))

func ready_to_invoice() -> bool:
	if not active: return false
	for v in progress:
		if v < 1.0: return false
	return true

func invoice() -> int:
	if not ready_to_invoice(): return 0
	var finished := job
	var closed_quote := details(job)
	var from_label := str(closed_quote.get("client",""))
	var ordinary := not closed_quote.has("referral_from")
	last_new_referral = -1
	var reward: int = closed_quote.pay
	cash += reward
	ledger("income",reward)
	ledger("jobs",1)
	var stars := rate_job(closed_quote,helper)
	record_rating(stars)
	reputation += int(closed_quote.rep) + (1 if stars == 5 else 0)
	local_rep += int(closed_quote.rep)
	var zone_key := str(district_for_job(finished))
	district_points[zone_key] = district_rep(int(zone_key))+int(closed_quote.rep)
	jobs_done += 1
	if away(): away_jobs += 1
	if job < LOT_START:
		completed.append(job)
	else:
		last_closed[str(job)] = market_cycle()
	last_material = material_paid-travel_paid
	last_travel = travel_paid
	material_paid = 0
	travel_paid = 0
	legacy_active = false
	original_details.clear()
	job = -1
	active = false
	progress.clear()
	refresh_market()
	ensure_actionable()
	if ordinary: try_referral(finished,from_label)
	return reward

func parse_saved_quote(saved: Variant) -> Dictionary:
	if not saved is Dictionary: return {}
	if not saved.get("tasks") is Array or saved.tasks.is_empty() or saved.tasks.size() > 6: return {}
	if not saved.get("rooms") is Array or saved.rooms.is_empty() or saved.rooms.size() > 2: return {}
	if not saved.has("pay") or not saved.has("rep") or not saved.has("name") or not saved.has("client"): return {}
	var d: Dictionary = saved.duplicate(true)
	for key in ["pay","rep","gate","cost","trade"]:
		if d.has(key): d[key] = maxi(0,int(d[key]))
	for i in range(d.tasks.size()):
		var task: Variant = d.tasks[i]
		if not task is Array or task.size() < 3: return {}
		var normalized: Array = [str(task[0]),clampi(int(task[1]),0,1),maxf(.1,float(task[2]))]
		if task.size() > 3:
			normalized.append(clampi(int(task[3]),-1,6))
		d.tasks[i] = normalized
	if d.has("room_trades"):
		if d.room_trades is Array and d.room_trades.size() == d.rooms.size():
			for i in range(d.room_trades.size()): d.room_trades[i] = clampi(int(d.room_trades[i]),0,TRADES.size()-1)
		else:
			d.erase("room_trades")
	if d.has("room_scopes"):
		if d.room_scopes is Array and d.room_scopes.size() == d.rooms.size():
			for i in range(d.room_scopes.size()): d.room_scopes[i] = str(d.room_scopes[i])
		else:
			d.erase("room_scopes")
	return d

func snapshot() -> Dictionary:
	refresh_market()
	ensure_actionable()
	var records := city_records.duplicate(true)
	records[str(city_id)] = capture_city_record()
	return {"version":SAVE_VERSION,"city_id":home_city,"current_city":city_id,"company_name":company_name,"campaign_level":campaign_level,
		"van":van,"home_van_level":home_van_level,"branch_van_level":branch_van_level,"wholesale":wholesale,"supplier":supplier,"legacy_wholesale":legacy_wholesale,"expanded":expanded,"branch":branch,"away_jobs":away_jobs,"extra_branches":extra_branches.duplicate(),"expansion_pick":expansion_pick,"branch_vans":branch_vans.duplicate(),"side_crews":side_crews.duplicate(true),"boss_on":boss_on,"firm_level":firm_level,"city_records":records,"travel_paid":travel_paid,"gear":gear.duplicate(),"pro_tools":pro_tools.duplicate(),"unlocked":unlocked.duplicate(),"material_paid":material_paid,
		"career_seed":career_seed,"market_wave":market_wave,"market_board":market_board(),"active_quote":original_details.duplicate(true) if active else {},
		"legacy_active":legacy_active,"market_time":market_time,"saved_at":Time.get_unix_time_from_system(),"ladder":ladder,"renovation":renovation,"last_closed":last_closed.duplicate(),"jobs_done":jobs_done,"job":job,"completed":completed.duplicate(),"cash":cash,"reputation":reputation,"helper":helper,"crew_kit":crew_kit,"upgraded":upgraded,"active":active,"progress":progress.duplicate(),"parallel_time":parallel_time,"crew_until":crew_until,"local_rep":local_rep,"equipment":equipment_record(),"branch_events":branch_events.duplicate(),"economy":economy_record()}

func restore(d: Dictionary) -> void:
	var version := int(d.get("version",0))
	if version < 1 or version > SAVE_VERSION: return
	var stored_city := int(d.get("city_id",0)) if version >= 5 else 0
	if not use_city(stored_city): use_city(0)
	legacy_districts = version < 11
	campaign_level = clampi(int(d.get("campaign_level",0)),0,CAMPAIGN_MAX)
	van = version >= 8 and bool(d.get("van",false))
	home_van_level = clampi(int(d.get("home_van_level",int(van))),0,VAN_MAX_LEVEL)
	branch_van_level = clampi(int(d.get("branch_van_level",0)),0,VAN_MAX_LEVEL)
	wholesale = clampi(int(d.get("wholesale",0)),0,WHOLESALE_MAX) if version >= 8 else 0
	legacy_wholesale = wholesale if version < 13 else clampi(int(d.get("legacy_wholesale",0)),0,WHOLESALE_MAX)
	supplier = clampi(int(d.get("supplier",0)),0,maxi(0,Cities.suppliers(int(d.get("current_city",stored_city))).size()-1))
	expanded = van and bool(d.get("expanded",false))
	branch = expanded and bool(d.get("branch",false))
	away_jobs = maxi(0,int(d.get("away_jobs",0))) if expanded else 0
	expansion_pick = int(d.get("expansion_pick",-1)) if expanded else -1
	if not Cities.valid(expansion_pick) or expansion_pick == home_city: expansion_pick = -1
	extra_branches.clear()
	branch_vans.clear()
	side_crews.clear()
	if branch:
		for c in d.get("extra_branches",[]):
			if Cities.valid(int(c)) and int(c) != home_city and int(c) != expansion_city() and int(c) not in extra_branches: extra_branches.append(int(c))
		var vans: Variant = d.get("branch_vans",{})
		if vans is Dictionary:
			for k in vans: branch_vans[str(k)] = clampi(int(vans[k]),0,VAN_MAX_LEVEL)
	for c in d.get("side_crews",[]):
		if c is Dictionary and c.has("city") and c.has("id") and c.get("quote") is Dictionary:
			side_crews.append({"city":int(c.city),"id":int(c.id),"quote":c.quote.duplicate(true),"until":float(c.get("until",0.0)),"district":int(c.get("district",0))})
	boss_on = bool(d.get("boss_on",false))
	var stored_records: Variant = d.get("city_records",{}) if version >= 8 else {}
	city_records.clear()
	if stored_records is Dictionary:
		for id in range(Cities.PLAYABLE.size()):
			var key := str(id)
			var entry: Variant = stored_records.get(key,{})
			if entry is Dictionary: city_records[key] = entry.duplicate(true)
	var current := int(d.get("current_city",home_city))
	if expanded and current == expansion_city():
		load_city_layout(expansion_city())
	elif current in extra_branches:
		load_city_layout(current)
	if version >= 6:
		career_seed = clampi(int(d.get("career_seed", career_seed)),1,2147483648)
	company_name = Cities.clean_name(str(d.get("company_name",DEFAULT_COMPANY)))
	if company_name.is_empty(): company_name = DEFAULT_COMPANY
	var now := Time.get_unix_time_from_system()
	market_time = maxf(0.0,float(d.get("market_time",0))) + clampf(now - float(d.get("saved_at",now)),0.0,86400.0)
	ladder = bool(d.get("ladder",false))
	renovation = ladder and bool(d.get("renovation",false))
	gear = []
	unlocked = [0]
	for v in d.get("gear",[]):
		var gear_id := int(v)
		if gear_id >= 1 and gear_id <= 7 and gear_id not in gear: gear.append(gear_id)
	if version < 4:
		if ladder: gear.append(1)
		if renovation: gear.append(2)
		if ladder and int(d.get("reputation",0)) >= 3: unlocked.append(1)
		if renovation and int(d.get("reputation",0)) >= 8: unlocked.append(2)
	else:
		restore_zones(d.get("unlocked",[0]))
	if legacy_districts:
		for key in city_records:
			var record: Dictionary = city_records[key]
			if not record.has("unlocked"): continue
			var data: Array[int] = []
			for z in record.unlocked: data.append(int(z))
			var city_layout: Script = load(Cities.PLAYABLE[int(key)].layout)
			for z in range(3,city_layout.DISTRICT_OLD_ZONE.size()):
				if int(city_layout.DISTRICT_OLD_ZONE[z]) in data: data.append(z)
			record["unlocked"] = data
		legacy_districts = false
	pro_tools.clear()
	var saved_pro: Variant = d.get("pro_tools",[])
	if saved_pro is Array:
		for item in saved_pro:
			var tool := int(item)
			if tool in gear and tool not in pro_tools: pro_tools.append(tool)
	material_paid = maxi(0,int(d.get("material_paid",0))) if version >= 4 else 0
	travel_paid = clampi(int(d.get("travel_paid",0)),0,material_paid) if version >= 8 else 0
	market_wave = -1
	market.clear()
	detail_cache.clear()
	legacy_active = false
	original_details.clear()
	var saved_closed: Variant = d.get("last_closed",{}) if version >= 4 else {}
	last_closed = saved_closed.duplicate() if saved_closed is Dictionary else {}
	jobs_done = maxi(0,int(d.get("jobs_done",0)))
	cash = maxi(0,int(d.get("cash",0)))
	reputation = maxi(0,int(d.get("reputation",0)))
	helper = bool(d.get("helper",false))
	upgraded = bool(d.get("upgraded",false))
	crew_kit = clampi(int(d.get("crew_kit",1 if version == 1 and helper else 0)),0,CREW_KIT_MAX)
	parallel_time = maxf(0.0,float(d.get("parallel_time",0)))
	if version >= 9: restore_referral(city_records.get(str(city_id),{}))
	else: restore_referral({})
	var id := int(d.get("job",-1))
	completed.clear()
	active = false
	job = -1
	progress.clear()
	if version == 1:
		for i in range(clampi(id,0,3)): completed.append(i)
	else:
		var packages: Variant = d.get("completed",[])
		if packages is Array:
			for item in packages:
				var candidate := int(item)
				if candidate >= 0 and candidate < JOBS.size() and candidate not in completed: completed.append(candidate)
	if version < 3: jobs_done = completed.size()
	if version >= 7:
		restore_board(d.get("market_board",[]),int(d.get("market_wave",-1)))
	if d.get("active",false) and valid_job(id) and (version >= 3 or id < (3 if version == 1 else LOT_START)) and id not in completed:
		legacy_active = version < 4 or bool(d.get("legacy_active",false))
		var quote := previous_details(id)
		if legacy_active:
			quote = old_details(id,true).duplicate(true)
			quote["rooms"] = previous_rooms(id,quote)
			quote["trade"] = trade_id(id)
		if version >= 6:
			var saved_quote := parse_saved_quote(d.get("active_quote",{}))
			if not saved_quote.is_empty(): quote = saved_quote
		open_job(id,quote)
		var saved: Variant = d.get("progress",[])
		if saved is Array and saved.size() == progress.size():
			for i in range(progress.size()): progress[i] = clampf(float(saved[i]),0,1)

	restore_economy(d.get("economy",{}))
	firm_level = clampi(int(d.get("firm_level",0)),0,LV_MAX)
	if version >= 10:
		restore_equipment(d.get("equipment",{}))
		local_rep = maxi(0,int(d.get("local_rep",0)))
		restore_rivals(city_records.get(str(city_id),{}))
		crew_until = float(d.get("crew_until",-1.0)) if active else -1.0
		branch_events.clear()
		for value in d.get("branch_events",[]): branch_events.append(str(value))
	else:
		crew_until = -1.0
		restore_rivals({})
		local_rep = reputation if not away() else 0
		staff = int(helper)
		if away():
			var home: Dictionary = city_records.get(str(home_city),{})
			home["local_rep"] = reputation
			if branch:
				home["equipment"] = equipment_record()
				home["completed"] = completed.duplicate()
			city_records[str(home_city)] = home
			if branch and not active:
				restore_equipment({})
				completed.clear()
	if firm_level <= 0: firm_level = derive_level()

# ---------------- v0.20: ekonomia tycoona ----------------
# Tydzień gry = 8 rotacji ofert (ok. 8,5 minuty). Na koniec tygodnia firma płaci
# pensje, leasing aut, czynsz baz i ratę kredytu. Raport pokazuje 8 ostatnich tygodni.
const WEEK := 8.0*WINDOW
const WAGE := 220
const WAGE_PER_LEVEL := 45
const VAN_LEASE := [0,80,110,150,200]
const RENT_HOME := 120
const RENT_BRANCH := 180
const HISTORY_WEEKS := 8
# Kredyt: limit rośnie z poziomem firmy. Można dobrać kolejny kredyt, póki
# całe zadłużenie (z odsetkami) mieści się w limicie.
const LOAN_CAP := [0,3000,8000,20000,45000,80000,140000]
const LOAN_PARTS := [0.1,0.25,0.5]
const LOAN_WEEKS := [8,12,16]
const OVERDRAFT_WEEKS := 10
const MAX_ALERTS := 6
const LOAN_INTEREST := 0.18
const OVERDRAFT_INTEREST := 0.30
const TRAIN_COST := 400
const WORKER_MAX_LEVEL := 5
const FIRST_NAMES := ["Marek","Kasia","Tomek","Ola","Bartek","Ewa","Piotr","Magda","Kuba","Ania","Rafał","Iza","Paweł","Gosia","Darek","Zuza","Wojtek","Basia"]
const EVENTS := [
	{"id":"calm","name":"Spokojny tydzień","desc":"Bez niespodzianek."},
	{"id":"winter","name":"Mróz","desc":"Dachy i budowy idą o 40% wolniej.","slow":1.4,"trades":[3,4]},
	{"id":"boom","name":"Boom remontowy","desc":"Nowe zlecenia płacą o 12% więcej.","pay":1.12},
	{"id":"prices","name":"Drożeją materiały","desc":"Materiały do nowych zleceń +15%.","materials":1.15},
	{"id":"sale","name":"Promocja w hurtowni","desc":"Materiały do nowych zleceń −10%.","materials":0.90},
	{"id":"grant","name":"Ulga dla firm","desc":"Zwrot 300 zł na konto.","cash":300},
	{"id":"claim","name":"Reklamacja","desc":"Klient zgłosił usterkę. Zdecyduj: poprawka albo odmowa."},
	{"id":"rain","name":"Deszczowy tydzień","desc":"Malowanie schnie wolniej: +20% czasu.","slow":1.2,"trades":[0]},
]
var week_done := -1
var week_stats: Dictionary = {}
var week_history: Array = []
var loan_left := 0
var loan_rate := 0
# Komunikaty do potwierdzenia przez gracza (reklamacja, debet w banku).
var alerts: Array = []
var event_id := "calm"
var ratings: Array = []
var last_rating := 0
var workers: Array = []

func current_week() -> int: return floori(market_time/WEEK)
func week_seconds_left() -> int: return maxi(0,ceili(float(current_week()+1)*WEEK-market_time))

func event() -> Dictionary:
	for e in EVENTS:
		if e.id == event_id: return e
	return EVENTS[0]

func event_pay() -> float: return float(event().get("pay",1.0))
func event_materials() -> float: return float(event().get("materials",1.0))
func event_slow(trade: int) -> float:
	var e := event()
	return float(e.get("slow",1.0)) if trade in e.get("trades",[]) else 1.0

func new_week_stats() -> Dictionary:
	return {"week":current_week(),"start_cash":cash,"income":0,"materials":0,"fixed":0,"events":0,"jobs":0,"event":event_id}

func ledger(kind: String, amount: int) -> void:
	if week_stats.is_empty(): week_stats = new_week_stats()
	week_stats[kind] = int(week_stats.get(kind,0)) + amount

func other_base_equipment() -> Dictionary:
	if not branch: return {}
	return city_records.get(str(other_city()),{}).get("equipment",{})

func all_workers() -> Array:
	var out: Array = workers.duplicate()
	if branch:
		for c in other_bases():
			for w in city_records.get(str(c),{}).get("equipment",{}).get("workers",[]): out.append(w)
	return out

func weekly_costs() -> Dictionary:
	var wages := 0
	for w in all_workers(): wages += WAGE + WAGE_PER_LEVEL*(int(w.get("level",1))-1)
	var lease := int(VAN_LEASE[clampi(home_van_level,0,4)])
	for c in branch_cities(): lease += int(VAN_LEASE[clampi(city_van_level(c),0,4)])
	var rent := roundi(RENT_HOME*Cities.price_scale(home_city))
	for c in branch_cities(): rent += roundi(RENT_BRANCH*Cities.price_scale(c))
	var loan := mini(loan_rate,loan_left)
	return {"wages":wages,"lease":lease,"rent":rent,"loan":loan,"total":wages+lease+rent+loan}

func close_week() -> void:
	var costs := weekly_costs()
	var fixed := int(costs.wages)+int(costs.lease)+int(costs.rent)
	cash -= fixed
	# Rata idzie tylko z wolnej gotówki: bank nie pożycza na spłatę samego siebie
	# (wcześniej debet finansował ratę i dług rósł co tydzień).
	var due := mini(loan_rate,loan_left)
	var paid := clampi(cash-RESERVE,0,due)
	cash -= paid
	loan_left = maxi(0,loan_left-paid)
	if paid < due: branch_events.append("Bank: rata %d zł przesunięta, zapłacono %d zł" % [due,paid])
	if loan_left == 0: loan_rate = 0
	costs["loan"] = paid
	costs["total"] = fixed+paid
	ledger("fixed",fixed+paid)
	cover_overdraft("Na koniec tygodnia zabrakło pieniędzy na pensje, leasing i czynsz.")
	week_stats["end_cash"] = cash
	week_stats["costs"] = costs
	week_history.append(week_stats.duplicate(true))
	while week_history.size() > HISTORY_WEEKS: week_history.pop_front()
	var profit := cash - int(week_stats.get("start_cash",cash))
	branch_events.append("Tydzień zamknięty: %s%d zł" % ["+" if profit >= 0 else "",profit])

func add_alert(a: Dictionary) -> void:
	alerts.append(a)
	while alerts.size() > MAX_ALERTS: alerts.pop_front()

func claim_cost() -> int: return price(250+150*(clampi(firm_level,1,LV_MAX)-1))
func claim_rep() -> int: return 5*clampi(firm_level,1,LV_MAX)

func new_claim() -> void:
	var cost := claim_cost()
	var lose := claim_rep()
	add_alert({"id":"claim","title":"Reklamacja od klienta","cost":cost,"rep":lose,
		"text":"Klient zgłosił usterkę po remoncie i chce poprawki. Poprawka kosztuje %d zł. Odmowa nic nie kosztuje, ale tracisz %d REP i dostajesz ocenę 1★ (niższe stawki)." % [cost,lose],
		"ok":"Popraw · %d zł" % cost,"alt":"Odmów · −%d REP" % lose})

# Debet: bank automatycznie dopisuje drogi kredyt, żeby firma mogła dalej działać.
func cover_overdraft(why: String) -> void:
	if cash >= 0: return
	var need := ceili(float(-cash+RESERVE)/500.0)*500
	var added := roundi(need*(1.0+OVERDRAFT_INTEREST))
	cash += need
	loan_left += added
	loan_rate = mini(loan_left,loan_rate+ceili(float(added)/float(OVERDRAFT_WEEKS)))
	branch_events.append("Bank: debet %d zł, spłata w ratach" % need)
	add_alert({"id":"bank","title":"Bank dał debet: %d zł" % need,
		"text":"%s Bank dopisał do kredytu %d zł (z odsetkami 30%%). Kredyt razem: %d zł, rata %d zł na tydzień. Szczegóły w Baza → Finanse." % [why,added,loan_left,loan_rate],
		"ok":"Rozumiem"})

# Gracz zamyka pierwszy komunikat; accept = główny przycisk.
func resolve_alert(accept: bool) -> void:
	if alerts.is_empty(): return
	var a: Dictionary = alerts.pop_front()
	if str(a.get("id","")) != "claim": return
	if accept:
		cash -= int(a.get("cost",0))
		ledger("events",-int(a.get("cost",0)))
		branch_events.append("Reklamacja poprawiona: −%d zł" % int(a.get("cost",0)))
		# Bez gotówki poprawka idzie na debet (wcześniej kasa schodziła pod zero,
		# a wczytanie gry kasowało ten dług).
		cover_overdraft("Zabrakło pieniędzy na poprawkę reklamacji.")
	else:
		reputation = maxi(0,reputation-int(a.get("rep",0)))
		record_rating(1)
		branch_events.append("Odmowa reklamacji: −%d REP, ocena 1★" % int(a.get("rep",0)))

func start_week(week: int) -> void:
	var rng := wave_rng(week,7700)
	var pool := EVENTS.duplicate()
	if average_rating() >= 4.2: pool = pool.filter(func(e): return e.id != "claim")
	var e: Dictionary = pool[rng.randi_range(0,pool.size()-1)] if rng.randi_range(1,100) <= 70 else EVENTS[0]
	event_id = e.id
	week_stats = new_week_stats()
	week_stats["week"] = week
	if e.has("cash"):
		cash += int(e.cash)
		ledger("events",int(e.cash))
	if e.id == "claim": new_claim()
	elif e.id != "calm": branch_events.append("%s: %s" % [e.name,e.desc])
	detail_cache.clear()

func process_weeks() -> bool:
	var now := current_week()
	if week_done < 0:
		week_done = now
		if week_stats.is_empty(): week_stats = new_week_stats()
		return false
	if now <= week_done: return false
	# Po długiej przerwie liczymy najwyżej dwa tygodnie kosztów.
	var closes := mini(2,now-week_done)
	for i in range(closes): close_week()
	week_done = now
	start_week(now)
	return true

func loan_cap() -> int: return int(LOAN_CAP[clampi(firm_level,1,LV_MAX)])
func loan_amount(i: int) -> int:
	if i < 0 or i >= LOAN_PARTS.size(): return 0
	return maxi(500,floori(loan_cap()*float(LOAN_PARTS[i])/500.0)*500)
func loan_owed(i: int) -> int: return roundi(loan_amount(i)*(1.0+LOAN_INTEREST))
func loan_new_rate(i: int) -> int: return ceili(float(loan_owed(i))/float(LOAN_WEEKS[i]))

func loan_block(i: int) -> String:
	if i < 0 or i >= LOAN_PARTS.size(): return "Brak takiego kredytu."
	if loan_left+loan_owed(i) > loan_cap(): return "Limit zadłużenia na poziomie %d: %d zł." % [firm_level,loan_cap()]
	return ""

func take_loan(i: int) -> bool:
	if not loan_block(i).is_empty(): return false
	var amount := loan_amount(i)
	cash += amount
	loan_left += loan_owed(i)
	loan_rate = mini(loan_left,loan_rate+loan_new_rate(i))
	ledger("events",amount)
	branch_events.append("Kredyt: +%d zł, oddasz %d zł" % [amount,loan_owed(i)])
	return true

func repay_loan() -> bool:
	if loan_left <= 0 or cash < loan_left: return false
	cash -= loan_left
	ledger("events",-loan_left)
	loan_left = 0
	loan_rate = 0
	return true

# Nadpłata z wolnej gotówki (zostawia rezerwę). Rata zostaje, kredyt kończy się szybciej.
func part_repay_amount() -> int:
	return mini(loan_left,floori(float(maxi(0,cash-RESERVE))/500.0)*500)

func repay_part() -> bool:
	var amount := part_repay_amount()
	if amount <= 0 or amount >= loan_left: return false
	cash -= amount
	ledger("events",-amount)
	loan_left -= amount
	loan_rate = mini(loan_rate,loan_left)
	return true

func new_worker(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return {"name":FIRST_NAMES[rng.randi_range(0,FIRST_NAMES.size()-1)],"speed":rng.randi_range(2,5),"quality":rng.randi_range(1,5),"level":1}

func sync_workers() -> void:
	while workers.size() < staffed(): workers.append(new_worker(career_seed+workers.size()*97+city_id*13))
	while workers.size() > staffed(): workers.pop_back()

func worker_speed(w: Dictionary) -> float:
	return (0.7+0.1*int(w.get("speed",3)))*(1.0+0.08*(int(w.get("level",1))-1))

func worker_quality(w: Dictionary) -> float:
	return clampf(float(w.get("quality",3))+0.3*(int(w.get("level",1))-1),1.0,6.0)

func crew_speed() -> float:
	sync_workers()
	if workers.is_empty(): return 1.0
	var total := 0.0
	for w in workers: total += worker_speed(w)
	return total/workers.size()

func crew_quality() -> float:
	sync_workers()
	if workers.is_empty(): return 3.0
	var total := 0.0
	for w in workers: total += worker_quality(w)
	return total/workers.size()

func train_cost(i: int) -> int:
	if i < 0 or i >= workers.size(): return 0
	return price(TRAIN_COST*int(workers[i].get("level",1)))

func train_worker(i: int) -> bool:
	sync_workers()
	if i < 0 or i >= workers.size() or int(workers[i].level) >= WORKER_MAX_LEVEL or not can_spend(train_cost(i)): return false
	cash -= train_cost(i)
	workers[i]["level"] = int(workers[i].level)+1
	return true

func average_rating() -> float:
	if ratings.is_empty(): return 3.5
	var total := 0.0
	for r in ratings: total += float(r)
	return total/ratings.size()

func rating_pay() -> float:
	return clampf(1.0+(average_rating()-3.5)*0.07,0.9,1.1)

func rate_job(quote: Dictionary, crew_helped: bool, side_id := -1) -> int:
	var rng := wave_rng(jobs_done+market_wave*7,9100)
	var tools := 0.0
	var count := 0
	for i in range(quote.get("tasks",[]).size()):
		# Druga ekipa: narzędzia z jej własnego zlecenia, nie z bieżącej roboty.
		var t := job_task_tool(side_id,quote.tasks[i],i) if side_id >= 0 else task_tool(i)
		if t >= 0:
			tools += tool_level(t)
			count += 1
	var score := 3.0 + (tools/maxi(1,count)-1.0)*0.45 + rng.randf_range(-0.7,0.7)
	if crew_helped: score += (crew_quality()-3.0)*0.35
	return clampi(roundi(score),1,5)

func record_rating(stars: int) -> void:
	last_rating = stars
	ratings.append(stars)
	while ratings.size() > 20: ratings.pop_front()

func economy_record() -> Dictionary:
	return {"week_done":week_done,"week_stats":week_stats.duplicate(true),"week_history":week_history.duplicate(true),
		"loan_left":loan_left,"loan_rate":loan_rate,"alerts":alerts.duplicate(true),"event_id":event_id,"ratings":ratings.duplicate(),"last_rating":last_rating}

func restore_economy(e: Variant) -> void:
	if not e is Dictionary: e = {}
	week_done = int(e.get("week_done",-1))
	var ws: Variant = e.get("week_stats",{})
	week_stats = ws.duplicate(true) if ws is Dictionary else {}
	week_history.clear()
	for w in e.get("week_history",[]):
		if w is Dictionary: week_history.append(w.duplicate(true))
	loan_left = maxi(0,int(e.get("loan_left",0)))
	loan_rate = maxi(0,int(e.get("loan_rate",0)))
	alerts.clear()
	for a in e.get("alerts",[]):
		if a is Dictionary and a.has("title"): alerts.append(a.duplicate(true))
	event_id = str(e.get("event_id","calm"))
	ratings.clear()
	for r in e.get("ratings",[]): ratings.append(clampi(int(r),1,5))
	last_rating = clampi(int(e.get("last_rating",0)),0,5)


# ---------------------------------------------------------------------------
# v0.21: rywale rosną sami, mogą pierwsi dojść do 100 REP w dzielnicy
# i prowadzą kampanie między sobą oraz przeciw graczowi.

func firm_name(id: int) -> String:
	if id < 0: return company_name
	var names := rival_names()
	return names[id] if id < names.size() else "Rywal"

func add_campaign(z: int,by: int,target: int,loss: int) -> void:
	campaigns.append({"z":z,"by":by,"target":target,"until":market_time+CAMPAIGN_SHOW,"loss":loss})
	while campaigns.size() > 12: campaigns.pop_front()

func active_campaigns(z := -1) -> Array:
	var out: Array = []
	for c in campaigns:
		if float(c.until) > market_time and (z < 0 or int(c.z) == z): out.append(c)
	return out

func campaign_label(c: Dictionary) -> String:
	var by := "Ty" if int(c.by) < 0 else firm_name(int(c.by))
	var target := "Twoja firma" if int(c.target) < 0 else firm_name(int(c.target))
	return "%s → %s" % [by,target]

func district_leader(z: int) -> int:
	# -2 = nikt nie dominuje; -1 = gracz; 0/1 = rywal.
	var best := -2
	var best_rep := DOMINANCE-1
	if zone_open(z) and district_rep(z) > best_rep:
		best = -1
		best_rep = district_rep(z)
	for id in rival_ids():
		if rival_district_rep(z,id) > best_rep:
			best = id
			best_rep = rival_district_rep(z,id)
	return best

func rival_home(id: int) -> int:
	var rng := wave_rng(0,77311+id*101)
	return rng.randi_range(0,maxi(0,zone_count()-1))

func rival_tick() -> void:
	if not rivals_grow or jobs_done == 0 or (away() and not branch) or market_wave < 0: return
	if rival_growth_wave < 0 or rival_growth_wave > market_wave: rival_growth_wave = market_wave-1
	var steps := mini(3,market_wave-rival_growth_wave)
	for i in range(steps):
		var wave := market_wave-steps+1+i
		rival_growth(wave)
		rival_campaign(wave)
	rival_growth_wave = market_wave

func rival_growth(wave: int) -> void:
	maybe_new_aggressor(wave)
	for id in rival_ids():
		var rng := wave_rng(wave,52021+id*37)
		var focus := rival_home(id) if rng.randi_range(1,100) <= 50 else rng.randi_range(0,zone_count()-1)
		var gain := rng.randi_range(1,2)
		if id == aggressor_id():
			focus = aggressor_focus(rng)
			gain = rng.randi_range(2,4)
		var key := rival_key(focus,id)
		var before := rival_district_rep(focus,id)
		rival_wins[key] = mini(RIVAL_CAP,int(rival_wins.get(key,0))+gain)
		if before < DOMINANCE and rival_district_rep(focus,id) >= DOMINANCE and district_rep(focus) < DOMINANCE:
			branch_events.append("%s dominuje: %s" % [firm_name(id),zone_name(focus)])

func rival_campaign(wave: int) -> void:
	var rng := wave_rng(wave,63107)
	var roll := rng.randi_range(1,100)
	if aggressor_id() >= 0 and roll > RIVAL_CAMPAIGN_CHANCE and roll <= RIVAL_CAMPAIGN_CHANCE+10:
		aggressor_campaign(rng)
		return
	if roll > RIVAL_CAMPAIGN_CHANCE: return
	var by := rng.randi_range(0,rival_count()-1)
	# Atakujący wybiera dzielnicę, w której ktoś inny jest najmocniejszy.
	var best_z := -1
	var best_target := -2
	var best_rep := 14
	for z in range(zone_count()):
		for other in rival_ids():
			if other == by: continue
			if rival_district_rep(z,other) > best_rep:
				best_z = z; best_target = other; best_rep = rival_district_rep(z,other)
		if zone_open(z) and district_rep(z) > best_rep and district_rep(z) >= 15:
			best_z = z; best_target = -1; best_rep = district_rep(z)
	if best_z < 0: return
	for c in active_campaigns(best_z):
		if int(c.by) == by: return
	var loss := 0
	if rng.randi_range(1,100) <= 65:
		loss = mini(best_rep,rng.randi_range(3,6+floori(float(rival_district_rep(best_z,by))/20.0)))
		if best_target < 0:
			district_points[str(best_z)] = maxi(0,district_rep(best_z)-loss)
		else:
			var key := rival_key(best_z,best_target)
			rival_losses[key] = int(rival_losses.get(key,0))+loss
	add_campaign(best_z,by,best_target,loss)
	if best_target < 0:
		branch_events.append("%s: kampania przeciw Tobie, %s" % [firm_name(by),"−%d REP" % loss if loss > 0 else "bez skutku"])


# ---------------------------------------------------------------------------
# v0.22: kolejne ekipy w jednej bazie. Co 6 osób powstaje osobna ekipa
# (3 osoby), która sama bierze zlecenie z tablicy ofert tej bazy.

func side_slots(people: int) -> int:
	if firm_level < LV_SIDE_CREWS: return 0
	return floori(float(people)/float(CREW_SPLIT))

func main_crew_size() -> int:
	return maxi(1,staffed()-SIDE_CREW_SIZE*side_slots(staffed()))

# v0.31: każda kolejna osoba w głównej ekipie przyspiesza jej pracę na budowie
# (samodzielną, wspólną z Tobą i wysłaną bez Ciebie), nie tylko przy wysyłce.
const CREW_EXTRA := 0.35
func crew_size_factor() -> float:
	return 1.0 + CREW_EXTRA*(main_crew_size()-1)

func side_busy_in(c: int) -> int:
	var n := 0
	for crew in side_crews:
		if int(crew.city) == c: n += 1
	return n

func side_slots_free_in(c: int, people: int) -> int:
	return maxi(0,side_slots(people)-side_busy_in(c))

func side_lots() -> Array[int]:
	var out: Array[int] = []
	for crew in side_crews:
		if int(crew.city) == city_id: out.append(lot_for_job(int(crew.id)))
	return out

func side_crews_here() -> Array:
	var out: Array = []
	for crew in side_crews:
		if int(crew.city) == city_id: out.append(crew)
	return out

func side_block(id: int) -> String:
	if away() and not branch: return "Najpierw otwórz tu oddział."
	if side_slots(staffed()) == 0: return "Druga ekipa od %d osób w tej bazie." % CREW_SPLIT
	if side_slots_free_in(city_id,staffed()) == 0: return "Wszystkie ekipy są zajęte."
	if not valid_job(id) or id < LOT_START or is_referral(id) or id == job or not quote_visible(id): return "Oferta niedostępna."
	if not missing_requirements(id).is_empty(): return "Brakuje sprzętu lub dzielnicy."
	var quote := details(id)
	for i in range(quote.tasks.size()):
		if not crew_has_tool(job_task_tool(id,quote.tasks[i],i)): return "Ekipa potrzebuje zestawu fachowego."
	if not can_spend(materials(id)): return "Za mało gotówki na materiały."
	return ""

func side_seconds(id: int, quote: Dictionary) -> float:
	var seconds := 0.0
	for i in range(quote.tasks.size()):
		var task: Array = quote.tasks[i]
		seconds += float(task[2])*WORK_TIME_SCALE/(.8*tool_speed(job_task_tool(id,task,i)))
	seconds *= float(VAN_CREW_FACTORS[van_level()])
	seconds *= event_slow(int(quote.get("trade",0)))/crew_speed()
	return maxf(4.0*WORK_TIME_SCALE,seconds/(1.0+.35*(SIDE_CREW_SIZE-1)))

func send_side_crew(id: int) -> bool:
	if not side_block(id).is_empty(): return false
	var quote := details(id).duplicate(true)
	var cost := materials(id)
	cash -= cost
	ledger("materials",cost)
	side_crews.append({"city":city_id,"id":id,"quote":quote,"until":market_time+side_seconds(id,quote),"district":district_for_job(id)})
	market.erase(id)
	last_closed[str(id)] = market_cycle()
	branch_events.append("%s: kolejna ekipa ruszyła" % Cities.name_for(city_id))
	return true

func try_side_auto() -> bool:
	if not branch or not auto_on or auto_level <= 0 or side_slots_free_in(city_id,staffed()) == 0: return false
	var best_id := -1
	var best_profit := 0
	for id in offers():
		if id == job or is_referral(id) or not side_block(id).is_empty(): continue
		var quote := details(id)
		if not auto_offer_allowed(id,quote): continue
		var profit := int(quote.pay) - materials(id)
		if profit > best_profit:
			best_profit = profit
			best_id = id
	return best_id >= 0 and send_side_crew(best_id)

func settle_side_crews() -> bool:
	var changed := false
	for crew in side_crews.duplicate():
		if float(crew.until) > market_time: continue
		side_crews.erase(crew)
		var quote: Dictionary = crew.quote
		var reward := int(quote.pay)
		cash += reward
		ledger("income",reward)
		ledger("jobs",1)
		var stars := rate_job(quote,true,int(crew.id))
		record_rating(stars)
		var gain := int(quote.rep)
		reputation += gain + (1 if stars == 5 else 0)
		jobs_done += 1
		var c := int(crew.city)
		var zone := str(int(crew.district))
		if c == city_id:
			local_rep += gain
			district_points[zone] = district_rep(int(zone))+gain
		else:
			var record: Dictionary = city_records.get(str(c),{})
			record["local_rep"] = int(record.get("local_rep",0))+gain
			var points: Dictionary = record.get("district_points",{})
			points[zone] = int(points.get(zone,0))+gain
			record["district_points"] = points
			city_records[str(c)] = record
		branch_events.append("%s: ekipa skończyła · +%d zł" % [Cities.name_for(c),reward])
		changed = true
	return changed


# ---------------------------------------------------------------------------
# v0.25: ceny zależne od miasta. Szczecin: zakupy droższe, dzielnice dużo droższe
# i wymagają pracownika albo sprzętu na poziomie 2-3.

func price(base: Variant) -> int:
	var scale := Cities.price_scale(city_id)
	if is_equal_approx(scale,1.0): return int(base)
	return roundi(float(base)*scale/10.0)*10

func zone_fee(z: int) -> int:
	return roundi(float(ZONE_FEES[z])*Cities.zone_fee_scale(city_id)/10.0)*10

func zone_level_need(z: int) -> int:
	var levels: Array = Cities.zone_levels(city_id)
	if z < 1 or levels.is_empty(): return 0
	return int(levels[mini(z,levels.size()-1)])

func crew_tier() -> int:
	var best := 1
	sync_workers()
	for w in workers: best = maxi(best,int(w.get("level",1)))
	for id in range(8):
		if id == 0 or id in gear: best = maxi(best,tool_level(id))
	return best

func zone_level_ok(z: int) -> bool:
	return crew_tier() >= zone_level_need(z)


# ---------------------------------------------------------------------------
# v0.26: powód, dla którego przycisk zakupu jest nieaktywny.

func cash_block(cost: int) -> String:
	if can_spend(cost): return ""
	return "Brakuje %d zł (koszt %d + rezerwa %d)" % [cost+RESERVE-cash,cost,RESERVE]

func expansion_block() -> String:
	if expanded: return ""
	if not van: return "Najpierw kup dostawczak (Garaż)."
	if jobs_done < EXPANSION_JOBS: return "Potrzeba %d zleceń (masz %d)" % [EXPANSION_JOBS,jobs_done]
	if firm_level < LV_EXPANSION: return level_note(LV_EXPANSION)
	return cash_block(price(EXPANSION_COST))

func branch_block() -> String:
	if branch: return ""
	if not expanded: return "Najpierw wejdź na drugi rynek."
	if firm_level < LV_BRANCH: return level_note(LV_BRANCH)
	if active: return "Najpierw skończ bieżące zlecenie."
	if away_jobs < BRANCH_JOBS: return "Potrzeba %d zleceń w drugim mieście (masz %d)" % [BRANCH_JOBS,away_jobs]
	return cash_block(price(BRANCH_COST))

func van_block() -> String:
	if away() and not branch: return "Auto kupisz po otwarciu filii."
	if van_level() == 0:
		if firm_level < LV_VAN: return level_note(LV_VAN)
		return cash_block(price(VAN_COST))
	if van_level() >= VAN_MAX_LEVEL: return ""
	return cash_block(van_upgrade_cost())

func hire_block() -> String:
	if staffed() >= staff_limit():
		return "Limit %d osób. Więcej na wyższym poziomie firmy." % staff_limit() if staff_limit() < STAFF_MAX else "Pełna ekipa (%d)." % STAFF_MAX
	if firm_level < LV_HIRE: return level_note(LV_HIRE)
	return cash_block(price(HIRE_COST))

func auto_block() -> String:
	if firm_level < LV_AUTO: return level_note(LV_AUTO)
	if not branch: return "Automat po otwarciu filii."
	if not helper: return "Najpierw zatrudnij pomocnika w tej bazie."
	if auto_level >= AUTO_MAX_LEVEL: return ""
	return cash_block(price(AUTO_FEES[auto_level+1]))


# ---------------------------------------------------------------------------
# v0.30: poziomy firmy. Awans kosztuje punkty reputacji i gotówkę
# i odblokowuje kolejne możliwości rozwoju.
const LV_MAX := 6
const LV_NAMES := ["","Jednoosobowa działalność","Mała ekipa","Firma remontowa","Firma z filią","Sieć oddziałów","Holding budowlany"]
const LV_REP_COST := [0,0,15,50,120,250,400]
const LV_CASH_COST := [0,0,800,2500,6000,12000,25000]
const LV_STAFF := [0,0,1,3,6,12,12]
const LV_HIRE := 2
const LV_VAN := 2
const LV_WHOLESALE := [0,2,3,4,5]
const LV_EXPANSION := 3
const LV_CAMPAIGN := 3
const LV_BRANCH := 4
const LV_AUTO := 4
const LV_MORE_BRANCHES := 5
const LV_BUILD := 5
const LV_SIDE_CREWS := 5
const LV_BOSS := 6
const LV_PERKS := [[],
	["Pracujesz sam","Malowanie i podłogi","Drabina i pilarka"],
	["Pomocnik do każdej pracy","Dostawczak","1. kontrakt z hurtownią"],
	["Reszta sprzętu: płytki, dachy, zestaw fachowy","Wyjazd do innego miasta","Kampanie przeciw rywalom","Do 3 osób, hurtownia poz. 2"],
	["Filia w drugim mieście","Automat zleceń","Do 6 osób, hurtownia poz. 3"],
	["Kolejne oddziały w województwie","Budowa domów (betoniarka, niwelator)","Druga i trzecia ekipa, do 12 osób","Hurtownia poz. 4"],
	["Tryb prezesa: siedziba pracuje samymi ekipami","Pełnia możliwości firmy"]]
var firm_level := 1

func _init() -> void:
	# Tylko testy: stare testy sprawdzają mechaniki bez blokad poziomu.
	var forced := OS.get_environment("WALEK_TEST_LEVEL")
	if not forced.is_empty():
		firm_level = clampi(int(forced),1,LV_MAX)
		sparse_market = false

func gear_level(id: int) -> int:
	match id:
		1, 3: return 1
		2, 4, 7: return 3
		5, 6: return LV_BUILD
	return 1

func level_note(level: int) -> String:
	return "Wymaga poziomu firmy %d (%s)" % [level,LV_NAMES[clampi(level,1,LV_MAX)]]

func next_level_block() -> String:
	if firm_level >= LV_MAX: return "Najwyższy poziom."
	var n := firm_level+1
	if reputation < int(LV_REP_COST[n]): return "Brakuje %d REP (masz %d z %d)" % [int(LV_REP_COST[n])-reputation,reputation,int(LV_REP_COST[n])]
	return cash_block(int(LV_CASH_COST[n]))

func level_up() -> bool:
	if not next_level_block().is_empty(): return false
	var n := firm_level+1
	reputation -= int(LV_REP_COST[n])
	cash -= int(LV_CASH_COST[n])
	ledger("levels",int(LV_CASH_COST[n]))
	firm_level = n
	branch_events.append("Awans firmy: poziom %d" % n)
	return true

func derive_level() -> int:
	# Stare zapisy: poziom zgodny z tym, co firma już ma.
	var lv := 1
	if helper or van or wholesale > 0: lv = 2
	if expanded or 2 in gear or 4 in gear or campaign_level > 0: lv = 3
	if branch: lv = 4
	if not extra_branches.is_empty() or 5 in gear or staff > 6: lv = 5
	if boss_on: lv = 6
	return lv


# ---------------------------------------------------------------------------
# v0.30: groźny rywal. W Szczecinie od startu ma przejęte dzielnice; w innych
# miastach może się pojawić. Goni gracza tam, gdzie gracz jest najmocniejszy.
var aggressor := -1

func aggressor_id() -> int:
	if aggressor >= 0 and aggressor < rival_count(): return aggressor
	var info: Dictionary = Cities.PLAYABLE[city_id].get("aggressor",{})
	return int(info.get("id",-1)) if not info.is_empty() else -1

func aggressor_start(z: int, id: int) -> int:
	if id != aggressor_id(): return 0
	var info: Dictionary = Cities.PLAYABLE[city_id].get("aggressor",{})
	var start: Dictionary = info.get("districts",{})
	return int(start.get(str(z),0))

func aggressor_focus(rng: RandomNumberGenerator) -> int:
	var id := aggressor_id()
	if rng.randi_range(1,100) <= 60:
		# Depcze po piętach: tam, gdzie gracz ma najwięcej, a rywal jeszcze go nie przegonił.
		var best := -1
		var best_rep := 4
		for z in range(zone_count()):
			if district_rep(z) > best_rep and rival_district_rep(z,id) < district_rep(z)+15:
				best = z; best_rep = district_rep(z)
		if best >= 0: return best
	var weakest := 0
	var low := 100000
	for z in range(zone_count()):
		var r := rival_district_rep(z,id)
		if r < DOMINANCE+20 and r > 0 and r < low:
			low = r; weakest = z
	return weakest

func maybe_new_aggressor(wave: int) -> void:
	if aggressor_id() >= 0 or jobs_done < 25: return
	var rng := wave_rng(wave,88411)
	if rng.randi_range(1,150) != 1: return
	aggressor = rng.randi_range(0,rival_count()-1)
	branch_events.append("%s rośnie w siłę w mieście %s!" % [firm_name(aggressor),Cities.name_for(city_id)])

func aggressor_campaign(rng: RandomNumberGenerator) -> void:
	var by := aggressor_id()
	var best_z := -1
	var best_rep := 14
	for z in range(zone_count()):
		if zone_open(z) and district_rep(z) > best_rep:
			best_z = z; best_rep = district_rep(z)
	if best_z < 0: return
	for c in active_campaigns(best_z):
		if int(c.by) == by: return
	var loss := 0
	if rng.randi_range(1,100) <= 70:
		loss = mini(best_rep,rng.randi_range(4,8+floori(float(rival_district_rep(best_z,by))/25.0)))
		district_points[str(best_z)] = maxi(0,district_rep(best_z)-loss)
	add_campaign(best_z,by,-1,loss)
	branch_events.append("%s: kampania przeciw Tobie, %s" % [firm_name(by),"−%d REP" % loss if loss > 0 else "bez skutku"])
