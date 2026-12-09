"""Render original city and job-site illustrations: blender -b -t 8 --python design/render_art.py."""
import bpy, math, random, json
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
OUT=Path(__file__).resolve().parent.parent / "art"
OUT.mkdir(exist_ok=True)
random.seed(14)

def srgb(v):
    return v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4
def mat(code):
    name=code.replace('#','')
    if name in bpy.data.materials: return bpy.data.materials[name]
    m=bpy.data.materials.new(name)
    m.diffuse_color=tuple(srgb(int(name[i:i+2],16)/255) for i in [0,2,4])+(1,)
    return m

def base():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES'
    s.cycles.samples=48
    s.cycles.use_denoising=False
    s.cycles.max_bounces=5
    s.render.threads_mode='FIXED'
    s.render.threads=8
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGB'
    s.render.film_transparent=False
    s.view_settings.view_transform='AgX'
    s.view_settings.look='AgX - Medium High Contrast'
    s.view_settings.exposure=.23
    world=bpy.data.worlds.new('Sky bounce')
    world.use_nodes=True
    world.node_tree.nodes['Background'].inputs[0].default_value=(.78,.86,1,1)
    world.node_tree.nodes['Background'].inputs[1].default_value=.4
    s.world=world
    bpy.ops.object.light_add(type='SUN',location=(-10,-15,22))
    o=bpy.context.object
    o.rotation_euler=(Vector((0,0,0))-o.location).to_track_quat('-Z','Y').to_euler()
    o.data.energy=2.25
    o.data.angle=.20
    o.data.color=(1,.89,.75)
    return s

def objmat(o,color): o.data.materials.append(mat(color))
def box(x,y,z,w,d,h,cl,b=.045):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    o=bpy.context.object
    o.dimensions=(w,d,h)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    objmat(o,cl)
    if b > 0:
        v=o.modifiers.new('Soft edges','BEVEL');v.width=b;v.segments=2
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o

def ball(x,y,z,scale,col,sub=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=(x,y,z))
    o=bpy.context.object
    o.scale=scale
    objmat(o,col)
    for f in o.data.polygons:f.use_smooth=True
    return o

def cyl(x,y,z,rad,h,col):
    bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=rad,depth=h,location=(x,y,z))
    o=bpy.context.object
    objmat(o,col)
    return o

def camera(s,loc,focus,width,res):
    bpy.ops.object.camera_add(location=loc)
    o=bpy.context.object
    o.rotation_euler=(Vector(focus)-o.location).to_track_quat('-Z','Y').to_euler()
    o.data.type='ORTHO';o.data.ortho_scale=width
    s.camera=o
    s.render.resolution_x,s.render.resolution_y=res
    s.render.resolution_percentage=100
    return o

def render(s,name):
    s.render.filepath=str(OUT/(name+'.png'))
    bpy.ops.render.render(write_still=True)

def tree(x,y,r=.42):
    cyl(x,y,.47,.11,.94,'8d6753')
    for dx,dy,z,u,cl in [(-.14,.04,1.14,.80,'5b9a65'),(.16,.06,1.22,.79,'79aa66'),(0,-.16,1.28,.84,'84ac5e'),(.015,.075,1.57,.76,'9cbd6f')]:
        ball(x+dx,y+dy,z, (r*u,r*u,r*.99),'%s'%cl)

def car(x,y,color,ang=0):
    def part(dx,dy,z,w,d,h,col,b=.045):
        o=box(x+dx*math.cos(ang)-dy*math.sin(ang),y+dx*math.sin(ang)+dy*math.cos(ang),z,w,d,h,col,b)
        o.rotation_euler.z=ang
    part(0,0,.24,.62,1.16,.35,color,.12)
    part(0,.02,.47,.47,.62,.22,'415d6d',.10)
    part(0,.01,.58,.38,.35,.072,color)
    for sg in [-1,1]:
        for yy in [-.32,.32]:part(sg*.30,yy,.14,.09,.23,.19,'253845')
        part(sg*.18,-.574,.27,.13,.045,.08,'f8deb2')
        part(sg*.18,.574,.27,.13,.045,.08,'db6a5f')

def house(x,y,w,d,h,front,roof,kind):
    box(x,y,.10,w+.36,d+.36,.20,'dfcdb8',.09)
    box(x,y,h/2+.18,w,d,h,front,.09)
    box(x,y,h+.14,w+.22,d+.22,.16,roof)
    if kind<4:
        # roof with shallow ribs; apartment block or three-storey townhouses
        box(x,y,h+.24,w+.26,d+.25,.14,roof)
        for k in range(4):
            xx=x-w*.39+k*w*.26
            box(xx,y,h+.325,.045,d*.98,.035,{'b66450':'ce7760','4b7285':'7199a7','597e6d':'83a48e','657d96':'8ba2b9'}.get(roof,'baa693'),.01)
        box(x+w*.23,y+d*.24,h+.48,.33,.36,.39,'d4c4a8')
        for z in ([.91,1.56] if h>1.65 else [.85]):
            for u in [-.30,0,.30]:
                xx=x+w*u
                box(xx,y-d*.5-.04,z,.47,.09,.47,'e8ddc8')
                box(xx,y-d*.5-.095,z+.025,.35,.029,.37,'425e71',.02)
                box(xx,y-d*.5-.112,z,.025,.014,.37,'b7b8aa',.004)
                box(xx,y-d*.5-.12,z-.23,.53,.22,.062,'d4c4ad')
            for u in [-.24,.25]:
                box(x+w*.5+.048,y+d*u,z,.092,.56,.46,'e8ddc8')
                box(x+w*.5+.098,y+d*u,z,.03,.43,.35,'4f7081',.015)
        box(x-w*.05,y-d*.5-.06,.40,.45,.12,.66,'775048')
        box(x-w*.05,y-d*.5-.30,.10,.63,.48,.13,'d9c6ad')
    else:
        for k in range(2 if kind==4 else 3):
            xx=x+(k-(.5 if kind==4 else 1))*w*.30
            box(xx,y-d*.5-.06,.60,w*.27,.12,.87,'3d6474' if kind==4 else '45545e')
            if kind==4:
                for z in [.32,.52,.72,.91]:box(xx,y-d*.5-.126,z,w*.25,.018,.026,'82a6a7',.005)
        if kind==5:
            for k in range(7):
                xx=x-w*.42+k*w*.14
                box(xx,y-d*.5-.19,1.06,w*.145,.45,.11,'f0ad65' if k%2==0 else 'f3e4c4')
        for k in range(2):
            box(x+w*.22,y+d*.24-k*.47,h+.27,.46,.34,.26,'dad6ca')

def city():
    s=base()
    box(0,0,-.24,58,53,.4,'96a37c',0)
    # Courtyards grid, asphalt lanes and paving
    for x in [-3.05,3.05]:
        for y in [4.5,0,-4.5]:
            box(x,y,.015,4.94,3.49,.13,'e5d8bd',.15)
            box(x+.04,y+.13,.073,4.68,3.15,.09,'a7b489',.15)
    for x in [-6.55,0,6.55]:
        box(x,0,.034,1.30,18,.052,'6c7880',.07)
        for j in range(-8,9):
            if abs(abs(j)-2.25)<.6 or abs(abs(j)-6.75)<.6:continue
            box(x,j,.068,.027,.40,.012,'e1d0a9',0)
    for y in [-6.75,-2.25,2.25,6.75]:
        box(0,y,.035,18,1.02,.053,'6c7880',.07)
        for x in [-6.55,0,6.55]:
            for j in range(5):box(x-.43+j*.21,y-.66,.072,.108,.30,.014,'e6dcca',.005)
    positions=[(-3.15,4.53),(3.06,4.53),(-3.13,0),(3.03,0),(-3.20,-4.55),(3.18,-4.50)]
    configs=[(2.65,1.72,1.57,'f3d1a5','b66450'),(2.85,1.95,2.03,'d4e2df','4b7285'),(2.64,1.91,1.9,'ebdec1','597e6d'),(2.87,1.86,2.0,'dfd0cc','657d96'),(2.87,1.86,1.16,'bdcebe','568c82'),(2.78,1.85,1.23,'ecdabd','c87e52')]
    for i,((x,y),(w,d,h,f,r)) in enumerate(zip(positions,configs)):
        house(x,y,w,d,h,f,r,i)
        tree(x-1.86,y-.88,.44)
        tree(x+1.78,y+.97,.43)
        for k in range(2): ball(x+1.68-k*.35,y-.84,.16,(.22,.21,.20),'789a65')
        if i != 4: box(x,y-1.17,.092,.55,.66,.035,'d5c6aa',.04)
        if i==4:box(x+.10,y-1.2,.093,2.2,.75,.04,'d8c8ac',.05)
    for x in [-8.3,7.9]:
        for y in [-5.4,-3.0,0.2,3.25,5.8]:tree(x,y,.60)
    for x,y,c,a in [(0,-4.28,'dd8a64',0),(0,3.62,'e9dba4',0),(-2.7,-2.23,'6092a1',math.pi/2),(3.0,2.20,'eac29a',math.pi/2),(6.60,-3.8,'ceb4bc',0)]:
        car(x,y,c,a)
    cam=camera(s,(5,-25,30),(0,0,.08),17.2,(960,842))
    bpy.context.view_layer.update()
    anchors=[]
    for (x,y),(_,_,h,_,_) in zip(positions,configs):
        v=world_to_camera_view(s,cam,Vector((x,y,h+.51)))
        anchors.append([round(v.x,5),round(1-v.y,5)])
    (OUT/'map_anchors.json').write_text(json.dumps(anchors))
    print("ANCHORS",anchors,flush=True)
    render(s,'district')

def room():
    s=base()
    box(0,0,-.40,12.6,10.6,.42,'27343d',.30)
    for index,y in enumerate([2.10,-2.16]):
        box(0,y,-.14,11.9,3.94,.27,'604939',.12)
        for row in range(9):
            for k in range(8):
                x=-5.27+k*1.50
                c=random.choice(['bd936e','c29d79','bb956f','c8a680','caa783','b5906f'])
                if index==1:c=random.choice(['b3ad98','beb7a4','bdb39b','b7ac92'])
                box(x+(.18 if row%2 else 0),y-1.71+.43*row,.021,1.485,.417,.057,c,.013)
        if index==0:
            box(0,y+1.89,.34,11.86,.26,.69,'e8dbbd',.06)
        else:
            box(-.85,y+1.89,.34,10.16,.26,.69,'d8e1e1',.06)
            box(5.79,y+1.89,.34,.28,.26,.69,'d8e1e1',.04)
        box(-5.81,y+.04,.28,.27,3.65,.57,'e8dbbd' if not index else 'd8e1e1',.06)
        for x in [-4.8,0.6]:
            box(x,y+1.86,.66,1.39,.30,.11,'f6eee0')
            box(x,y+1.86,.72,1.17,.17,.024,'7399ae')
            box(x,y+1.85,.74,.041,.19,.016,'f6eee0')
        if index==0:
            box(-3.9,y+.05,.07,2.87,1.45,.09,'c8a49a',.065)
            box(-4.34,y+.48,.22,1.70,.84,.36,'496e6c',.13)
            box(-4.34,y+.83,.40,1.76,.23,.43,'548380',.10)
            for x in [-5.12,-3.56]:box(x,y+.52,.37,.26,.73,.29,'548380',.10)
            box(-4.60,y+.57,.46,.36,.34,.12,'dcaa63',.08)
            box(-4.1,y-.33,.27,.88,.55,.11,'ba8e62',.08)
            for x in [-4.42,-3.76]: box(x,y-.34,.14,.09,.34,.23,'584439')
            cyl(-3.97,y-.30,.36,.10,.09,'f0ddbf')
        else:
            box(-4.34,y,.12,1.84,2.11,.22,'8e6856',.11)
            box(-4.34,y,.29,1.74,1.96,.19,'eee0c6',.11)
            box(-4.34,y-.47,.41,1.78,1.08,.11,'698b9f',.10)
            for x in [-4.73,-3.94]:box(x,y+.64,.44,.64,.42,.15,'f5eee2',.07)
            box(-3.13,y+.62,.25,.53,.48,.44,'987559')
            ball(-3.15,y+.63,.53,(.15,.15,.14),'edc385')
        for x, yy in [(-2.34,y+1.20),(5.02,y+1.13)]:
            cyl(x,yy,.12,.22,.22,'a86d55')
            for dx,dy,col in [(-.12,.04,'749668'),(.11,.07,'a0b77a'),(0,-.14,'6a8b65')]:ball(x+dx,yy+dy,.35,(.16,.14,.23),col)
        # Renovation details stay out of the walking lanes.
        for k in range(2):
            cyl(3.37+k*.48,y-1.26,.12,.19,.21,'d6c4ad')
            cyl(3.37+k*.48,y-1.26,.23,.17,.02,'889c92')
        box(.03,y-1.38,.075,.99,.48,.10,'bab398',.05)
        box(.10,y-1.38,.131,.63,.12,.027,'995746',.025)
    box(4.95,.036,-.03,1.48,.66,.17,'bb9b71',.13)
    for k in range(6):box(4.38+.21*k,.037,.06,.020,.43,.013,'a88863',0)
    camera(s,(0,-.3,18),(0,0,0),12.55,(940,776))
    render(s,'apartment')

if __name__=='__main__':
    import sys
    mode=sys.argv[-1] if '--' in sys.argv else 'both'
    if mode in ('both','city'):city()
    if mode in ('both','room'):room()
