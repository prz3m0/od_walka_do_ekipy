#!/usr/bin/env python3
"""Szczecin: larger board with sixteen districts, built on the BDOT10k extract (TERYT 3262).
  python design/bialogard_map.py --city szczecin --import-sources GPKG_DIR --only-data
  python design/szczecin_map.py              # layout: districts, lots, plots, base, labels
  python design/bialogard_map.py --city szczecin --art-only
  python design/city_routes.py szczecin
Needs pyproj and shapely. Districts are game areas that borrow real neighbourhood names;
their borders are simplified and do not follow administrative boundaries.
Do not reorder LOTS once released: lot indices are keys in saved games.
"""
import json, math, random, sys
from pathlib import Path
from pyproj import Transformer
from shapely.geometry import Point, Polygon, box, MultiPoint
from shapely.ops import voronoi_diagram

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import bialogard_map as bm

CONFIG = json.loads((HERE/"szczecin_zones.json").read_text(encoding="utf-8"))
WEST, SOUTH, EAST, NORTH = CONFIG["bbox"]
W, H = 1440, 1160
M = (EAST-WEST)/W  # v0.23: 4,5 m/px, 6,5 x 5,2 km
TO92 = Transformer.from_crs(4326, 2180, always_xy=True)

def px(lon, lat):
    x, y = TO92.transform(lon, lat)
    return ((x-WEST)/M, (NORTH-y)/M)

# name, lon, lat, parent, tier (0..2: pay/task tier), lots
DISTRICTS = [
    ("Stare Miasto",        14.5585, 53.4255, -1, 0, 12),
    ("Centrum",             14.5530, 53.4305,  0, 1, 10),
    ("Nowe Miasto",         14.5470, 53.4185,  0, 0, 9),
    ("Śródmieście-Zachód",  14.5375, 53.4290,  1, 1, 9),
    ("Śródmieście-Północ",  14.5510, 53.4390,  1, 1, 9),
    ("Łasztownia",          14.5745, 53.4225,  2, 2, 7),
    ("Turzyn",              14.5285, 53.4210,  3, 1, 9),
    ("Pogodno",             14.5200, 53.4335,  3, 2, 9),
    ("Łękno",               14.5355, 53.4415,  4, 2, 9),
    ("Niebuszewo",          14.5620, 53.4430,  4, 2, 8),
    ("Drzetowo-Grabowo",    14.5700, 53.4500,  9, 2, 8),
    ("Arkońskie-Niemierzyn",14.5250, 53.4490,  8, 2, 8),
    ("Pomorzany",           14.5230, 53.4115,  6, 2, 9),
    ("Gumieńce",            14.5050, 53.4230,  6, 2, 8),
    ("Zawadzkiego-Klonowica",14.5100, 53.4420, 7, 2, 8),
    ("Kępa Parnicka",       14.5640, 53.4140,  2, 2, 6),
]
BUILD_PER = {5:1, 6:1, 7:2, 8:2, 9:2, 10:1, 11:2, 12:2, 13:2, 14:1, 15:1}   # vacant plots for house building, outer districts

def main():
    data = json.loads((HERE/"szczecin_geodata.json").read_text(encoding="utf-8"))
    frame = box(0, 0, W, H)
    seeds = [px(lon, lat) for _, lon, lat, *_ in DISTRICTS]
    cells = voronoi_diagram(MultiPoint(seeds), envelope=frame.buffer(400))
    polys = []
    for s in seeds:
        cell = next(c for c in cells.geoms if c.contains(Point(s)))
        polys.append(cell.intersection(frame))
    water = [Polygon(p[0]) for g, _ in data["water"] for p in bm.polys(g) if len(p[0]) > 2]
    buildings = []
    for g, t in data["building"]:
        for poly in bm.polys(g):
            ring = poly[0]
            a = bm.area(ring)
            x, y = bm.centre(ring)
            if 24 <= x <= W-24 and 24 <= y <= H-24:
                buildings.append((x, y, a, t))
    streets = []
    for g, t in data["road"]:
        c = t.get("KLASADROGI", "").casefold()
        if "wewnętrzna" in c or "pod powierzchnią" in str(t.get("POLOZENIE", "")): continue
        for ln in bm.lines(g):
            streets.extend((a, b) for a, b in zip(ln, ln[1:]) if math.dist(a, b) > 1.0)
    used = []
    rng = random.Random(3262)
    def homes(z, n):
        poly = polys[z].buffer(-10)
        fn = lambda t: t.get("FUNKCJAOGOLNABUDYNKU", "")
        options = [(x, y) for x, y, a, t in buildings if 9 < a < 420 and poly.contains(Point(x, y)) and
                   (fn(t) == "budynki mieszkalne" or "handlowo" in fn(t) or "biurowe" in fn(t))]
        rng.shuffle(options)
        picked = []
        for p in sorted(options, key=lambda p: Point(p).distance(polys[z].centroid)*rng.uniform(.6, 1.4)):
            if all(math.dist(p, q) > 30 for q in used):
                used.append(p); picked.append((round(p[0]), round(p[1])))
                if len(picked) == n: return picked
        raise RuntimeError(f"not enough buildings in {DISTRICTS[z][0]}: {len(picked)}")
    def plot(z):
        poly = polys[z].buffer(-14)
        c = poly.centroid
        for r in range(0, 420, 8):
            ring = [(c.x+dx, c.y+dy) for dx in range(-r, r+1, 8) for dy in ((-r, r) if abs(dx) < r else range(-r, r+1, 8))]
            for p in ring:
                if not poly.contains(Point(p)) or any(math.dist(p, q) < 40 for q in used): continue
                if any(math.dist(p, (x, y)) < 18 for x, y, a, t in buildings if abs(x-p[0]) < 40 and abs(y-p[1]) < 40): continue
                if any(w.buffer(14).contains(Point(p)) for w in water): continue
                near = [bm.seg_dist(p, a, b) for a, b in streets if abs(a[0]-p[0]) < 90 and abs(a[1]-p[1]) < 90]
                if near and 12 < min(near) < 70:
                    used.append(p); return (round(p[0]), round(p[1]))
        raise RuntimeError(f"no vacant plot in {DISTRICTS[z][0]}")
    lots, plots = [], []
    base = shop = None
    for z, (name, lon, lat, parent, tier, n) in enumerate(DISTRICTS):
        spots = homes(z, n)
        if z == 0:
            base, shop = spots.pop(), spots.pop()
        for x, y in spots:
            kind = rng.choice([0, 0, 1, 1, 2, 3] if tier == 0 else [0, 1, 1, 2, 3, 3] if tier == 1 else [1, 2, 3, 3, 3, 1])
            lots.append(dict(x=x, y=y, zone=tier, kind=kind, district=z))
        for _ in range(BUILD_PER.get(z, 0)):
            x, y = plot(z)
            plots.append(len(lots))
            lots.append(dict(x=x, y=y, zone=tier, kind=3, district=z))
    assert all(l["district"] == 0 for l in lots[:10]), "tutorial lots must be in the first district"
    v = lambda p: f"Vector2({p[0]:.1f}, {p[1]:.1f})"
    def label(name, layer, target, zoom):
        if layer:
            pts = [p for g, a in data[layer] if name in (a.get("NAZWA"), a.get("ULICANAZWA1")) for ln in bm.lines(g) for p in ln
                   if 30 < p[0] < W-30 and 30 < p[1] < H-30]
            if pts: target = min(pts, key=lambda p: math.dist(p, target))
        return [name, (round(target[0]), round(target[1]-9)), zoom]
    labels = [label("Odra", "river", px(14.5700, 53.4275), .3),
              label("Wały Chrobrego", None, px(14.5650, 53.4300), .8),
              label("Plac Grunwaldzki", None, px(14.5432, 53.4307), .9),
              label("Brama Portowa", None, px(14.5530, 53.4248), .9),
              label("Dworzec Główny", None, px(14.5520, 53.4180), .9),
              label("Jasne Błonia", None, px(14.5360, 53.4445), .8),
              label("Aleja Wojska Polskiego", "road", px(14.5300, 53.4340), 1.0),
              label("Aleja Niepodległości", "road", px(14.5525, 53.4270), 1.05),
              label("Aleja Piastów", "road", px(14.5395, 53.4230), 1.05),
              label("Rusałka", None, px(14.5330, 53.4455), .9)]
    labels = [l for l in labels if 20 < l[1][0] < W-20 and 20 < l[1][1] < H-20]
    zone_pts = [polys[z].representative_point() for z in range(len(DISTRICTS))]
    rects = [p.bounds for p in polys]
    start = px(14.5560, 53.4262)
    text = ("extends RefCounted\n# Generated by design/szczecin_map.py. See design/MAP-CREDITS.txt.\n"
        + "const LOTS = " + json.dumps(lots, separators=(",", ":")) + "\n"
        + f"const BUILD_PLOTS = {plots}\n"
        + f"const START_VIEW := {v(start)}\n"
        + "const LEGACY_PINS = [" + ", ".join(v((lots[i]['x'], lots[i]['y'])) for i in (3, 4, 9, 7)) + "]\n"
        + "const ZONE_POINTS = [" + ", ".join(v((p.x, p.y)) for p in zone_pts) + "]\n"
        + "const ZONE_AREAS = [" + ", ".join(f"Rect2({a:.1f}, {b:.1f}, {c-a:.1f}, {d-b:.1f})" for a, b, c, d in rects) + "]\n"
        + "const ZONE_POLYGONS = [" + ",\n ".join("[" + ", ".join(v(p) for p in list(poly.exterior.coords)[:-1]) + "]" for poly in polys) + "]\n"
        + f"const ZONE_PARENTS = {[d[3] for d in DISTRICTS]}\n"
        + f"const DISTRICT_OLD_ZONE = {[d[4] for d in DISTRICTS]}\n"
        + f"const BASE_PT := {v(base)}\nconst SHOP_PT := {v(shop)}\n"
        + "const MAP_LABELS = [" + ",\n ".join(f"[{json.dumps(n, ensure_ascii=False)}, {v(p)}, {m:g}]" for n, p, m in labels) + "]\n"
        + "const TRAFFIC_ROUTES = []\n")
    (ROOT/"city_szczecin.gd").write_text(text, encoding="utf-8")
    CONFIG["polygons"] = [[[round(x, 1), round(y, 1)] for x, y in list(p.exterior.coords)[:-1]] for p in polys]
    CONFIG["zone_points"] = [[round(p.x), round(p.y)] for p in zone_pts]
    CONFIG["start"] = [round(start[0]), round(start[1])]
    CONFIG["districts"] = [d[0] for d in DISTRICTS]
    (HERE/"szczecin_zones.json").write_text(json.dumps(CONFIG, ensure_ascii=False), encoding="utf-8")
    print(len(lots), "lots,", len(plots), "build plots,", len(DISTRICTS), "districts; per district",
          [sum(1 for l in lots if l["district"] == z) for z in range(len(DISTRICTS))])

if __name__ == "__main__":
    main()
