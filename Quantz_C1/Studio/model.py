import bpy, bmesh, math, os, json
from math import sin, cos, pi, radians
from mathutils import Vector, Matrix
from pathlib import Path
from functools import lru_cache

out=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
def mat(name, color, metal, roughness):
    material=bpy.data.materials.new(name)
    material.use_nodes=True
    node=material.node_tree.nodes['Principled BSDF']
    node.inputs['Base Color'].default_value=(*color,1)
    node.inputs['Roughness'].default_value=roughness
    node.inputs['Metallic'].default_value=metal
    return material

steel=mat('Brushed nickel',(.62,.64,.69),.91,.245)
lip=mat('Polished edge',(.81,.84,.86),.96,.155)
zinc=mat('Passivated steel',(.31,.34,.37),.84,.37)
solder=mat('Solder',(.59,.61,.61),.91,.245)
black=mat('Black resin',(.009,.012,.016),.04,.46)
carbon=mat('Glass filled resin',(.028,.029,.034),.03,.56)
oxide=mat('Black oxide',(.046,.052,.058),.72,.27)
nut=mat('Nickel nut',(.29,.31,.32),.86,.31)
contacts=mat('Gold flash',(.96,.51,.108),.88,.21)
mask=mat('Radio mask',(.004,.076,.065),.08,.39)
polymer=mat('Ceramic',(.74,.69,.56),.02,.36)
green=mat('Green indicator',(.011,.36,.072),.14,.18)
amber=mat('Amber indicator',(.89,.30,.008),.12,.18)
red=mat('Insulated lead',(.26,.009,.006),.08,.43)
letter=mat('Etched',(.42,.46,.45),.25,.44)
buckets={}
layer='Components'
def emit(m,verts,faces):
    vs,fs=buckets.setdefault((layer,m),([],[]))
    idx=len(vs)
    vs.extend(verts)
    fs.extend([tuple(i+idx for i in f) for f in faces])
@lru_cache(None)
def cube(w,h,d,r):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1)
    for p in bm.verts:
        p.co.x*=w
        p.co.y*=h
        p.co.z*=d
    if r:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(w*.46,h*.46,d*.46,r),
            segments=4 if r>.08 else 2,affect='EDGES',profile=.5)
    bm.verts.index_update()
    a=([tuple(p.co) for p in bm.verts], [tuple(p.index for p in f.verts) for f in bm.faces])
    bm.free()
    return a
def box(m,x,y,z,w,h,d,r=.025,rot=0,tilt=0):
    vs,fs=cube(w,h,d,r)
    tf=Matrix.Translation((x,y,z)) @ Matrix.Rotation(rot,4,'Z') @ Matrix.Rotation(tilt,4,'X')
    emit(m,[tuple(tf@Vector(p)) for p in vs],fs)
def loft(m,rows,closed=False,caps=False):
    n=len(rows[0])
    faces=[]
    for k in range(len(rows)-1+int(closed)):
        for i in range(n):
            j=(i+1)%n
            a=k*n
            b=(k+1)%len(rows)*n
            faces.append((a+i,a+j,b+j,b+i))
    if caps:
        faces.extend([tuple(reversed(range(n))),tuple(range((len(rows)-1)*n,len(rows)*n))])
    emit(m,sum(rows,[]),faces)
def ring(m,x,y,profile,n=36,phase=0,closed=True,caps=False):
    rows=[]
    for r,z,*form in profile:
        pts=[]
        for i in range(n):
            a=2*pi*i/n
            radius=r if not form else r*cos(pi/6)/cos((a%(pi/3))-pi/6)
            pts.append((x+radius*cos(a+phase),y+radius*sin(a+phase),z))
        rows.append(pts)
    loft(m,rows,closed,caps)
def disc(m,x,y,z,r,h,n=32):
    ring(m,x,y,[(r,z),(r,z+h)],n,closed=False,caps=True)

def usbc(x,y,z,angle):
    def point(u,b,t):
        return (x+u*cos(angle)+b*sin(angle),y+u*sin(angle)-b*cos(angle),z+t)
    def block(m,u,b,t,w,d,h,r=.035):
        box(m,*point(u,b,t),w,d,h,r,angle)
    def capsule(m,profile):
        rows=[]
        for r,b in profile:
            rows.append([point(s*(2.82+r*cos(i*pi/32)),b,s*r*sin(i*pi/32))
                         for s in (1,-1) for i in range(-16,17)])
        loft(m,rows,True)
    capsule(steel,[(1.595,.20),(1.595,6.78),(1.548,6.85),(1.431,6.85),(1.4,6.8),(1.4,.2)])
    capsule(lip,[(1.595,.22),(1.602,.10),(1.584,.04),(1.546,0),(1.48,0),(1.434,.049),(1.40,.129),(1.40,.22)])
    block(black,0,6.2,0,8.28,1.68,2.8,.41)
    block(black,0,3.66,0,6.69,4.83,.59,.155)
    block(zinc,0,3.87,0,6.87,4.1,.198,.07)
    for sign in (-1,1):
        for j in range(12):
            b=1.48 if j in (0,3,8,11) else 1.78
            block(contacts,(j-5.5)*.5,(b+5.65)/2,sign*.299,.238,5.65-b,.03,.012)
        for j in range(8):
            block(solder,sign*(.25+j*.5),6.995,-1.465,.225,.65,.18,.03)
        block(oxide,sign*2.02,2.57,1.595,.727,2.19,.014,.007)
        block(zinc,sign*2.02,2.40,1.612,.526,1.95,.032,.015)
        block(lip,sign*2.02,3.32,1.637,.47,.18,.055,.018)
        for b in (1.48,5.71):
            block(steel,sign*4.13,b,-1.13,.36,.82,.88,.03)
    block(zinc,0,5.3,1.60,3.42,.06,.013,.005)
# All paths are in carrier millimetres, x right, y toward the HDMI edge.
import random
rng=random.Random(3588)
navy=mat('Graphite polymer',(.034,.051,.068),.19,.38)
tray=mat('Polymer lower',(.013,.021,.033),.22,.42)
slate=mat('Black solder resist',(.009,.022,.025),.19,.37)
module=mat('Module lacquer',(.006,.066,.051),.11,.39)
blue=mat('SS insulator',(.007,.133,.56),.05,.36)
white=mat('Silk',(.78,.81,.76),.07,.53)
jade=mat('Jade ink',(.035,.63,.46),.24,.33)
sand=mat('MLCC',(.45,.285,.147),.09,.45)
alu=mat('Extruded aluminium',(.24,.27,.31),.85,.33)
io=mat('PA66',(.015,.017,.024),.04,.42)
ink=mat('Pad print',(.02,.024,.028),.12,.54)
font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
def mark(s,x,y,z,size,material=white,face='top',ang=0):
    cu=bpy.data.curves.new('Type','FONT')
    cu.body=s;cu.font=font;cu.align_x='CENTER';cu.align_y='CENTER';cu.size=size
    cu.resolution_u=3
    ob=bpy.data.objects.new('Ink',cu)
    scene.collection.objects.link(ob)
    mesh=ob.to_mesh()
    tf=Matrix.Translation((x,y,z))@Matrix.Rotation(ang,4,'Z')@Matrix.Rotation({'top':0,'front':pi/2,'rear':-pi/2,'bottom':pi}[face],4,'X')
    if face=='rear':tf=tf@Matrix.Rotation(pi,4,'Z')
    emit(material,[tuple(tf@p.co) for p in mesh.vertices],[tuple(f.vertices) for f in mesh.polygons])
    ob.to_mesh_clear();bpy.data.objects.remove(ob,do_unlink=True);bpy.data.curves.remove(cu)
def screw(x,y,z,r=2.35,side=1):
    profile=[(.0,.21),(.34,.21,6),(.34,.46,6),(.39,.49,6),(.73,.49),(.95,.34),(1,.23),(1,0),(.01,0)]
    ring(oxide,x,y,[(max(.004,r*rad),z+side*r*h,*kind) for rad,h,*kind in profile],48,pi/12)
    ring(zinc,x,y,[(r*.85,z+side*.04),(r*1.06,z+side*.07),(r*1.09,z+side*.025),(r*1.05,z)],48)
def solderpad(x,y,z):
    ring(solder,x,y,[(.32,z),(.80,z),(.68,z+.13),(.43,z+.25),(.35,z+.44)],16)
def chip(x,y,z,w,d,h,s='',face=1):
    box(carbon,x,y,z+face*h*.55,w,d,h*.91,.11)
    if s:mark(s,x,y,z+face*(h*1.005+.025),min(1.85,1.7*w/len(s)),letter,'top' if face==1 else 'bottom')
    disc(letter,x-w*.36,y+d*.34,z+face*(h*1.005+.01),min(.27,w*.045),.012,16)
    if w<10:
        for sign in (1,-1):
            for i in range(int(w/.62)):
                box(solder,x+(i-(int(w/.62)-1)/2)*.58,y+sign*(d/2+.06),z+.18,.29,.57,.29,.055)
def rc(x,y,z,rot=False,m=sand,scale=1):
    w,h=(1.41,.78) if not rot else (.78,1.41)
    box(m,x,y,z+.29*scale,w*scale,h*scale,.48*scale,.06)
    for s in (-.68,.68):
        box(solder,x+(0 if rot else s*scale),y+(s*scale if rot else 0),z+.27*scale,(.34 if not rot else .81)*scale,(.81 if not rot else .34)*scale,.54*scale,.06)
def boardart(x,y,w,d,z,num):
    for _ in range(num):
        a,b=x+rng.uniform(-w*.5,w*.5),y+rng.uniform(-d*.5,d*.5)
        ring(mask,a,b,[(.095,z),(.19,z),(.19,z+.009),(.095,z+.009)],10)
        disc(oxide,a,b,z,.08,.011,10)
    for i in range(12):
        X=x-w*.47+i*.37;Y=y-d*.32+i*.18
        box(mask,X,Y,z+.005,.15,d*.24,.009,0)
        box(mask,X+2.5,Y+d*.12+2.5,z+.005,.15,7.12,.009,0,-pi/4)

# Keep exact shell cutouts, vent profiles, fastening holes and fin geometry from the STEP export.
bpy.ops.import_scene.gltf(filepath=str(out.parent/'Full/Quantz-C1.glb'))
for ob in list(scene.objects):
    if ob.type!='MESH':continue
    name=ob.name
    group,material={'Lid':('Cover',navy),'Hatch':('Hatch',navy),'Tray':('Tray',tray),
                    'Aluminium':('Cooler',alu),'Fan':('Cooler',black),'PCB':('Board',slate)}.get(name,('Board',contacts if name.startswith('Pin') else None))
    if material:
        layer=group
        transform=ob.matrix_world.copy()
        bm=bmesh.new();bm.from_mesh(ob.data)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00004)
        bm.verts.index_update()
        emit(material,[tuple(transform@v.co) for v in bm.verts],[tuple(v.index for v in f.verts) for f in bm.faces])
        if name=='Lid':
            for face in bm.faces:
                pts=[transform@v.co for v in face.verts]
                if all(2<p.x<36 and 38<p.y<55 and abs(p.z-31.55)<.012 for p in pts):
                    emit(white if pts[0].y>46 else jade,[(p.x,p.y,31.963) for p in pts],[tuple(range(len(pts)))])
        bm.free()
    bpy.data.objects.remove(ob,do_unlink=True)
for ob in list(scene.objects):bpy.data.objects.remove(ob,do_unlink=True)

layer='Board'
boardart(57,48,110,91,.005,400)
# Stamped dual-height type A connectors. Both sockets have folded seams and sprung fingers.
for x,insert in [(18,blue),(41,black)]:
    box(io,x,10.85,8,14.58,7.15,15.86,.3)
    for sign in (-1,1):
        box(steel,x+7.32*sign,6,8,.36,17,15.78,.13)
        box(lip,x+7.03*sign,-2.28,8,.68,.42,15.6,.16)
        for yy in (1,11.8):
            box(steel,x+sign*7.04,yy,-.92,.36,1.4,2.92,.08)
            solderpad(x+sign*7.04,yy,-2.23)
    for z in (.23,8,15.77):
        box(steel,x,6,z,14.76,17,.43,.16)
        box(lip,x,-2.28,z,14.46,.43,.44,.12)
    for z in (4.13,11.87):
        box(black,x,6.9,z,13.83,1,7,.2)
        box(insert,x,2.64,z+1.46,11.74,8.62,1.88,.18)
        for u in (-3.5,-1,1,3.5):
            box(contacts,x+u,2.2,z+.47,.93,6.5,.139,.045)
        if insert==blue:
            for i in range(5):box(contacts,x+(i-2)*2,1.45,z+2.42,.54,5,.085,.037)
        for u in (-3.18,3.18):
            box(zinc,x+u,1.19,z-3.12,1.94,5.63,.225,.09,tilt=.115)
            box(lip,x+u,-2.12,z-3.39,2.08,.32,.06,.027)
        for sign in (-1,1):
            box(zinc,x,1,z+sign*3.21,13.75,6.9,.32,.12)
            box(lip,x,-2.26,z+sign*3.33,13.68,.42,.35,.15)
            box(steel,x+sign*6.63,1.55,z,.29,7.9,6.6,.12)
    for u in (-3.22,3.22):
        box(oxide,x+u,2.14,16.003,2.26,5.2,.022,.008)
        box(zinc,x+u,2.4,16.018,1.82,4.59,.08,.028)
        box(lip,x+u,.43,16.08,1.51,.64,.126,.05)
    for yy in (8.9,11.8): box(zinc,x,yy,16.01,12,.13,.045,.017)
    for row in range(2):
        for i in range(4):solderpad(x+(i-1.5)*2.54,10.3+row*2.54,-2.27)
usbc(62,-2.5,1.72,pi)
usbc(16,98.5,1.72,0)
# SD holder.
box(black,84,11,.95,14.8,6,1.9,.18)
for side in (-1,1):box(steel,84+side*7.19,6,.98,.51,16,1.95,.08)
box(zinc,84,6,1.87,14.74,16,.26,.12)
box(oxide,84,6,.15,14.22,16,.21,.1)
for i in range(8):box(contacts,79.9+i*1.1,6,.44,.57,6,.19,.08,tilt=.06)
for x in (79.5,88.5):
    box(black,x,5,2.01,1.6,6,.027,.01)
    box(steel,x,5.25,2.03,1.22,5.32,.078,.026)
# HDMI trapezoid and keyed tongue, 10 upper and 9 lower conductors.
for x in (38,63):
    poly=[(-7.42,3.32),(-7.42,-1),(-5.20,-3.32),(5.20,-3.32),(7.42,-1),(7.42,3.32)]
    for m,start,end,outer,inner in [(steel,83.57,98.09,1,.939),(lip,98.04,98.5,1,.917)]:
        loft(m,[[(x+a*s,y,3.4+b*s) for a,b in poly] for y,s in ((start,outer),(end,outer),(end,inner),(start,inner))],True)
    box(black,x,86.6,3.51,13.43,5.8,5.44,.65)
    box(black,x,92.97,3.71,11.23,7.64,1.46,.24)
    for n,offset in [(10,.736),(9,-.736)]:
        for i in range(n):box(contacts,x+(i-(n-1)/2),94.3,3.71+offset,.41,4.85,.077,.024)
    for u in (-4,4):
        box(oxide,x+u,94.19,6.74,1.54,4.97,.06,.023)
        box(zinc,x+u,93.97,6.79,1.22,4.36,.1,.041)
# Shielded 8P8C jack. Latch recess and link windows.
x=91
box(black,x,81,7,16.8,6.85,13.7,.31)
box(steel,x,88,13.8,16.74,21,.38,.14)
box(zinc,x,88,.23,16.71,21,.38,.1)
for s in (-1,1):
    box(steel,x+s*8.32,88,7,.35,21,13.84,.16)
    box(io,x+s*7.14,91.32,7,2,14,13.26,.2)
    box(black,x+s*4.69,91.35,2,3.84,14,3.6,.17)
    box(zinc,x+s*5.84,98.29,2.12,4.65,.32,3.1,.055)
    box(carbon,x+s*5.84,98.45,2.1,3.3,.071,2.11,.027)
    box(green if s>0 else amber,x+s*5.84,98.49,2.1,2.57,.051,1.62,.02)
    box(zinc,x+s*7.11,98.36,8.45,1.76,.25,10.47,.061)
    box(zinc,x+s*4.46,88,14.02,1.72,7.48,.073,.035)
box(black,x,91.2,12.55,13,14.4,2.15,.19)
box(steel,x,98.33,12.95,14,.29,1.86,.1)
for i in range(8):
    box(contacts,x+(i-3.5)*1.016,90.42,10.2,.43,11.85,.26,.1,tilt=.239)
    box(contacts,x+(i-3.5)*1.016,96.22,11.55,.42,.5,.27,.12)
# Compute module, BGA substrate, DRAM packages, switchers, castellations and test pads.
for x in (32,86):
    for y in (32,62):
        box(io,x,y,2.5,4,22,5,.34)
        for i in range(49):box(contacts,x, y-9.6+i*.4,2.47,4.12,.21,.42,.08)
box(module,59,47,5.8,65,55,1.6,.37)
boardart(59,47,64,54,6.605,208)
box(mask,59,47,6.91,23,23,.56,.21)
box(carbon,59,47,7.88,22.65,22.65,1.45,.28)
box(oxide,59,47,8.75,20,20,.50,.21)
mark('Rockchip',59,49.35,9.013,3.05,letter)
mark('RK3588',59,46.48,9.013,2.14,letter)
mark('ARM    •    8C',59,42.57,9.013,1.26,letter)
disc(zinc,50.75,55.23,9.01,.326,.012)
for y in (36,56):
    chip(37.85,y,6.61,13.65,16.5,1.22,'LPDDR4X')
    mark('32G   /   x32',37.8,y-2.2,7.88,1.03,letter)
chip(81.58,31.13,6.61,13,11.5,1.36,'eMMC   64G')
chip(80.13,59.35,6.61,8.2,8.2,1.31,'RK806')
chip(64.63,65.88,6.61,7.89,7.78,1.16,'RTL8125')
chip(53.18,66.5,6.61,6.1,5.8,1.15,'RTC')
for i in range(4):
    for j in range(2):
        x,y=74.55+i*4.09,42.1+j*5.5
        box(oxide,x,y,7.71,3.77,4.09,2.16,.23)
        mark('1R0',x,y,8.82,1.1,letter)
        for s in (-1,1):box(zinc,x+s*1.87,y,7.12,.26,3.42,.73,.07)
for x,y,n,dx,dy in [(33,24.7,27,1.49,0),(33,26.2,26,1.49,0),(34,67.34,10,1.38,0),(33,69.62,10,1.49,0),(46,30,22,0,1.39),(72,32,21,0,1.39),(73,67.89,10,1.54,0),(72,70.28,10,1.6,0),(86,53,8,0,1.48),(88,52,9,0,1.54),(71,63,6,0,1.31)]:
    for i in range(n):rc(x+i*dx,y+i*dy,6.63,dx!=0,rng.choice((black,sand,sand)),.78)
for x in (29,89):
    for y in (22,72):
        disc(contacts,x,y,6.6,1.44,.026)
        screw(x,y,6.64,1.31)
mark('CM3588    •    8 GB',54,21.95,6.64,1.74)
for x in [104.73,107.27]:
    for i in range(20):
        y=23.87+i*2.54
        box(black,x,y,4.62,2.49,2.52,9.22,.26)
        box(contacts,x,y,9.6,.63,.63,1.07,.044)
        disc(contacts,x,y,9.15,.76,.12,16)
        solderpad(x,y,-2.1)
        box(contacts,x,y,-2.35,.59,.59,1.4,.04)
        mark(str(39-2*i+int(x>105)),x+(-2.2 if x<105 else 2.2),y,.04,1.08)
for i,y in enumerate((20,37,50,63)):
    box(zinc,112.35,y,2.6,3,5,5.18,.34)
    box(jade if not i else black,114.41,y,3.4,.81,2.26,2.28,.33)
# Backup cell and RP2040 subassembly.
disc(oxide,99,15,0,6.96,1.37,64)
ring(steel,99,15,[(5.49,1.33),(6.01,1.6),(6.06,4.34),(5.9,4.62),(5.6,4.67)],72,closed=False,caps=True)
disc(zinc,99,15,4.68,5.32,.045,64)
mark('CR1220',99,16.5,4.76,1.59,ink)
mark('+  3V',99,13.9,4.76,1.51,ink)
box(steel,99,11,4.94,2.7,6.12,.28,.14)
box(slate,13,42,4.7,17.83,21.84,1.41,.42)
chip(13,43.8,5.4,7,7,1.11,'RP2040')
usbc(13,30.94,6.98,pi)
for x in (5.48,20.52):
    box(io,x,42,2,2.66,17.83,4,.31)
    for i in range(7):
        y=34.38+i*2.54
        box(contacts,x,y,5.4,1.97,1.71,.081,.04)
        solderpad(x,y,5.43)
        box(contacts,x,y,5.91,.64,.64,.85,.045)
for x in (10,16):
    box(steel,x,50,5.98,3.4,2.65,1,.13)
    disc(io,x,50,6.5,.85,.57)
for x,y,w,d,tag in [(15,68,6,5,'5V'),(97,58,5,5,'3V3'),(28,17,5.25,3.25,'2514'),(17,81,4,4,'4500'),(45,79,5,4,'CLK'),(31,79,6,4,'128JW'),(12,23,4.5,4.5,'INA226'),(64,15,5,4,'302B')]:chip(x,y,.03,w,d,1.14,tag)
for x,y in [(14,60.1),(97,48.9)]:
    box(carbon,x,y,1.84,7.4,7.4,3.67,.53)
    mark('2R2',x,y,3.69,2.25,letter)
    for sign in (1,-1):box(zinc,x+3.71*sign,y,.69,.64,6,1.2,.11)
for x,y,n,dx,dy in [(6.58,56,10,0,2.35),(22,56,10,0,2),(93,45,10,0,1.99),(101.2,46,9,0,2.11),(18,17,9,0,1.56),(20.5,17,9,0,1.56),(33,16,18,1.6,0),(52,80,12,1.62,0),(52,78,12,1.62,0),(23,78,5,0,2.25),(75,78,7,0,2.24),(12,74,7,1.96,0)]:
    for i in range(n):rc(x+i*dx,y+i*dy,.01,dx!=0,rng.choice([carbon,sand,sand]),.84)
for x,y in [(32,17),(40,80),(23,67),(96,69),(96,72),(21,57),(94,33),(95,24)]:
    disc(contacts,x,y,.01,.667,.027)
mark('QUANTZ   C1',59,12,.067,2.43,white)
mark('REV A',74,12,.058,1.45,jade)
mark('RP2040',13,28,.049,1.61)
for x in (5,109):
    for y in (5,91):
        ring(contacts,x,y,[(1.66,.006),(2.91,.006),(2.88,.043),(1.66,.043)],56)
        ring(contacts,x,y,[(1.66,-1.64),(2.91,-1.64),(2.88,-1.605),(1.66,-1.605)],56)
# Underside assembly and retention screws. Storage is visible through the service hatch.
for x,y,w,z,colour in [(55,42,80,-4.12,slate),(74,74,30,-3.9,module)]:
    box(colour,x,y,z,w,22,.85,.38)
    box(black,x-w/2-1.46,y,-3.56,5.28,22.77,3.87,.45)
    for i in range(32):box(contacts,x-w/2+1.36,y-9.6+i*.6,z-.44,1.53,.28,.052,.018)
    disc(nut,x+w/2-.8,y,z,1.82,-1.61-z)
    screw(x+w/2-.8,y,z-.48,2.23,-1)
for x in (27,45,63,81):
    box(carbon,x,42,-5.55,14.6,17.41,2.04,.23)
    mark('NVMe' if x==27 else 'NAND',x,42,-6.601,1.93,letter,'bottom')
box(zinc,74,74,-5.22,20.91,18.2,1.77,.47)
box(white,74,74,-6.12,19.85,16.67,.063,.02)
mark('AX210',74,70.3,-6.17,2.93,ink,'bottom')
mark('Wi-Fi 6E   /   BT',74,73,-6.17,1.27,ink,'bottom')
for i in range(38):box(ink,66.9+i*.385,77,-6.18,rng.choice([.1,.21,.26]),2.56,.02,0)
mark('QUANTZ   /   C1     +     M.2  2280',57,20,-1.649,2.48,white,'bottom')
mark('PCIe    3.0    ×4',55,58,-1.63,1.94,white,'bottom')
# High profile stacking insulator around the GPIO posts.
for i in range(20):
    box(io,106,23.87+2.54*i,20.51,5.1,2.5,20.47,.28)
for x,y in [(30,84),(52,92),(75,90),(100,79),(21,31),(20,26),(100,39),(85,17),(52,7),(73,5),(30,5),(6,8)]:
    for k in range(4):
        rc(x,y+1.08*k,.02,False,black if k==0 else sand,.69)
# Actual curved fan vanes and a central motor
layer='Cooler'
disc(carbon,59,47,20.21,7.62,8.47,64)
disc(oxide,59,47,28.68,6.73,.19,64)
mark('Q',59,47,28.91,7.2,jade)
for j in range(9):
    rows=[]
    for i in range(15):
        t=i/14
        r=7.36+t*10.71
        row=[]
        for a,d in [(-.24,-.23),(.24,-.23),(.24,.23),(-.24,.23)]:
            th=j*2*pi/9+t*t*.49+a
            row.append((59+r*cos(th),47+r*sin(th),24.34+11*a+d))
        rows.append(row)
    loft(io,rows,caps=True)
for i in range(4):
    angle=pi/4+pi*i/2
    box(black,59+cos(angle)*12,47+sin(angle)*12,20,15.31,2.2,.84,.2,angle)
layer='Caps'
for x in (43,75):
    for y in (31,63):screw(x,y,32,2.74)
layer='Hatch'
for x in (8.6,101.4):
    for y in (27,57):screw(x,y,-12,1.78,-1)
layer='Tray'
for x in (5,109):
    for y in (5,91):screw(x,y,-12,2.95,-1)
mark('QUANTZ   C1   /   NVMe',55,17,-12.02,2.14,letter,'bottom')
layer='Cover'
# Ink fill follows the original engraved CAD glyphs.
# Pad-print the signature facet above the filled lettering.
for facet in [[(13,61),(15,64),(18.8,61)],[(15.7,64),(22.3,64),(19,61.4)],[(19.2,61),(23,64),(25,61)],[(13.2,60.55),(18.2,60.55),(18.85,55.7)],[(18.6,60.55),(19.4,60.55),(19,55.7)],[(19.8,60.55),(24.8,60.55),(19.15,55.7)]]:
    emit(jade,[(a,b,32.027) for a,b in facet],[(0,1,2)])
for x,txt in [(18,'SS   5G'),(41,'USB  2'),(62,'USB-C'),(84,'microSD')]:
    mark(txt,x,-3.025,18.22,1.96,white,'front')
for x,txt in [(16,'PD  IN'),(38,'HDMI  0'),(63,'HDMI  1'),(91,'2.5 GbE')]:
    mark(txt,x,99.022,17.51,2.29,jade if x==16 else white,'rear')
for y,s in [(20,'POWER'),(37,'RESET'),(50,'MASK'),(63,'REC')]:
    mark(s,117.025,y,9.32,2.01,white,'front',pi/2)
mark('GPIO    /    40',105.9,80.09,32.022,1.81,letter)
mark('01',99.03,72.09,32.024,1.62,jade)
for i in range(20):box(letter,99.68,23.87+2.54*i,32.015,1.33 if i%5==0 else .78,.103,.025,.01)
# Combine by material to keep draw calls low on handheld devices.
for (kind,material),(verts,faces) in buckets.items():
    mesh=bpy.data.meshes.new(material.name)
    mesh.from_pydata(verts,[],faces)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    for face in bm.faces:
        face.smooth=True
    for edge in bm.edges:
        if edge.calc_face_angle(0)>.84:edge.smooth=False
    bm.to_mesh(mesh)
    bm.free()
    obj=bpy.data.objects.new(kind+'_'+material.name.replace(' ','_'),mesh)
    scene.collection.objects.link(obj)
    mesh.materials.append(material)
    obj.scale=(.001,)*3
    mod=obj.modifiers.new('Machined normals','WEIGHTED_NORMAL')
    mod.keep_sharp=True
    mod.weight=45
bpy.ops.export_scene.gltf(filepath=str(out/'C1-detail.glb'),export_format='GLB',export_apply=True,export_cameras=False)
