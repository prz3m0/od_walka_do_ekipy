"""Hand-authored game layout and deterministic illustrated buildings. No third-party geometry."""
import json, random, re
from pathlib import Path
R=random.Random(5206)
base=Path(__file__).resolve().parents[1]/'art'
out=['<svg xmlns="http://www.w3.org/2000/svg" width="2880" height="2320" viewBox="0 0 1440 1160">','<defs><linearGradient id="land" x2="1" y2="1"><stop stop-color="#c9d5ae"/><stop offset="1" stop-color="#9aaf80"/></linearGradient></defs>']
def rect(x,y,w,h,c,r=0):
 out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>')
def path(d,c,w):
 out.append(f'<path d="{d}" stroke="{c}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
def poly(pts,c):
 out.append(f'<polygon points="{" ".join(f"{x},{y}" for x,y in pts)}" fill="{c}"/>')
def ellipse(x,y,a,b,c):
 out.append(f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{c}"/>')
def tree(x,y,r):
 ellipse(x+8,y+8,r*1.1,r*.7,'#3d574c33')
 ellipse(x,y,r,r*.87,R.choice(['#5f825b','#6e905f','#4f7559','#7c9d66']))
 ellipse(x-r*.23,y-r*.22,r*.59,r*.53,'#bcd28c70')
def road(d,w):
 path(d,'#edf0d9',w+16);path(d,'#a29e93',w+6);path(d,'#687680',w)
 out.append(f'<path d="{d}" stroke="#eee0b878" stroke-width="1.8" stroke-dasharray="12 12" fill="none"/>')
rect(0,0,1440,1160,'url(#land)')
for _ in range(680):
 x,y=R.randrange(1440),R.randrange(1160)
 ellipse(x,y,R.randrange(3,26),R.randrange(2,13),R.choice(['#e4e8bc28','#52744d1a','#f5dfaf25']))
river='M 611 -55 C 470 135 727 210 642 367 S 577 505 624 604 S 695 735 602 832 S 505 981 554 1210'
tributary='M 1435 500 C 1250 488 1227 572 1060 568 S 799 509 625 591'
for d,w in [(river,59),(tributary,37)]:
 path(d,'#749574',w+23);path(d,'#447d88',w);path(d,'#5d9fab',w-11)
for x,y in [(593,90),(655,303),(616,475),(643,655),(592,848),(541,1110),(1091,564),(1355,512),(825,549)]:
 path(f'M{x-10} {y} q 7 -4 20 -1','#a8d5d290',2)
roads=[
 ('M -10 126 H 440 Q 476 126 501 151 L 529 180 H 1449',30),
 ('M -10 392 H 490 Q 518 392 539 367 L 555 348 H 1270 Q 1319 348 1365 380 H 1450',32),
 ('M -10 694 H 460 Q 493 694 528 718 H 1450',34),
 ('M -10 1012 H 437 Q 490 1012 524 1000 H 1450',32),
 ('M 184 -12 V 1005 Q 184 1050 122 1170',29),
 ('M 405 -12 V 680 Q 405 730 365 774 V 1170',27),
 ('M 794 -12 V 1170',29),
 ('M 1044 -12 V 498 Q 1044 530 1028 564 L 1003 626 V 1170',29),
 ('M 1271 -12 V 950 Q 1271 992 1313 1018 L 1397 1170',25),
 ('M -15 255 H 466 Q 500 255 512 289 L 532 347',17),
 ('M 185 538 H 517 Q 549 538 572 518',17),
 ('M 795 865 H 1446',19),
 ('M 801 258 H 1270',16),
 ('M 802 444 H 1267',16),
]
for d,w in roads:road(d,w)
for x,y in [(794,550),(1040,548),(1271,521),(633,180),(645,348),(654,718),(541,1000)]:
 for dx in [-4,4]:
  path(f'M{x-10} {y+dx} h 20','#d6ccacaa',1.5)
for x,y,w,h in [(836,285,120,39),(1068,381,148,40),(56,520,87,113),(807,917,147,56),(1099,767,112,59),(214,1070,105,60)]:
 rect(x,y,w,h,'#a8bd8d',11)
 for _ in range(12):
  tree(x+R.randrange(10,w-8),y+R.randrange(7,h-6),R.randrange(5,12))
# parcellations sit between the streets. Each tuple gives a block and zoning.
blocks=[(18,20,145,82,0),(208,20,170,83,0),(433,20,106,83,0),
(18,151,145,84,0),(209,150,166,87,0),(428,164,74,70,0),
(18,287,144,81,0),(208,283,168,84,0),(429,287,86,78,0),
(20,426,144,74,0),(208,420,168,98,0),(428,420,110,98,0),
(210,562,165,101,0),(428,565,126,104,0),(24,732,139,94,0),
(209,733,122,95,0),(393,761,145,92,0),(23,850,143,130,0),
(207,855,123,125,0),(383,875,129,103,0),
(817,20,200,135,1),(1070,18,175,137,1),(1294,22,124,134,1),
(815,201,201,36,1),(1070,203,173,36,1),(1297,207,121,115,1),
(975,286,48,38,1),(1068,287,176,37,1),(1297,394,119,78,1),
(819,369,198,50,1),(825,466,171,58,1),(1070,464,175,46,1),
(813,605,158,79,2),(1040,617,204,68,2),(1299,569,119,120,2),
(817,746,156,92,2),(1043,746,49,94,2),(1299,744,117,92,2),
(816,884,160,27,2),(1037,889,205,90,2),(1299,890,117,91,2),
(811,1037,166,91,2),(1026,1038,175,92,2),(1228,1048,94,84,2)]
def building(x,y,w,h,t):
 d=R.randrange(9,18) if t not in (2,3) else R.randrange(15,23)
 wall=R.choice(['#f0d5ac','#ddc1a1','#d8d7bb','#e5e1cc','#b8c8c2'])
 roof=R.choice(['#ae624b','#c17555','#657d82','#5e6a86','#8c625e','#956f55','#597472'])
 if t==3:roof=R.choice(['#82938c','#58868c','#7c829a'])
 poly([(x+5,y+7),(x+w+18,y+13),(x+w+21,y+h+15),(x+12,y+h+14)],'#38524d43')
 poly([(x,y+h-d),(x+w,y+h-d),(x+w,y+h+4),(x,y+h+4)],wall)
 poly([(x+w-5,y-d),(x+w,y-d+3),(x+w,y+h+4),(x+w-5,y+h)],'#846e656b')
 rect(x-1,y-d,w+1,h-1,roof,2)
 if t in (0,1,2):
  poly([(x-1,y-d),(x+w*.47,y-d+6),(x+w*.52,y+h-d-2),(x-1,y+h-d-1)],'#ffffff20')
  path(f'M{x+w*.47} {y-d+6} L{x+w*.52} {y+h-d-2}','#463d444d',1.5)
  rect(x+w*.64,y-d+4,5,8,'#f4e2ac')
 else:
  rect(x+4,y-d+4,w-8,h-8,'#344f594f',2)
  for off in range(6,int(w-9),12):rect(x+off,y-d+7,6,5,'#a8c8c8',1)
 for off in range(5,int(w-5),10):
  rect(x+off,y+h-d+3,5,5,'#426273',1)
  if d>14:rect(x+off,y+h-d+11,5,4,'#557485',1)
 return (round(x+w/2),round(y+h-d*0.6))
places=[]
for bi,(bx,by,bw,bh,z) in enumerate(blocks):
 rect(bx,by,bw,bh,['#9db686','#abbc9a','#a5ba8e'][z],7)
 cols=max(2,int(bw/(39 if z==0 else 52))); rows=2 if bh>=72 else 1
 for ix in range(cols):
  for iy in range(rows):
   pw,ph=bw/cols,bh/rows
   x,y=bx+ix*pw,by+iy*ph
   rect(x+1,y+1,pw-2,ph-2,R.choice(['#aac096','#afc395','#b6c99d','#9fb68d']),4)
   if R.random()<.09:
    for _ in range(3):tree(x+R.randrange(6,int(pw)-5),y+R.randrange(6,int(ph)-5),R.randrange(4,8))
    continue
   t=R.choice([0,0,1,1,2] if z==0 else [1,2,2,3] if z==1 else [1,2,3,3])
   w=min(pw-9,R.randrange(20,31) if t<2 else R.randrange(31,46))
   h=min(ph-13,R.randrange(14,24) if t<2 else R.randrange(20,31))
   xx=x+R.uniform(4,pw-w-3); yy=y+ph-h-5
   rect(x+pw*.56,y+ph-8,5,9,'#dbd3b8',1)
   p=building(xx,yy,w,h,t)
   if R.random()<.9:tree(x+6,y+9,R.randrange(5,9))
   if R.random()<.35:tree(x+pw-7,y+ph-8,R.randrange(4,8))
   if ix==min(1,cols-1) and iy==0:
    places.append({'x':p[0],'y':p[1],'zone':z,'kind':t})
# Explicit landmarks for the base, shop, and a town-square ensemble.
rect(233,557,68,53,'#d3c8a9',4);building(244,579,43,21,3)
rect(435,414,63,49,'#dfcdad',5);building(443,430,45,27,3)
rect(847,378,82,39,'#e3d0ae',5);building(867,386,36,27,2)
for x,y in [(850,386),(922,410),(852,413),(927,383)]:tree(x,y,5)
out.append('</svg>')
def opacity(m):
 return f'{m[1]}="#{m[2]}" {m[1]}-opacity="{int(m[3],16)/255:.4f}"'
(base/'city_v4.svg').write_text(re.sub(r'(fill|stroke)="#([a-fA-F0-9]{6})([a-fA-F0-9]{2})"',opacity,'\n'.join(out)),encoding='utf-8')
(base/'city_lots.json').write_text(json.dumps(places,separators=(',',':')),encoding='utf-8')
(base.parent/'city_layout_legacy.gd').write_text(
 'extends RefCounted\n# Generated by design/city_art.py. Fictional geometry.\nconst LOTS = '+json.dumps(places,indent=1,ensure_ascii=False)+'\n',
 encoding='utf-8')
