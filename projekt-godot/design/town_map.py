#!/usr/bin/env python3
"""Step 2 for a new town (after town_prepare.py and the BDOT10k import):
districts from real neighbourhood points (OT_ADMS_P "część miasta") or, where BDOT has
none, named after the main street in the area; lots on real residential buildings.
  python design/town_map.py KEY
Districts are game areas; their borders are simplified, not administrative boundaries.
Do not reorder LOTS once released: lot indices are keys in saved games."""
import json, math, random, sys
from collections import Counter
from pathlib import Path
from shapely.geometry import Point, Polygon, box, MultiPoint, LineString
from shapely.ops import voronoi_diagram
HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import bialogard_map as bm
W, H = 1440, 1160
PLAN = {"S": (4, [13, 8, 8, 7]), "M": (6, [13, 9, 9, 8, 8, 7]), "L": (7, [14, 10, 9, 9, 8, 8, 7])}
COMPASS = ["Północ", "Południe", "Wschód", "Zachód", "Północny Wschód", "Południowy Zachód", "Północny Zachód", "Południowy Wschód"]

def main(key):
    town = json.loads((HERE/"towns.json").read_text(encoding="utf-8"))[key]
    cfg = json.loads((HERE/f"{key}_zones.json").read_text(encoding="utf-8"))
    WEST, SOUTH, EAST, NORTH = cfg["bbox"]
    M = (EAST-WEST)/W
    px = lambda x, y: ((x-WEST)/M, (NORTH-y)/M)
    data = json.loads((HERE/f"{key}_geodata.json").read_text(encoding="utf-8"))
    count, sizes = PLAN[town["size"]]
    rng = random.Random(int(town["teryt"]))
    frame = box(0, 0, W, H)
    buildings = []
    for g, t in data["building"]:
        for poly in bm.polys(g):
            ring = poly[0]
            a = bm.area(ring); x, y = bm.centre(ring)
            if 24 <= x <= W-24 and 24 <= y <= H-24: buildings.append((x, y, a, t))
    homes_all = [(x, y) for x, y, a, t in buildings if 9 < a < 470 and
                 (t.get("FUNKCJAOGOLNABUDYNKU", "") == "budynki mieszkalne" or "handlowo" in t.get("FUNKCJAOGOLNABUDYNKU", ""))]
    streets, named = [], []
    for g, t in data["road"]:
        c = t.get("KLASADROGI", "").casefold()
        if "wewnętrzna" in c or "pod powierzchnią" in str(t.get("POLOZENIE", "")): continue
        for ln in bm.lines(g):
            segs = [(a, b) for a, b in zip(ln, ln[1:]) if math.dist(a, b) > 1.0]
            streets.extend(segs)
            nm = t.get("ULICANAZWA1") or t.get("NAZWA")
            if nm: named.extend((nm, a, b) for a, b in segs)
    import city_routes as cr
    edges = cr.road_edges(data); g = cr.neighbors(edges)
    seen, best = set(), set()
    for v in g:
        if v in seen: continue
        comp, stack = {v}, [v]; seen.add(v)
        while stack:
            for n, _ in g[stack.pop()]:
                if n not in seen: seen.add(n); comp.add(n); stack.append(n)
        if len(comp) > len(best): best = comp
    streets = [(a, b) for a, b, r in edges if a in best]
    def road_gap(p):
        return min((bm.seg_dist(p, a, b) for a, b in streets if abs(a[0]-p[0]) < 120 and abs(a[1]-p[1]) < 120), default=1e3)
    homes_all = [p for p in homes_all if road_gap(p) < 55]
    # Seeds: centre first, then real neighbourhoods, then dense clusters of homes.
    cx, cy = px(*cfg["centre"])
    seeds = [("Centrum", cx, cy)]
    for n, x, y in cfg.get("parts", []):
        p = px(x, y)
        if all(math.dist(p, (s[1], s[2])) > 230 for s in seeds) and n not in [s[0] for s in seeds]:
            seeds.append((n, *p))
    seeds = seeds[:count]
    while len(seeds) < count:
        # farthest-point sampling over homes keeps districts spread across the built-up area
        best = max(homes_all, key=lambda p: min(math.dist(p, (s[1], s[2])) for s in seeds))
        seeds.append((None, *best))
    pts = [(s[1], s[2]) for s in seeds]
    cells = voronoi_diagram(MultiPoint(pts), envelope=frame.buffer(400))
    polys = []
    for p in pts:
        cell = next(c for c in cells.geoms if c.contains(Point(p)))
        polys.append(cell.intersection(frame))
    # Names for generated seeds: the longest named street inside the area, else a compass name.
    used_names = {s[0] for s in seeds if s[0]}
    names = []
    for i, (n, x, y) in enumerate(seeds):
        if n: names.append(n); continue
        lengths = Counter()
        for nm, a, b in named:
            if polys[i].contains(Point((a[0]+b[0])/2, (a[1]+b[1])/2)): lengths[nm] += math.dist(a, b)
        pick = next((nm for nm, _ in lengths.most_common() if nm not in used_names and len(nm) <= 22), None)
        if not pick:
            ang = math.degrees(math.atan2(-(y-cy), x-cx)) % 360
            pick = COMPASS[[2, 4, 0, 6, 3, 5, 1, 7][int(((ang+22.5) % 360)//45)]] if False else \
                ["Wschód", "Północny Wschód", "Północ", "Północny Zachód", "Zachód", "Południowy Zachód", "Południe", "Południowy Wschód"][int(((ang+22.5) % 360)//45)]
            pick = "Osiedle " + pick
        used_names.add(pick); names.append(pick)
    # Unlock tree: nearest already opened district, ordered by distance from the centre.
    order = sorted(range(1, count), key=lambda i: math.dist(pts[i], pts[0]))
    parents = [-1]+[0]*(count-1)
    opened = [0]
    for i in order:
        parents[i] = min(opened, key=lambda j: math.dist(pts[i], pts[j])); opened.append(i)
    # Keep the generated order stable: reindex so that parents come first.
    idx = [0]+order
    names = [names[i] for i in idx]; polys = [polys[i] for i in idx]; pts = [pts[i] for i in idx]
    parents = [-1]+[idx.index(parents[i]) for i in order]
    tiers = [0]+[1 if k < (count+1)//2 else 2 for k in range(1, count)]
    water = [Polygon(p[0]) for g, _ in data["water"] for p in bm.polys(g) if len(p[0]) > 2]
    used = []
    def homes(z, n):
        poly = polys[z].buffer(-10)
        options = [p for p in homes_all if poly.contains(Point(p))]
        rng.shuffle(options)
        picked = []
        for p in sorted(options, key=lambda p: Point(p).distance(Point(pts[z]))*rng.uniform(.6, 1.4)):
            if all(math.dist(p, q) > 28 for q in used):
                used.append(p); picked.append((round(p[0]), round(p[1])))
                if len(picked) == n: break
        return picked
    def plot(z):
        poly = polys[z].buffer(-14); c = poly.centroid
        for r in range(0, 460, 8):
            ring = [(c.x+dx, c.y+dy) for dx in range(-r, r+1, 8) for dy in ((-r, r) if abs(dx) < r else range(-r, r+1, 8))]
            for p in ring:
                if not poly.contains(Point(p)) or any(math.dist(p, q) < 40 for q in used): continue
                if any(math.dist(p, (x, y)) < 18 for x, y, a, t in buildings if abs(x-p[0]) < 40 and abs(y-p[1]) < 40): continue
                if any(w.buffer(14).contains(Point(p)) for w in water): continue
                g = road_gap(p)
                if 12 < g < 70: used.append(p); return (round(p[0]), round(p[1]))
        return None
    lots, plots = [], []
    base = shop = None
    for z in range(count):
        want = sizes[z]+(2 if z == 0 else 0)
        spots = homes(z, want)
        if z == 0:
            assert len(spots) >= 12, (key, "centre too small", len(spots))
            base, shop = spots.pop(), spots.pop()
        for x, y in spots:
            kind = rng.choice([0, 0, 1, 1, 2, 3] if tiers[z] == 0 else [0, 1, 1, 2, 3, 3] if tiers[z] == 1 else [1, 2, 3, 3, 3, 1])
            lots.append(dict(x=x, y=y, zone=tiers[z], kind=kind, district=z))
        if z > 0:
            for _ in range(1 if tiers[z] == 1 else 2):
                p = plot(z)
                if p:
                    plots.append(len(lots)); lots.append(dict(x=p[0], y=p[1], zone=tiers[z], kind=3, district=z))
    assert all(l["district"] == 0 for l in lots[:10]), "tutorial lots must be in the first district"
    assert len(plots) >= 3, (key, "too few build plots", len(plots))
    v = lambda p: f"Vector2({p[0]:.1f}, {p[1]:.1f})"
    # Labels: longest river and the three longest named streets near the centre.
    labels = []
    rivers = Counter()
    for g, a in data["river"]:
        if a.get("NAZWA"):
            for ln in bm.lines(g): rivers[a["NAZWA"]] += sum(math.dist(p, q) for p, q in zip(ln, ln[1:]))
    for nm, _ in rivers.most_common(1):
        p = max((p for g, a in data["river"] if a.get("NAZWA") == nm for ln in bm.lines(g) for p in ln
                 if 40 < p[0] < W-40 and 40 < p[1] < H-40), key=lambda p: -math.dist(p, (cx, cy)), default=None)
        if p: labels.append([nm, (round(p[0]), round(p[1])-9), .3])
    lengths = Counter()
    for nm, a, b in named:
        if math.dist(a, (cx, cy)) < 420: lengths[nm] += math.dist(a, b)
    for nm, _ in lengths.most_common(3):
        segs = [(a, b) for n2, a, b in named if n2 == nm]
        a, b = max(segs, key=lambda s: math.dist(*s))
        labels.append([nm, (round((a[0]+b[0])/2), round((a[1]+b[1])/2)-9), 1.0])
    zone_pts = [polys[z].representative_point() for z in range(count)]
    rects = [p.bounds for p in polys]
    text = ("extends RefCounted\n# Generated by design/town_map.py. See design/MAP-CREDITS.txt.\n"
        + "const LOTS = " + json.dumps(lots, separators=(",", ":")) + "\n"
        + f"const BUILD_PLOTS = {plots}\n"
        + f"const START_VIEW := {v((cx, cy))}\n"
        + "const LEGACY_PINS = [" + ", ".join(v((lots[i]['x'], lots[i]['y'])) for i in (3, 4, 9, 7)) + "]\n"
        + "const ZONE_POINTS = [" + ", ".join(v((p.x, p.y)) for p in zone_pts) + "]\n"
        + "const ZONE_AREAS = [" + ", ".join(f"Rect2({a:.1f}, {b:.1f}, {c-a:.1f}, {d-b:.1f})" for a, b, c, d in rects) + "]\n"
        + "const ZONE_POLYGONS = [" + ",\n ".join("[" + ", ".join(v(p) for p in list(poly.exterior.coords)[:-1]) + "]" for poly in polys) + "]\n"
        + f"const ZONE_PARENTS = {parents}\n"
        + f"const DISTRICT_OLD_ZONE = {tiers}\n"
        + f"const BASE_PT := {v(base)}\nconst SHOP_PT := {v(shop)}\n"
        + "const MAP_LABELS = [" + ",\n ".join(f"[{json.dumps(n, ensure_ascii=False)}, {v(p)}, {m:g}]" for n, p, m in labels) + "]\n"
        + "const TRAFFIC_ROUTES = []\n")
    (ROOT/f"city_{key}.gd").write_text(text, encoding="utf-8")
    cfg["polygons"] = [[[round(x, 1), round(y, 1)] for x, y in list(p.exterior.coords)[:-1]] for p in polys]
    cfg["zone_points"] = [[round(p.x), round(p.y)] for p in zone_pts]
    cfg["start"] = [round(cx), round(cy)]
    cfg["districts"] = names
    (HERE/f"{key}_zones.json").write_text(json.dumps(cfg, ensure_ascii=False), encoding="utf-8")
    print(key, len(lots), "lots,", len(plots), "plots,", names)

if __name__ == "__main__":
    main(sys.argv[1])
