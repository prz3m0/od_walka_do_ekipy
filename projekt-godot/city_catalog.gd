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
			{"name":"Port Budowlany Dąbie","note":"Średnia cena, równe rabaty.","rates":[0,14,25,32,38],"fees":[0,1050,2330,4500,7950]}]}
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
