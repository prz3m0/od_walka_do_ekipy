#!/usr/bin/env python3
"""Step 1 for a new town: find its centre and neighbourhood names in BDOT10k (OT_ADMS_P)
and write design/<key>_zones.json with the map frame.
  python design/town_prepare.py KEY GPKG_DIR"""
import json, subprocess, sys, math
from pathlib import Path
HERE = Path(__file__).resolve().parent
SIZES = {"S": 2900, "M": 3800, "L": 4500}   # map width in metres (1440 px)
def main(key, src):
    town = json.loads((HERE/"towns.json").read_text(encoding="utf-8"))[key]
    path = next(Path(src).glob("*OT_ADMS_P.gpkg"))
    g = json.loads(subprocess.run(["ogr2ogr","-f","GeoJSON","/vsistdout/",str(path)],capture_output=True,text=True,check=True).stdout)
    pts = [(f["properties"].get("NAZWA"), f["properties"].get("RODZAJ"), f["geometry"]["coordinates"]) for f in g["features"] if f["geometry"]]
    centre = next(c for n, r, c in pts if n == town["name"] and r == "miasto")
    x, y = centre[0], centre[1]
    if x > y: x, y = y, x   # ensure (easting, northing) for CS92 in this region
    w = SIZES[town["size"]]; h = w*1160/1440
    bbox = [round(x-w/2), round(y-h/2)]
    bbox += [bbox[0]+w, bbox[1]+round(h)]
    w_real = bbox[2]-bbox[0]; h_real = round(w_real*1160/1440, 3)
    bbox[3] = bbox[1]+h_real
    parts = []
    for n, r, c in pts:
        if r != "część miasta": continue
        cx, cy = (c[0], c[1]) if c[0] < c[1] else (c[1], c[0])
        if bbox[0]+w*.04 < cx < bbox[2]-w*.04 and bbox[1]+h*.04 < cy < bbox[3]-h*.04:
            parts.append([n, round(cx,1), round(cy,1)])
    cfg = {"bbox": bbox, "art_seed": int(town["teryt"]), "centre": [round(x,1), round(y,1)], "parts": parts}
    (HERE/f"{key}_zones.json").write_text(json.dumps(cfg, ensure_ascii=False), encoding="utf-8")
    print(key, town["name"], "centre", round(x), round(y), "parts:", [p[0] for p in parts])
if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
