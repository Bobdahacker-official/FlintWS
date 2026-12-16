"""Create a presentation-only detail layer for the Rev F assembly. All inputs in mm."""
import bpy, bmesh, math, os, json
from math import sin, cos, pi, radians
from mathutils import Vector, Matrix
from pathlib import Path
from functools import lru_cache

out=Path(__file__).resolve().parent
src=Path(os.getenv('M1_SOURCE',out.parent/'Quantz_M1')).resolve()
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
parts=json.loads((src/'parts.json').read_text())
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

# Machined cap heads with a recessed hex socket, retaining nuts and threaded shanks.
for i,(x,y) in enumerate((p['x'],-p['y']) for k,p in parts.items() if k.startswith('MH')):
    layer='Caps'
    phase=i*.41
    ring(oxide,x,y,[(.93,16.8),(1.77,16.8),(1.89,16.89),(1.91,17.04),
        (1.91,18.15),(1.88,18.27),(1.81,18.39),(1.64,18.48),(1.34,18.5),
        (1.02,18.5,6),(.903,18.404,6),(.899,17.49,6),(.80,17.44,6),(.3,17.44)],72,phase)
    disc(black,x,y,17.436,.82,.01)
    ring(nut,x,y,[(1.59,18.48),(1.615,18.485),(1.626,18.477)],72)
    disc(oxide,x,y,-8.14,.86,25,36)
    for j in range(62):
        z=-8.14+.4*j
        ring(oxide,x,y,[(.845,z),(.979,z+.12),(.979,z+.17),(.845,z+.32)],18)
    layer='Inserts'
    ring(nut,x,y,[(1.09,-8.53),(1.83,-8.53),(2.27,-8.35,6),(2.27,-7,6),
                     (1.90,-6.82),(1.06,-6.82),(.99,-6.95),(.99,-8.36)],48)
    ring(zinc,x,y,[(1.12,-8.53),(1.16,-8.538),(1.17,-8.528)],36)

layer='Components'
# Deep-drawn USB shells with rolled mouth, insulator, two rows of contacts and springs.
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
usbc(48,.31,1.648,0)
usbc(64.5,.31,1.648,0)
usbc(-.97,-60,6.298,pi/2)

# Radio daughterboard and shield. Relief, switch plungers and miniature coax socket.
box(mask,10.5,-60,4.095,21,17.8,1.2,.26)
for side in (-1,1):
    for i in range(7):
        x=10.5+(i-3)*2.54
        y=-60+side*7.62
        box(black,x,y,2.176,2.52,2.48,2.66,.21)
        box(contacts,x,y,1.855,.64,.64,7.32,.058)
        box(contacts,x,y+side*.275,4.703,1.69,2.05,.04,.018)
        ring(solder,x,y,[(.815,4.719),(.734,4.774),(.58,4.86),(.46,4.991),(.394,5.20),(.33,5.28)],24,closed=False,caps=True)
    box(zinc,5.33,-60+side*5.56,5.09,3.47,1.72,.74,.13)
    box(black,5.33,-60+side*5.56,5.495,2.43,1.21,.185,.071)
    disc(carbon,5.33,-60+side*5.56,5.56,.50,.27)
    for x in (4.05,6.60):
        disc(steel,x,-60+side*5.56,5.45,.15,.033,16)
box(zinc,13.5,-60,5.48,10.46,11.52,1.6,.19)
box(steel,13.5,-60,6.335,10.56,11.63,.50,.198)
for side in (-1,1):
    for j in range(4):
        box(zinc,13.5+side*5.255,-64.10+2.65*j,5.68,.10,1.1,.46,.04)
disc(polymer,19.86,-60,4.70,1,.27)
ring(contacts,19.86,-60,[(.96,4.94),(.96,5.64),(.91,5.70),(.73,5.70),(.72,4.94)],44)
disc(contacts,19.86,-60,4.965,.195,.65)
for x in (1.42,2.68,7.65,19.72):
    for y in (-54.6,-65.4):
        box(zinc,x,y,4.852,.65,1.21,.28,.046)
        box(carbon,x,y,4.976,.66,.68,.183,.029)
# Insulated manual supply jumper from TP12 to underside, representative wire dressing.
def cable(points,radius,m):
    curve=bpy.data.curves.new('Lead','CURVE')
    curve.dimensions='3D'
    curve.bevel_depth=radius*.001
    curve.bevel_resolution=4
    curve.resolution_u=16
    sp=curve.splines.new('BEZIER')
    sp.bezier_points.add(len(points)-1)
    for node,pt in zip(sp.bezier_points,points):
        node.co=Vector(pt)*.001
        node.handle_left_type=node.handle_right_type='AUTO'
    obj=bpy.data.objects.new('SupplyLead',curve)
    scene.collection.objects.link(obj)
    obj.data.materials.append(m)
    return obj
wire=cable([(30,-49,.48),(29.82,-49.55,1.95),(29.53,-52,3.21),
            (27.8,-56.6,3.33),(23,-59.43,2.58),(17,-60.2,2.2),(11.5,-60.5,3)],.49,red)
ring(solder,30,-49,[(.905,.028),(.87,.25),(.61,.571),(.47,.75)],32,closed=False,caps=True)

# Folded Ethernet shield and a stepped latch cavity. Contacts slope toward the insertion face.
box(steel,82,-9.01,13.321,16.04,21.48,.318,.12)
box(steel,82,-9.01,.192,16.04,21.48,.335,.12)
box(black,82,-14.46,6.70,15.62,10.47,12.98,.15)
box(carbon,82,-3.91,1.11,15.69,10.84,1.55,.086)
box(black,82,-3.96,12.64,15.62,11.03,1.04,.075)
for sign in (-1,1):
    box(steel,82+sign*7.858,-9,6.79,.30,21.5,13.39,.125)
    box(black,82+sign*6.954,-3.918,6.50,1.64,10.96,12.46,.114)
    box(black,82+sign*4.81,-3.884,10.969,4.74,10.98,3.73,.083)
    box(carbon,82+sign*3.6,-3.843,11.9,2.5,10.91,1.50,.08)
    box(zinc,82+sign*6.08,-2.75,5.297,.11,5.55,2.4,.049)
    box(green if sign<0 else amber,82+sign*5.59,1.455,11.104,2.23,.529,1.624,.212)
    box(lip,82+sign*5.59,1.725,11.55,1.92,.015,.12,.007)
    for k in (2.5,5.4):
        box(oxide,82+sign*k,-12.096,13.488,.78,5.62,.016,.007)
        box(zinc,82+sign*k,-12.31,13.501,.62,5.24,.028,.012)
    for b in (-16,-8.72,-4):
        box(oxide,82+sign*8.015,b,8.36,.02,1.024,4.39,.009)
        box(zinc,82+sign*8.022,b,8.6,.028,.82,3.84,.013)
for j in range(8):
    x=82+(j-3.5)*1.02
    box(black,x,-4.95,1.98,.72,8.1,.34,.075)
    box(contacts,x,-5.32,3.29,.44,8.51,.234,.083,tilt=-.298)
    box(contacts,x,-1.24,2.04,.44,.52,.32,.108)
for x in (78.85,85.15):
    box(lip,x,.19,1.89,1.199,2.74,.182,.06,tilt=.12)

# Charger and its exposed lead bottoms.
box(carbon,24,-7,.502,3,3,.905,.063)
disc(oxide,22.985,-6,.957,.148,.008)
for side in (-1,1):
    for j in (-.75,-.25,.25,.75):
        box(solder,24+side*1.466,-7+j,.09,.44,.239,.185,.036)
        box(solder,24+j,-7+side*1.466,.09,.239,.44,.185,.036)
# Visible solder menisci at the through-hole strips and field terminals.
points=[(x,-22-2.54*k) for k in range(24) for x in (36.02,96.98)]
points += [(10.5+j*2.54,y) for j in range(-3,4) for y in (-52.38,-67.62)]
points += [(x+2.54*j,-91.65) for j in range(3) for x in (61.46,72.46,83.46)]
points += [(8,-46),(10,-46)]
for x,y in points:
    ring(solder,x,y,[(.82,-1.63),(.77,-1.69),(.625,-1.79),(.487,-1.95),(.405,-2.19),(.305,-2.26)],18,closed=False,caps=True)
for x in (36.02,96.98):
    for j in range(24):
        box(contacts,x,-22-j*2.54,8.395,.625,.625,.27,.091)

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
bpy.context.view_layer.objects.active=wire
wire.select_set(True)
bpy.ops.object.convert(target='MESH')
bpy.ops.export_scene.gltf(filepath=str(out/'details.glb'),export_format='GLB',export_apply=True,export_cameras=False)
