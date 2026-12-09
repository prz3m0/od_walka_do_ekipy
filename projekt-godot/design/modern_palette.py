"""Modern palette for map SVG: changes only colours, never geometry."""
import re, sys, colorsys
def tf(hexc):
    r,g,b=(int(hexc[i:i+2],16)/255 for i in (1,3,5))
    h,l,s=colorsys.rgb_to_hls(r,g,b); hd=h*360
    if 65<=hd<=165 and s>=0.18:      # greenery and base land
        s=min(1,s*1.40); l=min(0.9,l+0.04)
    elif 30<=hd<65 and s<0.40 and l>0.62:   # fields, sand: keep a light warm tint
        s=s*0.75; l=min(0.94,l+0.05)
    elif s<0.40 and l>0.62:          # walls, roads, plazas: clean light neutrals
        s=s*0.30; l=min(0.965,l+0.06)
    elif (hd<45 or hd>335) and s>0.25:   # red/terracotta roofs
        s=min(1,s*1.30); l=min(0.85,l+0.09)
    elif 185<=hd<=260:               # water, slate roofs, glass
        s=min(1,s*1.45); l=min(0.9,l+0.05)
    elif 30<=hd<65 and s>0.2:        # ochre / sand
        s=min(1,s*1.15); l=min(0.9,l+0.05)
    r,g,b=colorsys.hls_to_rgb(h,l,s)
    return '#%02x%02x%02x'%(round(r*255),round(g*255),round(b*255))
src,dst=sys.argv[1],sys.argv[2]
t=open(src).read()
cache={}
def rep(m):
    c=m.group(0).lower()
    if c not in cache: cache[c]=tf(c)
    return cache[c]
t=re.sub(r'#[0-9a-fA-F]{6}\b',rep,t)
open(dst,'w').write(t)
print(len(cache),'colours remapped')
