#!/usr/bin/env python3
"""Build offline BDOT10k city backdrops. Default input is the shipped projected extract.
Import original vector data (requires GDAL):
  python design/bialogard_map.py [--city koszalin] --import-sources GPKG_DIR
Expected GUGiK files: OT_{SKJZ_L,SWRS_L,SKTR_L,PTWP_A,PTLZ_A,PTUT_A,PTTR_A,PTZB_A,BUBD_A}.gpkg.
Original public source and licenses are noted in MAP-CREDITS.txt.
"""

import argparse
import json
import math
import random
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUT = ROOT / "art"
CITY = "bialogard"
GEO = HERE / "bialogard_geodata.json"
ZONE_POLYGONS = json.loads((HERE / "bialogard_zones.json").read_text())
CONFIG = None
WIDTH, HEIGHT = 1440, 1160
WEST, SOUTH, EAST, NORTH = 301080, 685390, 304104, 687826
METRES = (EAST - WEST) / WIDTH
SEED = 72057
ZONES = [(82,218,502,350),(585,396,520,390),(608,791,610,332)]
ZONE_PTS = [(319,310),(930,555),(1046,911)]
START = (333,411)
PLOT_IDXS = [32,34,36,38]
OLD_KINDS_BY_ZONE = ([0,1,0,0,1,1,1,1,1,2,0,1,0,0,0,0,1,1,0], [2,3,3,3,3,1,3,3,3,3,2], [3,3,3,1,3,3,3,3,1,3])
PLAZA = (833,656)  # scale coordinates from the surveyed centre, printed in the preview
LAYERS = {"OT_PTWP_A": "water", "OT_SWRS_L": "river", "OT_SKJZ_L": "road",
          "OT_SKTR_L": "rail", "OT_PTLZ_A": "forest", "OT_PTZB_A": "urban",
          "OT_PTTR_A": "meadow", "OT_PTUT_A": "field", "OT_PTKM_A": "yard",
          "OT_OIKM_A": "bridge", "OT_BUBD_A": "building"}

def run(*args, data=None):
    return subprocess.run(args, input=data, capture_output=True, text=True, check=True).stdout

def project(p):
    return (round((p[0] - WEST) / METRES, 1), round((NORTH - p[1]) / METRES, 1))

def transform(g):
    t, c = g["type"], g["coordinates"]
    sizes = {"Point":0,"MultiPoint":1,"LineString":1,"MultiLineString":2,"Polygon":2,"MultiPolygon":3}
    def shape(seq, d): return [shape(x,d-1) for x in seq] if d else project(seq)
    return [t, shape(c,sizes[t])]

def cut_gpkg(directory):
    out = defaultdict(list)
    for code, layer in LAYERS.items():
        paths = sorted(directory.glob(f"*{code}.gpkg"))
        if not paths: continue
        g = json.loads(run("ogr2ogr","-f","GeoJSON","/vsistdout/",str(paths[0]),"-spat",
                           *map(str,(WEST-30,SOUTH-30,EAST+30,NORTH+30)),
                           "-clipsrc",*map(str,(WEST-40,SOUTH-40,EAST+40,NORTH+40)),
                           "-simplify","1.05","-lco","COORDINATE_PRECISION=1"))
        for f in g["features"]:
            if not f.get("geometry"): continue
            attrs = {k:v for k,v in f["properties"].items() if v and k in ("NAZWA","NAZWA1","RODZAJ","KLASADROGI","KATEGORIA","KODKARTO10K","FUNKCJAOGOLNA","LICZBAKONDYGNACJI","MATERIAL","POLOZENIE","RODZAJREPREZENTACJI","PRZEBIEG","LICZBAJEZDNI","NAZWADROGI","ULICANAZWA1","ULICANAZWA2","ULICACECHA","NAZWACIAGU","NAZWAULICY","FUNKCJAOGOLNABUDYNKU")}
            try: geometry = transform(f["geometry"])
            except KeyError: continue
            out[layer].append([geometry,attrs])
        print(code,layer,len(out[layer]))
    return out

def linepath(points,close=False):
    return "M"+" ".join(f"{x:g},{y:g}" for x,y in points)+("Z" if close else "")

def lines(g):
    kind,c=g
    return [c] if kind=="LineString" else c if kind=="MultiLineString" else []
def polys(g):
    kind,c=g
    return [c] if kind=="Polygon" else c if kind=="MultiPolygon" else []

def point_in(x,y,p):
    prior=p[-1]; inside=False
    for bx,by in p:
        ax,ay=prior;prior=(bx,by)
        if (ay>y)!=(by>y) and x<(bx-ax)*(y-ay)/(by-ay)+ax:inside=not inside
    return inside
def dist2(a,b): return (a[0]-b[0])**2+(a[1]-b[1])**2
def area(p):
    return abs(sum(x1*y2-x2*y1 for (x1,y1),(x2,y2) in zip(p,p[1:]+p[:1]))*.5)
def centre(p):
    return ((min(x for x,y in p)+max(x for x,y in p))*.5,(min(y for x,y in p)+max(y for x,y in p))*.5)
def seg_dist(p,a,b):
    vx,vy=b[0]-a[0],b[1]-a[1]
    denom=vx*vx+vy*vy
    t=max(0,min(1,((p[0]-a[0])*vx+(p[1]-a[1])*vy)/denom)) if denom else 0
    return math.hypot(a[0]+t*vx-p[0],a[1]+t*vy-p[1])
def route_length(p):
    return sum(math.dist(a,b) for a,b in zip(p,p[1:]))

def build(source, art_only=False):
    rand=random.Random(SEED)
    s=['<svg xmlns="http://www.w3.org/2000/svg" width="2880" height="2320" viewBox="0 0 1440 1160">']
    s.append('<defs><linearGradient id="grass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#afc6a4"/><stop offset="1" stop-color="#8ea988"/></linearGradient></defs>')
    def rect(x,y,w,h,fill,r=0):
        s.append(f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" rx="{r:g}" fill="{fill}"/>')
    def polygon(poly,fill,opacity=1):
        if not poly or not poly[0]:return
        c="".join(linepath(ring, True) for ring in poly if len(ring)>2)
        s.append(f'<path d="{c}" fill="{fill}" fill-rule="evenodd" fill-opacity="{opacity:g}"/>')
    def stroke(path,col,w,opacity=1,dash=""):
        if len(path)<2:return
        da=f' stroke-dasharray="{dash}"' if dash else ""
        s.append(f'<path d="{linepath(path)}" fill="none" stroke-linecap="round" stroke-linejoin="round" stroke="{col}" stroke-opacity="{opacity:g}" stroke-width="{w:g}"{da}/>')
    def circle(x,y,r,col,opacity=1):
        s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{col}" fill-opacity="{opacity:g}"/>')
    def tree(x,y,r):
        circle(x+2.0,y+1.8,r*1.10,"#294b38",.29)
        circle(x,y,r,"#527b58")
        circle(x-r*.21,y-r*.23,r*.75,"#6d9865")
        circle(x-r*.38,y-r*.38,r*.38,"#99b77a",.7)
    rect(0,0,WIDTH,HEIGHT,'url(#grass)')
    for _ in range(600):
        x,y=rand.uniform(0,WIDTH),rand.uniform(0,HEIGHT)
        circle(x,y,rand.uniform(1,22),rand.choice(("#446746","#e5e2b2","#e5dab5")),rand.uniform(.035,.16))
    for k,colors in [
        ("field",("#c2c393","#b7ba86","#beb388","#c5b88e")),
        ("meadow",("#afc29a","#a8bd91","#b3c69e")),
        ("urban",("#c5c9ac","#c8c8ad","#c4c6ac","#c3c8ad")),
        ("yard",("#c4c8af","#c1c3ad")),("forest",("#8aaa7e","#84a77b","#86a67b"))]:
        for g,t in source.get(k,[]):
            for poly in polys(g):polygon(poly,rand.choice(colors))
    for g,t in source.get("forest",[]):
        for poly in polys(g):
            p=poly[0]; w,h=min(x for x,y in p),min(y for x,y in p)
            w=max(w,0); h=max(h,0); x2=min(WIDTH,max(x for x,y in p));y2=min(HEIGHT,max(y for x,y in p))
            target=min(350,int(max(0,x2-w)*max(0,y2-h)/200))
            for _ in range(target):
                x,y=rand.uniform(w,x2),rand.uniform(h,y2)
                if point_in(x,y,p) and not any(point_in(x,y,hole) for hole in poly[1:]):tree(x,y,rand.uniform(2.2,6.9))
    water_shapes=[]
    for g,t in source.get("water",[]):
        for poly in polys(g):
            water_shapes.append(poly[0]);polygon(poly,"#508e9c")
    river_lines=[]
    for g,t in source.get("river",[]):
        name=t.get("NAZWA",t.get("name",""))
        width=7.5 if "Parsęta" in name else 3.8 if name in ("Liśnica","Dzierżęcinka") else 2.0
        for ln in lines(g):
            river_lines.extend(zip(ln,ln[1:]))
            stroke(ln,"#557f78",width+3.6,.67);stroke(ln,"#6ea7b4",width)
            if name:stroke(ln,"#9ac3c3",max(1,width*.23),.54)
    streets=[]
    for g,t in source.get("road",[]):
        k=t.get("highway","")
        c=t.get("KLASADROGI","").casefold()
        rod=t.get("RODZAJ","").casefold()
        cls=t.get("KODKARTO10K","")
        road_type=(0 if k in ("path","footway","cycleway","pedestrian") else
                   1 if k=="service" or "grunt" in rod or "wewnętrzna" in c else
                   3 if k in ("secondary","tertiary") or any(l in c for l in ("zbiorcza","główna")) else
                   2)
        if "pod powierzchnią" in str(t.get("POLOZENIE","")): continue
        for ln in lines(g):
            if any(-40<=x<=WIDTH+40 and -40<=y<=HEIGHT+40 for x,y in ln):
                streets.append((road_type,ln,t))
    for kind in range(4):
        group=[(p,t) for k,p,t in streets if k==kind]
        widths=[1.2,2.5,5.6,8.6]; width=widths[kind]
        if kind>=2:
            for p,t in group:
                stroke(p,"#d9d7bf",width+3.1)
        for p,t in group:
            stroke(p,["#e7dec1","#aaa795","#777e79","#646e75"][kind],width)
            if kind==3:stroke(p,"#ead8a3",1,.68,"7 5")
    for g,t in source.get("rail",[]):
        for ln in lines(g):
            stroke(ln,"#ded5bb",8);stroke(ln,"#5a625f",4.6);stroke(ln,"#d6c8a7",1,.85,"2 3")
    for g,t in source.get("bridge",[]):
        for poly in polys(g):polygon(poly,"#b4b4a3")
    buildings=[]
    for g,t in source.get("building",[]):
        for poly in polys(g):
            outer=poly[0]
            a=area(outer)
            if a<7.5: continue
            x,y=centre(outer)
            if 16<=x<=WIDTH-16 and 18<=y<=HEIGHT-16:
                buildings.append((x,y,poly,t,a))
    # Shared 2.5D treatment for every mapped footprint, without changing map coordinates.
    def richer_house(x,y,p,tags,a):
        rr=random.Random(round(100*x+17*y))
        ring=p[0]
        if ring[0]==ring[-1]: ring=ring[:-1]
        floors=min(9,max(1,float(tags.get("LICZBAKONDYGNACJI",1))))
        height=2.8 if a<22 else min(12,2.4+floors*1.35+rr.uniform(.25,1.35))
        use=tags.get("FUNKCJAOGOLNABUDYNKU","")
        industrial=any(k in use for k in ("przemysł","magazyn","transport"))
        if industrial: height=min(6.5,height)
        roof=rr.choice([("#c57553","#8c4436"),("#be654e","#864137"),("#899da1","#526773"),
                        ("#697e8d","#435760"),("#b78b6e","#785649"),("#b3a68e","#7c7668")])
        front=rr.choice(["#e3cfab","#efdbc3","#d6d5be","#efdec4","#d8b8a5"])
        top=[(u,v-height) for u,v in ring]
        if industrial:roof=rr.choice([("#8f9c9b","#6d7f85"),("#b4b1a3","#808b8e"),("#8494a2","#5c747c")])
        shadow_distance=max(2.4,height*.91)
        for dx,dy,opacity in [(shadow_distance,shadow_distance*.83,.16),(shadow_distance*.55,shadow_distance*.61,.23)]:
            polygon([[(u+dx,v+dy) for u,v in ring]],"#273932",opacity)
        polygon([ring],front)
        for i,((u,v),(q,w)) in enumerate(zip(ring,ring[1:]+ring[:1])):
            if (v+w)/2<y-1: continue
            polygon([[(u,v),(q,w),top[(i+1)%len(ring)],top[i]]],front if q-u<0 else "#ae9e83")
            length=math.dist((u,v),(q,w))
            if length<5 or height<3:continue
            windows=min(14,max(1,int(length/5.5)))
            for j in range(windows):
                f=(j+.5)/windows
                wx,wy=u+(q-u)*f,v+(w-v)*f-height*.62
                if abs(q-u)/length>.45:
                    for yoff in (0,-2.4) if floors>=3 and height>6 else (0,):
                        rect(wx-.91,wy+yoff,1.83,min(2.1,height*.43),"#574d40",.16)
                        rect(wx-.62,wy+yoff+.16,1.24,min(1.54,height*.29),"#7898a2",.12)
        polygon([top],roof[1])
        edge=max(zip(ring,ring[1:]+ring[:1]),key=lambda e:math.dist(*e))
        length=max(.1,math.dist(*edge))
        tx,ty=(edge[1][0]-edge[0][0])/length,(edge[1][1]-edge[0][1])/length
        nx,ny=-ty,tx
        coords=[((u-x)*tx+(v-y)*ty,(u-x)*nx+(v-y)*ny) for u,v in ring]
        l,r=min(z[0] for z in coords),max(z[0] for z in coords)
        b,t=min(z[1] for z in coords),max(z[1] for z in coords)
        def local(u,v):
            return (x+u*tx+v*nx,y-height+u*ty+v*ny)
        if not industrial and floors<=3 and len(ring)<=5 and a>24 and (r-l)*(t-b)<a*1.30:
            axis=(b+t)*.5
            stroke([local(l+.3,axis),local(r-.3,axis)],"#eed5bb",.54,.8)
            far=b if nx+ny>0 else t
            clipped=[[local(u,v) for u,v in [(l,far),(r,far),(r,axis),(l,axis)]]]
            name=f"roof_{round(x*10)}_{round(y*10)}"
            s.append(f'<clipPath id="{name}"><path d="{linepath(top,True)}"/></clipPath><g clip-path="url(#{name})">')
            polygon(clipped,roof[0])
            for j in range(1,1+min(11,int((t-b)/1.4))):
                row=b+j*1.4
                stroke([local(l,row),local(r,row)],"#3f3838",.18,.34)
            s.append("</g>")
            if r-l>9:
                cx,cy=local((l+r)*.5,axis-1)
                rect(cx-.5,cy-1.6,1.6,2.4,"#5e4d44",.25)
                rect(cx-.65,cy-1.8,1.75,.72,"#c0ab91",.18)
        stroke(top+top[:1],"#513e35",.38,.75)
    GRID=24
    def insert(grid,x1,y1,x2,y2,entry,spread=0):
        for gy in range(math.floor((y1-spread)/GRID),math.floor((y2+spread)/GRID)+1):
            for gx in range(math.floor((x1-spread)/GRID),math.floor((x2+spread)/GRID)+1):
                grid[gx,gy].append(entry)
    def seggrid(grid,a,b,entry,spread):
        insert(grid,min(a[0],b[0]),min(a[1],b[1]),max(a[0],b[0]),max(a[1],b[1]),entry,spread)
    water_buffer=defaultdict(list)
    for a,b in river_lines: seggrid(water_buffer,a,b,(a,b,8.0),9)
    for g,_ in source.get("rail",[]):
        for track in lines(g):
            for a,b in zip(track,track[1:]):seggrid(water_buffer,a,b,(a,b,6.6),7)
    road_buffer=defaultdict(list)
    for k,line,_ in streets:
        for a,b in zip(line,line[1:]):
            seggrid(road_buffer,a,b,(a,b,[4.1,5.3,7.4,8.7][k]),25)
    footprint=defaultdict(list)
    for x,y,p,t,a in buildings:
        ring=p[0]
        insert(footprint,min(u for u,v in ring),min(v for u,v in ring),
               max(u for u,v in ring),max(v for u,v in ring),ring,8.5)
    no_plant=defaultdict(list)
    for poly in water_shapes + [p[0] for k in ("yard","forest") for g,_ in source.get(k,[]) for p in polys(g)]:
        insert(no_plant,min(u for u,v in poly),min(v for u,v in poly),max(u for u,v in poly),max(v for u,v in poly),poly)
    planted=defaultdict(list)
    rr=random.Random(SEED+403)
    for gy in range(7,HEIGHT-9,8):
        for gx in range(7,WIDTH-9,8):
            x,y=gx+rr.uniform(-3.1,3.1),gy+rr.uniform(-3.1,3.1)
            g=(int(x//GRID),int(y//GRID))
            roads=road_buffer[g]
            if rr.random()>.43 or not roads:continue
            r=rr.uniform(2.4,4.9)
            near=min(seg_dist((x,y),a,b)-width for a,b,width in roads)
            if near<r*.87 or near>16.5:continue
            if any(seg_dist((x,y),a,b)<w+r*.62 for a,b,w in water_buffer[g]):continue
            if any(point_in(x,y,ring) for ring in no_plant[g]):continue
            if any(point_in(x,y,ring) or any(seg_dist((x,y),a,b)<r*.83 for a,b in zip(ring,ring[1:]+ring[:1])) for ring in footprint[g]):continue
            if any(math.dist((x,y),p)<7.6 for p in planted[g]):continue
            insert(planted,x,y,x,y,(x,y),7.6)
            circle(x+3,y+3,r*1.15,"#2d4d37",.24)
            circle(x,y,r,rr.choice(["#527459","#5d8155","#60805e"]))
            circle(x-r*.28,y-r*.27,r*.73,rr.choice(["#7a9c62","#8fa56a","#81a277"]))
            circle(x-r*.52,y-r*.39,r*.42,"#b8c681",.66)
    for x,y,p,t,a in sorted(buildings,key=lambda v:v[1]):
        richer_house(x,y,p,t,a)
    # Playground parcels are fictional; neighboring mapped footprints remain authentic.
    road_segs=[(a,b) for k,p,t in streets if k>=2 for a,b in zip(p,p[1:]) if math.dist(a,b)>1.0]
    used=[]
    def zone_ok(x,y,z):
        a,b,c,d=ZONES[z]
        if CONFIG:
            return point_in(x,y,ZONE_POLYGONS[z]) and all(seg_dist((x,y),i,j)>8 for i,j in zip(ZONE_POLYGONS[z],ZONE_POLYGONS[z][1:]+ZONE_POLYGONS[z][:1]))
        return a+12<x<a+c-12 and b+15<y<b+d-12
    def house(target,z):
        options=[(x,y) for x,y,p,t,a in buildings if zone_ok(x,y,z) and 13<a<470 and
                 ("mieszkalne" == t.get("FUNKCJAOGOLNABUDYNKU","").removeprefix("budynki ") or
                  "handlowo" in t.get("FUNKCJAOGOLNABUDYNKU","")) and
                 all(dist2((x,y),q)>30**2 for q in used)]
        if not options: raise RuntimeError(f"Not enough separated building footprints in zone {z}")
        p=min(options,key=lambda xy:dist2(target,xy))
        used.append(p)
        return tuple(round(x) for x in p)
    def plot(target):
        candidates=[]
        x0,y0=target
        for r in range(0,260,9):
            for dx in range(-r,r+1,9):
                for dy in (-r,r) if abs(dx)<r else range(-r,r+1,9):
                    p=(x0+dx,y0+dy)
                    if not zone_ok(*p,2) or any(dist2(p,q)<40**2 for q in used):continue
                    if any(dist2(p,(x,y))<23**2 for x,y,_,_,_ in buildings):continue
                    if any(point_in(*p,w) for w in water_shapes):continue
                    if any(seg_dist(p,a,b)<17 for a,b in river_lines):continue
                    sep=min((seg_dist(p,a,b) for a,b in road_segs if min(a[0],b[0])-95<p[0]<max(a[0],b[0])+95 and min(a[1],b[1])-95<p[1]<max(a[1],b[1])+95),default=1e3)
                    if 12<sep<83: candidates.append(p)
            if candidates:
                best=min(candidates,key=lambda p:dist2(p,target));used.append(best)
                rect(best[0]-9,best[1]-8,18,16,"#ac9865",2)
                stroke([(best[0]-8,best[1]-7),(best[0]+8,best[1]-7),(best[0]+8,best[1]+7),(best[0]-8,best[1]+7),(best[0]-8,best[1]-7)],"#e4c889",.9,1,"2 2")
                return best
        raise RuntimeError(f"Couldn't place vacant game plot at {target}")
    if art_only:
        layout=(ROOT/("city_layout.gd" if CITY=="bialogard" else f"city_{CITY}.gd")).read_text()
        chosen=json.loads(re.search(r"^const LOTS = (.*)$",layout,re.M)[1])
        def marker(key):
            return tuple(map(float,re.search(rf"const {key} := Vector2\(([^,]+), ([^)]+)\)",layout).groups()))
        base,shop=marker("BASE_PT"),marker("SHOP_PT")
        plots=json.loads(re.search(r"^const BUILD_PLOTS = (.*)$",layout,re.M)[1])
        for i in plots:
            x,y=chosen[i]["x"],chosen[i]["y"]
            rect(x-9,y-8,18,16,"#ac9865",2)
            stroke([(x-8,y-7),(x+8,y-7),(x+8,y+7),(x-8,y+7),(x-8,y-7)],"#e4c889",.9,1,"2 2")
        for x,y,col in [(*base,"#edb368"),(*shop,"#6dbdb7")]:
            circle(x,y,7,col,.72);circle(x,y,3,col)
        s.append("</svg>")
        (OUT/f"city_{CITY}.svg").write_text("\n".join(s),encoding="utf-8")
        print(CITY,len(buildings),"enhanced buildings; preserved",len(chosen),"lots")
        return
    targets=[
     [(180,254),(250,254),(360,250),(250,328),(430,329),(455,254),(521,310),(386,398),(130,358),(261,441),(450,447),(542,400),(161,498),(252,506),(345,490),(514,492),(180,552),(368,537),(533,534)],
     [(640,452),(760,455),(920,449),(1010,477),(621,560),(778,576),(961,576),(658,687),(794,683),(947,694),(1030,744)],
     [(740,850),(865,842),(1020,972),(974,844),(1115,1056),(715,922),(932,1110),(784,970),(834,1047),(1050,866)],
    ]
    if CONFIG: targets = CONFIG["targets"]
    chosen=[]
    for z,tgs in enumerate(targets):
        for (x,y),kind in zip(tgs,OLD_KINDS_BY_ZONE[z],strict=True):
            i=len(chosen)
            px,py=plot((x,y)) if i in PLOT_IDXS else house((x,y),z)
            chosen.append(dict(x=px,y=py,zone=z,kind=kind))
    base=house(CONFIG["base_target"] if CONFIG else (325,436),0); shop=house(CONFIG["shop_target"] if CONFIG else (451,374),0)
    for x,y,col in [(*base,"#edb368"),(*shop,"#6dbdb7")]:
        circle(x,y,7,col,.72);circle(x,y,3,col)
    # Use authentic segments, not simulated straight streets; the runner ping-pongs each polyline.
    routes=[]
    for k,p,t in sorted(streets,key=lambda rec:route_length(rec[1]),reverse=True):
        if k<2 or not all(35<x<WIDTH-35 and 35<y<HEIGHT-35 for x,y in p):continue
        if not 100<route_length(p)<544:continue
        if any(math.dist(p[len(p)//2],r[len(r)//2])<180 for r in routes):continue
        routes.append(p)
        if len(routes)==7:break
    s.append("</svg>")
    (OUT/f"city_{CITY}.svg").write_text("\n".join(s),encoding="utf-8")
    v=lambda a:f"Vector2({a[0]:g}, {a[1]:g})"
    r=lambda a:"Rect2("+", ".join(map(str,a))+")"
    def label_on(layer,name,target):
        options=[p for g,a in source[layer] if name in (a.get("NAZWA"),a.get("ULICANAZWA1")) for ln in lines(g) for p in ln]
        p=min(options,key=lambda p:dist2(p,target))
        return round(p[0]),round(p[1]-9)
    label_data=[] if CONFIG else [
        ("Parsęta",label_on("river","Parsęta",(291,705)),.3),
        ("Liśnica",label_on("river","Liśnica",(481,631)),.3),("Plac Wolności",PLAZA,.80),
        ("Dworzec PKP",(448,363),1.1),("Kołobrzeska",label_on("road","Kołobrzeska",(260,400)),.92),
        ("Zwycięstwa",label_on("road","Zwycięstwa",(1140,456)),1.03),
        ("Połczyńska",label_on("road","Połczyńska",(965,875)),1.04)]
    if CONFIG:
        label_data=[(name,label_on(layer,name,target) if layer else target,zoom)
                    for name,layer,target,zoom in CONFIG["labels"]]
    labels="["+",\n ".join(f"[{json.dumps(a,ensure_ascii=False)}, {v(p)}, {m:g}]" for a,p,m in label_data)+"]"
    route_text="["+",\n ".join("["+", ".join(map(v,p))+"]" for p in routes)+"]"
    zones_text = "["+",\n ".join("["+", ".join(map(v,p))+"]" for p in ZONE_POLYGONS)+"]"
    for lot in chosen:
        assert point_in(lot["x"],lot["y"],ZONE_POLYGONS[lot["zone"]]), lot
    (ROOT/("city_layout.gd" if CITY=="bialogard" else f"city_{CITY}.gd")).write_text(
        "extends RefCounted\n# Generated by design/bialogard_map.py. See design/MAP-CREDITS.txt.\n"+
        "const LOTS = "+json.dumps(chosen,ensure_ascii=False,separators=(",",":"))+"\n"+
        "const BUILD_PLOTS = "+str(PLOT_IDXS)+"\n"+
        f"const START_VIEW := {v(START)}\n"+
        "const LEGACY_PINS = ["+", ".join(v((chosen[i]['x'],chosen[i]['y'])) for i in (3,4,9,7))+"]\n"+
        "const ZONE_POINTS = ["+", ".join(map(v,ZONE_PTS))+"]\n"+
        "const ZONE_AREAS = ["+", ".join(map(r,ZONES))+"]\n"+
        f"const ZONE_POLYGONS = {zones_text}\n"+
        f"const BASE_PT := {v(base)}\nconst SHOP_PT := {v(shop)}\n"+
        f"const MAP_LABELS = {labels}\nconst TRAFFIC_ROUTES = {route_text}\n",
        encoding="utf-8")
    assert len(chosen)==40 and len(set(used))==42
    print(f"{len(buildings)} buildings, {len(streets)} street geometries, {len(routes)} traffic routes, {len(chosen)} lots")

if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--city", choices=("bialogard","koszalin","szczecin"), default="bialogard")
    parser.add_argument("--import-sources", type=Path, metavar="GPKG_DIR")
    parser.add_argument("--art-only", action="store_true", help="repaint every building while preserving the existing layout and saves")
    parser.add_argument("--only-data", action="store_true", help="prepare the vector extract but do not render")
    options = parser.parse_args()
    CITY = options.city
    if CITY != "bialogard":
        CONFIG = json.loads((HERE / f"{CITY}_zones.json").read_text(encoding="utf-8"))
        GEO = HERE / f"{CITY}_geodata.json"
        WEST, SOUTH, EAST, NORTH = CONFIG["bbox"]
        METRES = (EAST-WEST)/WIDTH
        assert abs(METRES-(NORTH-SOUTH)/HEIGHT)<.001
        SEED = CONFIG["art_seed"]
        ZONE_POLYGONS = CONFIG["polygons"]
        ZONE_PTS = CONFIG["zone_points"]
        START = tuple(CONFIG["start"])
        ZONES = [(min(x for x,y in p),min(y for x,y in p),max(x for x,y in p)-min(x for x,y in p),max(y for x,y in p)-min(y for x,y in p)) for p in ZONE_POLYGONS]
    if options.import_sources:
        layers=cut_gpkg(options.import_sources)
        for key in ("building","road","rail","river","water","forest","meadow","urban"):
            if not layers[key]: raise RuntimeError(f"Missing required BDOT10k geometry: {key}")
        GEO.write_text(json.dumps(layers,separators=(",",":"),ensure_ascii=False)+"\n",encoding="utf-8")
    if not options.only_data:
        build(json.loads(GEO.read_text(encoding="utf-8")), options.art_only)
