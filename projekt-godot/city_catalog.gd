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
	{"name":"Białogard","layout":"res://city_layout.gd","art":"res://art/city_bialogard.svg","zones":["Osiedle","Śródmieście","Za Liśnicą","Szosa Połczyńska"],"key":"bialogard","teryt":"3201","export":"13.03.2026"},
	{"name":"Koszalin","layout":"res://city_koszalin.gd","art":"res://art/city_koszalin.svg","zones":["Przy dworcu","Śródmieście","Przy parku","Południe centrum","Piłsudskiego","Za Zwycięstwa"],"key":"koszalin","teryt":"3261","export":"03.10.2026"},
	{"name":"Szczecin","layout":"res://city_szczecin.gd","art":"res://art/city_szczecin.svg","zones":["Stare Miasto","Centrum","Nowe Miasto","Śródmieście-Zachód","Śródmieście-Północ","Łasztownia","Turzyn","Pogodno","Łękno","Niebuszewo"],"key":"szczecin","teryt":"3262","export":"03.10.2026","downloaded":"09.12.2026","pay_scale":1.3,"extra_offers":2,"expansion":1}
]
# Duże miasta mają wyższe stawki. Bez "expansion" drugim rynkiem jest drugie z pary Białogard/Koszalin.
static func pay_scale(id: int) -> float:
	return float(PLAYABLE[id].get("pay_scale",1.0)) if valid(id) else 1.0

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
