extends RefCounted
const SOURCE := "https://api.sejm.gov.pl/eli/acts/DU/1975/91/text.html"
const HISTORICAL := [
	"Biała Podlaska","Białystok","Bielsko-Biała","Bydgoszcz","Chełm","Ciechanów",
	"Częstochowa","Elbląg","Gdańsk","Gorzów Wielkopolski","Jelenia Góra","Kalisz",
	"Katowice","Kielce","Konin","Koszalin","Kraków","Krosno","Legnica","Leszno","Lublin",
	"Łomża","Łódź","Nowy Sącz","Olsztyn","Opole","Ostrołęka","Piła","Piotrków Trybunalski",
	"Płock","Poznań","Przemyśl","Radom","Rzeszów","Siedlce","Sieradz","Skierniewice","Słupsk",
	"Suwałki","Szczecin","Tarnobrzeg","Tarnów","Toruń","Wałbrzych","Warszawa","Włocławek",
	"Wrocław","Zamość","Zielona Góra"
]
# IDs are append-only and identify the local career save, independent of list ordering.
const PLAYABLE := [
	{"name":"Białogard","layout":"res://city_layout.gd","art":"res://art/city_bialogard.svg","zones":["Osiedle","Śródmieście","Za Liśnicą","Szosa Połczyńska"],"key":"bialogard","teryt":"3201","export":"13.03.2026",
		"suppliers":[{"name":"Skład Budowlany Parsęta","note":"Jedyna hurtownia w mieście.","rates":[0,12,22,28,33],"fees":[0,450,1050,2100,3800]}]},
	{"name":"Koszalin","layout":"res://city_koszalin.gd","art":"res://art/city_koszalin.svg","zones":["Przy dworcu","Śródmieście","Przy parku","Południe centrum","Piłsudskiego","Za Zwycięstwa"],"key":"koszalin","teryt":"3261","export":"03.10.2026",
		"suppliers":[{"name":"Hurtownia Bałtyk","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,380,900,1900,3400]},
			{"name":"Megaskład Pomorze","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,700,1500,2900,5200]}]},
	{"name":"Szczecin","layout":"res://city_szczecin.gd","art":"res://art/city_szczecin.svg","zones":["Stare Miasto","Centrum","Nowe Miasto","Śródmieście-Zachód","Śródmieście-Północ","Łasztownia","Turzyn","Pogodno","Łękno","Niebuszewo","Drzetowo-Grabowo","Arkońskie-Niemierzyn","Pomorzany","Gumieńce","Zawadzkiego-Klonowica","Kępa Parnicka"],"save":"szczecin_v23","rivals":4,"aggressor":{"id":0,"districts":{"1":118,"4":104,"7":100,"9":112,"11":96}},"key":"szczecin","teryt":"3262","export":"03.10.2026","downloaded":"09.12.2026","pay_scale":1.35,"price_scale":1.5,"zone_fee_scale":2.5,"zone_levels":[0,2,2,2,2,2,3,3,3,3,3,3,3,3,3,3],"extra_offers":3,"expansion":1,
		"suppliers":[{"name":"Hurtownia Odra","note":"Tani start, mniejsze rabaty.","rates":[0,12,23,30,36],"fees":[0,780,1800,3600,6450]},
			{"name":"Centrum Budowlane Pomorzany","note":"Drogi kontrakt, duże rabaty.","rates":[0,16,26,34,40],"fees":[0,1350,2850,5400,9600]},
			{"name":"Port Budowlany Dąbie","note":"Średnia cena, równe rabaty.","rates":[0,14,25,32,38],"fees":[0,1050,2330,4500,7950]}]},
	{"name":"Stargard","layout":"res://city_stargard.gd","art":"res://art/city_stargard.svg","zones":["Centrum","ul. Leśmiana","ul. Broniewskiego","Mroczeń","ul. Spokojna","ul. Kresowian","Giżynek"],"key":"stargard","teryt":"3214","export":"03.10.2026","downloaded":"11.12.2026","size":"L","pay_scale":1.12,"price_scale":1.15,
		"suppliers":[{"name":"Hurtownia Stargard","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,460,1092,2300,4082]},
			{"name":"Market Budowlany Stargard","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,828,1782,3450,6210]}]},
	{"name":"Kołobrzeg","layout":"res://city_kolobrzeg.gd","art":"res://art/city_kolobrzeg.svg","zones":["Centrum","Kostrzewno","ul. Portowa","Radzikowo","ul. Dywizji Piechoty","ul. Unii Lubelskiej"],"key":"kolobrzeg","teryt":"3208","export":"03.10.2026","downloaded":"11.12.2026","size":"M","pay_scale":1.08,"price_scale":1.1,
		"suppliers":[{"name":"Hurtownia Kołobrzeg","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,440,1045,2200,3905]},
			{"name":"Market Budowlany Kołobrzeg","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,792,1705,3300,5940]}]},
	{"name":"Świnoujście","layout":"res://city_swinoujscie.gd","art":"res://art/city_swinoujscie.svg","zones":["Centrum","ul. Wojska Polskiego","Smogorze","ul. Grunwaldzka","ul. Bolesława Chrobrego","Czajczyn"],"key":"swinoujscie","teryt":"3263","export":"03.10.2026","downloaded":"11.12.2026","size":"M","pay_scale":1.08,"price_scale":1.1,
		"suppliers":[{"name":"Hurtownia Świnoujście","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,440,1045,2200,3905]},
			{"name":"Market Budowlany Świnoujście","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,792,1705,3300,5940]}]},
	{"name":"Szczecinek","layout":"res://city_szczecinek.gd","art":"res://art/city_szczecinek.svg","zones":["Centrum","Chyże","ul. Mickiewicza","ul. Kwiatowa","ul. Słupska","ul. Polna"],"key":"szczecinek","teryt":"3215","export":"19.03.2026","downloaded":"11.12.2026","size":"M","pay_scale":1.08,"price_scale":1.1,
		"suppliers":[{"name":"Hurtownia Szczecinek","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,440,1045,2200,3905]},
			{"name":"Market Budowlany Szczecinek","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,792,1705,3300,5940]}]},
	{"name":"Police","layout":"res://city_police.gd","art":"res://art/city_police.svg","zones":["Centrum","ul. Kresowa","Mścięcino","ul. Goleniowska","ul. Tanowska","ul. Bursztynowa"],"key":"police","teryt":"3211","export":"03.10.2026","downloaded":"11.12.2026","size":"M","pay_scale":1.08,"price_scale":1.1,
		"suppliers":[{"name":"Hurtownia Police","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,440,1045,2200,3905]},
			{"name":"Market Budowlany Police","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,792,1705,3300,5940]}]},
	{"name":"Wałcz","layout":"res://city_walcz.gd","art":"res://art/city_walcz.svg","zones":["Centrum","ul. Kołobrzeska","ul. Bydgoska","ul. Wilcza","ul. Półwiejska","ul. Wojska Polskiego"],"key":"walcz","teryt":"3217","export":"03.10.2026","downloaded":"11.12.2026","size":"M","pay_scale":1.08,"price_scale":1.1,
		"suppliers":[{"name":"Hurtownia Wałcz","note":"Tani start, mniejsze rabaty.","rates":[0,10,20,27,32],"fees":[0,440,1045,2200,3905]},
			{"name":"Market Budowlany Wałcz","note":"Drogi kontrakt, duże rabaty.","rates":[0,15,24,31,37],"fees":[0,792,1705,3300,5940]}]},
	{"name":"Goleniów","layout":"res://city_goleniow.gd","art":"res://art/city_goleniow.svg","zones":["Centrum","Jawornik","Wygonki","Mikorzyn"],"key":"goleniow","teryt":"3204","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Goleniów","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Gryfino","layout":"res://city_gryfino.gd","art":"res://art/city_gryfino.svg","zones":["Centrum","ul. Armii Krajowej","ul. Pomorska","ul. Jana Pawła II"],"key":"gryfino","teryt":"3206","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Gryfino","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Gryfice","layout":"res://city_gryfice.gd","art":"res://art/city_gryfice.svg","zones":["Centrum","ul. Dąbskiego","ul. Niechorska","ul. Błonie"],"key":"gryfice","teryt":"3205","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Gryfice","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Choszczno","layout":"res://city_choszczno.gd","art":"res://art/city_choszczno.svg","zones":["Centrum","ul. Kolejowa","ul. Staszica","ul. Polna"],"key":"choszczno","teryt":"3202","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Choszczno","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Pyrzyce","layout":"res://city_pyrzyce.gd","art":"res://art/city_pyrzyce.svg","zones":["Centrum","Pogorzałki","ul. Mickiewicza","ul. Warszawska"],"key":"pyrzyce","teryt":"3212","export":"13.03.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Pyrzyce","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Myślibórz","layout":"res://city_mysliborz.gd","art":"res://art/city_mysliborz.svg","zones":["Centrum","Zakęcie","ul. Lipiańska","ul. Sikorskiego"],"key":"mysliborz","teryt":"3210","export":"13.03.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Myślibórz","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Świdwin","layout":"res://city_swidwin.gd","art":"res://art/city_swidwin.svg","zones":["Centrum","ul. Brzozowa","ul. Kombatantów Polskich","ul. Poznańska"],"key":"swidwin","teryt":"3216","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Świdwin","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Sławno","layout":"res://city_slawno.gd","art":"res://art/city_slawno.svg","zones":["Centrum","ul. Morska","ul. Chełmońskiego","ul. Dębowa"],"key":"slawno","teryt":"3213","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Sławno","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Drawsko Pomorskie","layout":"res://city_drawsko.gd","art":"res://art/city_drawsko.svg","zones":["Centrum","ul. Starogrodzka","ul. Kłosy","ul. Złocieniecka"],"key":"drawsko","teryt":"3203","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Drawsko","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Łobez","layout":"res://city_lobez.gd","art":"res://art/city_lobez.svg","zones":["Centrum","Łobzówek","Łośnica","ul. Wojska Polskiego"],"key":"lobez","teryt":"3218","export":"05.02.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Łobez","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]},
	{"name":"Kamień Pomorski","layout":"res://city_kamien.gd","art":"res://art/city_kamien.svg","zones":["Centrum","ul. Orzeszkowej","ul. Szczecińska","ul. Żółcińska"],"key":"kamien","teryt":"3207","export":"03.10.2026","downloaded":"11.12.2026","size":"S","pay_scale":1.0,"price_scale":1.0,
		"suppliers":[{"name":"Skład Budowlany Kamień","note":"Jedyna hurtownia w mieście.","rates":[0,11,21,27,32],"fees":[0,420,980,2000,3600]}]}
]
# Duże miasta mają wyższe stawki. Bez "expansion" drugim rynkiem jest drugie z pary Białogard/Koszalin.
static func suppliers(id: int) -> Array:
	return PLAYABLE[id].get("suppliers",[]) if valid(id) else []

static func pay_scale(id: int) -> float:
	return float(PLAYABLE[id].get("pay_scale",1.0)) if valid(id) else 1.0

static func price_scale(id: int) -> float:
	return float(PLAYABLE[id].get("price_scale",1.0)) if valid(id) else 1.0

static func zone_fee_scale(id: int) -> float:
	return float(PLAYABLE[id].get("zone_fee_scale",1.0)) if valid(id) else 1.0

static func zone_levels(id: int) -> Array:
	return PLAYABLE[id].get("zone_levels",[]) if valid(id) else []

static func expansion_for(id: int) -> int:
	if valid(id) and PLAYABLE[id].has("expansion"): return int(PLAYABLE[id].expansion)
	return 1 if id == 0 else 0
static func valid(id: int) -> bool: return id >= 0 and id < PLAYABLE.size()

static func name_for(id: int) -> String:
	return PLAYABLE[id].name if valid(id) else PLAYABLE[0].name

static func clean_name(value: String) -> String:
	var out := ""
	for ch in value.replace("\r"," ").replace("\n"," ").replace("\t"," "):
		if ch.unicode_at(0) < 32: continue
		if ch == " " and (out.is_empty() or out.ends_with(" ")): continue
		out += ch
	return out.strip_edges().left(28)

static func size_label(id: int) -> String:
	if not valid(id): return ""
	match String(PLAYABLE[id].get("size","")):
		"S": return "Małe miasto"
		"M": return "Średnie miasto"
		"L": return "Duże miasto"
	return ["Małe miasto","Duże miasto","Metropolia"][id] if id < 3 else "Miasto"
