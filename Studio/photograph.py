"""Render the three configurations from the same Rev F model. Run with Blender 4.3."""
from pathlib import Path
from mathutils import Vector
import bpy,math,os
root=Path(__file__).resolve().parent
src=Path(os.getenv('M1_SOURCE',root.parent/'Quantz_M1')).resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src/'Full/Quantz-M1-Rev-F.glb'))
# Substitute only display parts. All structural CAD remains in the source file.
for key in ['J1','J2','J3','A1','Fasteners']:
 group=bpy.data.objects[key]
 for child in list(group.children_recursive):
  bpy.data.objects.remove(child,do_unlink=True)
 if key!='Fasteners':bpy.data.objects.remove(group,do_unlink=True)
before=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(root/'details.glb'))
for item in set(bpy.data.objects)-before:
 parent='Fasteners' if item.name.startswith(('Caps','Inserts')) else 'Board'
 item.parent=bpy.data.objects[parent]
 if parent=='Board':item.location.z+=.0016
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=int(os.getenv('SAMPLES',32))
scene.cycles.max_bounces=5
scene.cycles.use_denoising=False
scene.cycles.use_adaptive_sampling=True
scene.cycles.adaptive_threshold=.035
scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
scene.view_settings.exposure=-.56
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('Studio')
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes['Background']
bg.inputs[0].default_value=(.77,.87,1,1)
bg.inputs[1].default_value=.32
def tune(mat,rough,metal,c=None):
 n=mat.node_tree.nodes.get('Principled BSDF')
 if c:n.inputs['Base Color'].default_value=(*c,1)
 n.inputs['Metallic'].default_value=metal
 n.inputs['Roughness'].default_value=rough
 return n
def make(name,c,r=.49,m=0):
 mat=bpy.data.materials.new(name)
 mat.use_nodes=True
 tune(mat,r,m,c)
 return mat
for m in list(bpy.data.materials):
 if not m.use_nodes:continue
 if m.name.startswith('mat_'):
  i=int(m.name.split('_')[1])
  if i in (2,0,5,11,17,19,20,21,22,24,26,29):tune(m,.27,.76)
  elif i in (7,15,6,9):tune(m,.27,.68)
  elif i in (8,18,25,28,16,23,3):tune(m,.51,.06,(.016,.019,.023))
  else:tune(m,.48,.05)
 elif m.name in ('Ink','Graphite'):
  n=tune(m,.44,.16)
  nodes=m.node_tree.nodes
  noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=400
  bump=nodes.new('ShaderNodeBump');bump.inputs['Distance'].default_value=.000023;bump.inputs['Strength'].default_value=.27
  m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height'])
  m.node_tree.links.new(bump.outputs['Normal'],n.inputs['Normal'])
 elif m.name=='Jade':tune(m,.30,.32,(.012,.67,.45))
def mm(x,y,z):return Vector((x,-y,z))*.001
board=bpy.data.objects['Board']
lid=bpy.data.objects['Cover']
base=bpy.data.objects['Base']
bolts=bpy.data.objects['Fasteners']
surface=max((o for o in board.children_recursive if o.type=='MESH'),key=lambda x:max(x.dimensions))
mesh=surface.data
uv=mesh.uv_layers.new(name='Artwork')
for side in ('top','bottom'):
 mat=make(side,(.12,.11,.1),.38,.26)
 tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
 tex.image=bpy.data.images.load(str(src/'docs'/(side+'.png')))
 mat.node_tree.links.new(tex.outputs['Color'],mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
 mesh.materials.append(mat)
for face in mesh.polygons:
 if abs(face.normal.z)<.98:continue
 front=face.normal.z>0
 face.material_index=len(mesh.materials)-(2 if front else 1)
 for i in face.loop_indices:
  x,y,z=mesh.vertices[mesh.loops[i].vertex_index].co
  uv.data[i].uv=(x/.099 if front else 1-x/.099,1+y/.096)
def texture(m,amount,scale,dist):
 nodes=m.node_tree.nodes
 node=nodes['Principled BSDF']
 noise=nodes.new('ShaderNodeTexNoise')
 noise.inputs['Scale'].default_value=scale
 noise.inputs['Detail'].default_value=2.6
 bump=nodes.new('ShaderNodeBump')
 bump.inputs['Distance'].default_value=dist
 bump.inputs['Strength'].default_value=amount
 m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height'])
 m.node_tree.links.new(bump.outputs['Normal'],node.inputs['Normal'])

for key in ['Brushed nickel','Passivated steel','Nickel nut','Black oxide','Black resin']:
 if key in bpy.data.materials:
  texture(bpy.data.materials[key],.19,480,.000013)
for key,colour in [('Graphite',(.024,.039,.053)),('Ink',(.009,.013,.019))]:
 m=bpy.data.materials[key]
 tune(m,.45,.12,colour)
 texture(m,.57,570,.000054)
tune(bpy.data.materials['Jade'],.295,.41,(.027,.66,.46))
tune(bpy.data.materials['Steel'],.26,.85) if 'Steel' in bpy.data.materials else None
# Metallic pads and raised tracks are derived from the PCB artwork.
for name in ('top','bottom'):
 m=bpy.data.materials[name]
 node=tune(m,.46,.09)
 nodes=m.node_tree.nodes
 links=m.node_tree.links
 tex=next(n for n in nodes if n.type=='TEX_IMAGE')
 rgb=nodes.new('ShaderNodeSeparateColor')
 links.new(tex.outputs['Color'],rgb.inputs[0])
 sub=nodes.new('ShaderNodeMath');sub.operation='SUBTRACT'
 links.new(rgb.outputs[0],sub.inputs[0]);links.new(rgb.outputs[2],sub.inputs[1])
 mult=nodes.new('ShaderNodeMath');mult.operation='MULTIPLY';mult.inputs[1].default_value=2.0;mult.use_clamp=True
 links.new(sub.outputs[0],mult.inputs[0]);links.new(mult.outputs[0],node.inputs['Metallic'])
 bump=nodes.new('ShaderNodeBump');bump.inputs['Distance'].default_value=.000055
 bump.inputs['Strength'].default_value=.32
 links.new(tex.outputs['Color'],bump.inputs['Height']);links.new(bump.outputs['Normal'],node.inputs['Normal'])
ink=make('Laser',(.23,.25,.23),.51)
darkink=make('Shield print',(.042,.045,.041),.52)
for x,y,h,w,t in [(63,39,1.504,10,'STM32H743\nVIT6'),(23,29,.909,5,'MK 64G'),(23,40,.909,5,'MK 64G'),(13.5,59.1,6.593,7.9,'ESP32-C3'),(13.5,61.1,6.593,5.4,'2.4 GHz'),(24,7,.965,2,'BQ74'),
 (47,55,2.751,5.2,'W25Q01JV'),(8,39,1.752,3,'DS3231M'),(80,27.5,.951,2.8,'8720A'),(42.75,44.7,2.011,2.8,'1R5'),
 (64,79,1.753,3.3,'230'),(75,79,1.753,3.3,'230'),(86,79,1.753,3.3,'3485')]:
 bpy.ops.object.text_add(location=mm(x,y,h))
 o=bpy.context.object;o.data.body=t;o.data.align_x='CENTER';o.data.align_y='CENTER';o.data.size=.0014
 bpy.context.view_layer.update()
 o.data.size*=w*.001/o.dimensions.x
 o.data.materials.append(darkink if x==13.5 else ink)
 o.parent=board;o.location.z+=.0016
def mount(name,at,angle,parts):
 g=bpy.data.objects.new(name,None);scene.collection.objects.link(g)
 for a,delta in parts:
  a.parent=g
  a.location+=mm(-49.5,-48,delta)
 g.location=at;g.rotation_euler.z=math.radians(angle)
def duplicate(item):
 d=item.copy();scene.collection.objects.link(d)
 for child in item.children:duplicate(child).parent=d
 return d
def sheets(which):
 from mathutils import Matrix
 from math import radians
 cy=5.05 if which!='bare' else 5
 assembly=[lid,base,board,bolts] if which=='full' else [lid,base] if which=='case' else [board]
 parts=[(a,-cy) for a in assembly]
 mount('Master',mm(0,0,0),0,parts)
 master=bpy.data.objects['Master']
 for name,x,y,ax,az in [('Top',-63,-48,0,0),('Bottom',63,-48,180,180),
                         ('Front',-63,39,-90,0),('Back',63,39,-90,180),
                         ('Left',-63,88,-90,90),('Right',63,88,-90,-90)]:
  obj=duplicate(master)
  obj.name=name
  obj.matrix_world=Matrix.Translation(mm(x,y,21 if ax==0 else 13 if ax==180 else 56)) @ Matrix.Rotation(radians(ax),4,'X') @ Matrix.Rotation(radians(az),4,'Z')
 for o in list(master.children_recursive)+[master]:
  o.hide_render=True
 for obj in (lid,base,board,bolts):
  if obj not in assembly:
   for o in list(obj.children_recursive)+[obj]:o.hide_render=True
 # Very broad light sources keep each projection readable at small sizes.
 scene.world.node_tree.nodes['Background'].inputs[1].default_value=.58
 scene.view_settings.exposure=-1.16 if which=='bare' else -.97
 bpy.ops.mesh.primitive_plane_add(size=3)
 bpy.context.object.data.materials.append(make('Sweep',(.53,.57,.61),.84))
 for x,y,z,power,w,c in [((-345 if which=='bare' else -115),-64,620,14,315,(1,.97,.91)),(230,125,410,5,260,(.82,.93,1))]:
  bpy.ops.object.light_add(type='AREA',location=mm(x,y,z))
  o=bpy.context.object
  o.data.energy=power;o.data.shape='DISK';o.data.size=w*.001;o.data.color=c
  o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=mm(0,0,700))
 cam=bpy.context.object;scene.camera=cam;cam.rotation_euler=(0,0,0)
 cam.data.type='ORTHO';cam.data.ortho_scale=.258;cam.data.clip_start=.001
 scene.render.resolution_x=int(os.getenv('PX',1548))
 scene.render.resolution_y=round(scene.render.resolution_x*224/258)
 scene.render.filepath=str(root/(which+'-six.png'))
 bpy.ops.render.render(write_still=True)
def portrait(which):
 # Oblique 50 mm product lens, large softboxes and a textured studio sweep.
 from mathutils import Vector
 for group in (lid,base,board,bolts):
  show=which=='full' or (which=='case' and group in (lid,base)) or (which=='bare' and group==board)
  for o in group.children_recursive:o.hide_render=not show
 if which=='case':
  lid.location.z=.033
 if which=='bare':
  target=mm(49.5,48,3.0)
  eye=mm(-65,144,168)
 else:
  target=mm(49.5,48,20 if which=='case' else 5)
  eye=mm(-102,169,132) if which=='full' else mm(-117,192,154)
 if which=='ports':
  for g in (lid,base,board,bolts):
   for o in g.children_recursive:o.hide_render=False
  target=mm(67,1,6)
  eye=mm(43,-128,51)
 floor=-3.52 if which=='bare' else -8.71
 bpy.ops.mesh.primitive_plane_add(size=2,location=mm(50,48,floor))
 ground=make('Stone',(.064,.076,.086),.72)
 texture(ground,.54,3720,.000062)
 bpy.context.object.data.materials.append(ground)
 scene.view_settings.exposure=-.08
 scene.view_settings.look='AgX - Medium High Contrast'
 scene.cycles.max_bounces=4
 scene.cycles.sample_clamp_indirect=1.8
 scene.cycles.adaptive_threshold=.022
 bg.inputs[1].default_value=.24
 env=scene.world.node_tree.nodes.new('ShaderNodeTexEnvironment')
 env.image=bpy.data.images.load(str(Path(os.getenv('M1_EXR', root/'studio.exr'))))
 scene.world.node_tree.links.new(env.outputs['Color'],bg.inputs[0])
 for x,y,z,power,w,h,c in [
   (-155,34,205,1.08,185,88,(1,.946,.88)), (246,-67,79,.96,180,52,(.78,.91,1)),
   (194,196,150,.44,102,182,(.96,.98,1)), (-36,239,35,.325,125,32,(1,.865,.72))]:
  bpy.ops.object.light_add(type='AREA',location=mm(x,y,z))
  light=bpy.context.object
  light.data.energy=power
  light.data.shape='RECTANGLE'
  light.data.size=w*.001;light.data.size_y=h*.001;light.data.color=c
  light.rotation_euler=(target-light.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=target+eye)
 cam=bpy.context.object;scene.camera=cam
 cam.data.type='PERSP';cam.data.lens=50 if which!='ports' else 61
 cam.data.clip_start=.001
 cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 cam.data.dof.use_dof=True
 cam.data.dof.focus_distance=eye.length-.005
 cam.data.dof.aperture_fstop=18 if which!='ports' else 12
 cam.data.dof.aperture_blades=9
 scene.render.resolution_x=int(os.getenv('PX',1600))
 scene.render.resolution_y=round(scene.render.resolution_x*.84)
 scene.render.filepath=str(root/(which+'-photo.png'))
 bpy.ops.render.render(write_still=True)

if os.getenv('PORTRAIT'):
 portrait(os.environ['PORTRAIT'])
elif os.getenv('SHEET'):
 sheets(os.environ['SHEET'])
else:
 # Keep the three outlines on the same plane and at the same scale.
 mount('Housing',mm(0,0,8.7),23,[(duplicate(lid),28),(duplicate(base),0)])
 mount('PCB',mm(152,0,0),21,[(duplicate(board),3.51)])
 mount('Full',mm(-152,0,8.7),25,[(lid,0),(base,0),(bolts,0),(board,0)])
 bpy.ops.mesh.primitive_plane_add(size=3)
 bpy.context.object.data.materials.append(make('Ground',(.47,.53,.57),.78))
 target=mm(0,0,18)
 for x,y,z,energy,w,h,c in [(-230,120,395,5.8,235,150,(1,.955,.9)),(220,-200,210,4.2,350,100,(.81,.91,1)),(300,175,150,1.3,130,240,(.86,.94,1)),(-240,-130,90,1.65,185,68,(.75,.9,1))]:
  bpy.ops.object.light_add(type='AREA',location=mm(x,y,z))
  a=bpy.context.object
  a.data.energy=energy;a.data.shape='RECTANGLE';a.data.size=w*.001;a.data.size_y=h*.001;a.data.color=c
  a.rotation_euler=(target-a.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=target+mm(0,500,508))
 cam=bpy.context.object;scene.camera=cam
 cam.data.type='ORTHO';cam.data.ortho_scale=.487
 cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 cam.data.clip_start=.001
 scene.render.resolution_x=int(os.getenv('PX',2400));scene.render.resolution_y=round(scene.render.resolution_x*.377)
 scene.render.filepath=str(root/'lineup.png')
 bpy.ops.render.render(write_still=True)
