#!/usr/bin/env python3
"""Partition the shipped BDOT10k-based districts without moving or renumbering any lot.
Run once on an unsplit generated layout with /usr/bin/python3 (GDAL/OGR).
Cut vertices trace the mapped streets; short continuations meet the old district edge.
"""
from pathlib import Path
import json
import re
from osgeo import ogr

ROOT = Path(__file__).resolve().parents[1]
# Each pair of masks shares one side, tracing the same avenue in either direction.
SOUTH_B = [(815,600),(874.6,810.3),(893,872),(917.8,962.9),(920.4,973.7),
           (925.3,995.4),(941.6,1014.7),(973.3,1038.8),(1009,1068.9),
           (1053.5,1106),(1096.7,1141),(1131,1169.8),(1180,1240)]
Z_K = [(240,925),(303,900),(341.5,874.6),(526.5,875.6),(630,877.1),
       (669.4,877.2),(743.3,875.9),(823.5,875.1),(893.5,874.6),
       (963.9,871.1),(1051,871.3),(1117.6,871.7),(1245.2,870.3),(1460,868)]
MONTE = [(745,200),(779.1,431.3),(803.7,454.7),(842.7,516.7),(892.5,579.1),
         (966.3,677.9),(974.5,703),(990,775),(1029.8,875.7),(1080,1100)]

def polygon(ring):
    return ogr.CreateGeometryFromWkt("POLYGON (("+",".join(f"{x} {y}" for x,y in ring+[ring[0]])+"))")

def cut(poly, line, axis):
    if axis == "h":
        hulls = [line+[(line[-1][0],1400),(line[0][0],1400)],
                 line+[(line[-1][0],100),(line[0][0],100)]]
    else:
        hulls = [line+[(1600,line[-1][1]),(1600,line[0][1])],
                 line+[(300,line[-1][1]),(300,line[0][1])]]
    parts = [poly.Intersection(polygon(hull)) for hull in hulls]
    parts = [p if p.GetGeometryName()=="POLYGON" else max((g.Clone() for g in p),key=lambda g:g.GetArea()) for p in parts]
    assert abs(poly.GetArea() - sum(p.GetArea() for p in parts)) < 1000
    return parts

def v(x,y):
    return f"Vector2({x:.1f}, {y:.1f})"

def build(key,filename):
    f = ROOT/filename
    s = f.read_text()
    raw = json.loads((ROOT/'design'/f'{key}_zones.json').read_text())
    old = [polygon(p) for p in (raw['polygons'] if isinstance(raw,dict) else raw)]
    if key == 'bialogard':
        east,west = cut(old[2], SOUTH_B, "v")
        districts = [old[0],old[1],west,east]
        parents = [-1,0,1,2]
        original = [0,1,2,2]
    else:
        city_s,city_n = cut(old[1], Z_K, "h")
        out_s,out_n = cut(old[2], Z_K, "h")
        out_e,out_w = cut(out_n, MONTE, "v")
        districts = [old[0],city_n,out_w,city_s,out_e,out_s]
        parents = [-1,0,1,1,2,4]
        original = [0,1,2,1,2,2]
    src = json.loads(re.search(r'^const LOTS = (.*)',s,re.M)[1])
    counts = [0]*len(districts)
    for lot in src:
        point = ogr.CreateGeometryFromWkt(f"POINT ({lot['x']} {lot['y']})")
        hits = [i for i,p in enumerate(districts) if original[i]==lot['zone'] and p.Intersects(point)]
        assert len(hits)==1, (key,lot,hits)
        lot['district'] = hits[0]
        counts[hits[0]] += 1
    assert min(counts) >= 2, counts
    coords = [p.GetGeometryRef(0).GetPoints()[:-1] for p in districts]
    markers = [p.PointOnSurface() for p in districts]
    points = "["+", ".join(v(p.GetX(),p.GetY()) for p in markers)+"]"
    envelopes = [p.GetEnvelope() for p in districts]
    areas = "["+", ".join(f"Rect2({a:.1f}, {c:.1f}, {b-a:.1f}, {d-c:.1f})" for a,b,c,d in envelopes)+"]"
    polys = "["+",\n ".join("["+", ".join(v(x,y) for x,y,*_ in pts)+"]" for pts in coords)+"]"
    s = re.sub(r'^const LOTS = .*', 'const LOTS = '+json.dumps(src,separators=(',',':')),s,flags=re.M)
    s = re.sub(r'^const ZONE_POINTS = .*', f'const ZONE_POINTS = {points}',s,flags=re.M)
    s = re.sub(r'^const ZONE_AREAS = .*', f'const ZONE_AREAS = {areas}',s,flags=re.M)
    s = re.sub(r'^const ZONE_POLYGONS = .*?(?=^const BASE_PT)',f'const ZONE_POLYGONS = {polys}\nconst ZONE_PARENTS = {parents}\nconst DISTRICT_OLD_ZONE = {original}\n',s,flags=re.M|re.S)
    print(key, counts, [src[i]['district'] for i in [32,34,36,38]])
    f.write_text(s)

build('bialogard','city_layout.gd')
build('koszalin','city_koszalin.gd')
