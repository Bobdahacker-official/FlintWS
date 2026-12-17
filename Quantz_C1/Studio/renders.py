"""Render the same C1 model used for touch/orbit with a physical studio rig."""
import bpy,os,math
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'C1-detail.glb'))
scene=bpy.context.scene
objects=list(scene.objects)
scene.render.engine='CYCLES'
scene.cycles.samples=int(os.getenv('SAMPLES','14')) if os.getenv("MODES") in ("full","bare","ports","rear") else 9
scene.cycles.max_bounces=5
scene.cycles.use_denoising=False
scene.cycles.use_adaptive_sampling=True
scene.cycles.adaptive_threshold=.023
scene.cycles.sample_clamp_indirect=1.85
scene.view_settings.view_transform='AgX'
scene.view_settings.exposure= -.19
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('Studio')
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes['Background']
bg.inputs[1].default_value=.32
env=scene.world.node_tree.nodes.new('ShaderNodeTexEnvironment')
env.image=bpy.data.images.load(str(root/'studio.exr'))
scene.world.node_tree.links.new(env.outputs['Color'],bg.inputs[0])
def mm(*xyz):return Vector(xyz)*.001
def texture(mat,scale,strength,distance):
    tree=mat.node_tree
    noise=tree.nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value=scale
    noise.inputs['Detail'].default_value=2
    bump=tree.nodes.new('ShaderNodeBump')
    bump.inputs['Distance'].default_value=distance
    bump.inputs['Strength'].default_value=strength
    tree.links.new(noise.outputs['Fac'],bump.inputs['Height'])
    tree.links.new(bump.outputs['Normal'],tree.nodes.get('Principled BSDF').inputs['Normal'])
for m in bpy.data.materials:
    if m.name.startswith(('Graphite','Polymer','PA66','Black solder','Module lacquer','Brushed nickel')):
        texture(m,544,.26,.000042)
bpy.ops.mesh.primitive_plane_add(size=3)
floor=bpy.context.object
ground=bpy.data.materials.new('Slate sweep')
ground.use_nodes=True
n=ground.node_tree.nodes['Principled BSDF']
n.inputs['Base Color'].default_value=(.047,.057,.067,1)
n.inputs['Roughness'].default_value=.68
texture(ground,6100,.43,.000068)
floor.data.materials.append(ground)
lights=[]
for x,y,z,power,w,h,c in [
   (-121,-76,211,1.32,209,117,(1,.93,.85)), (267,58,65,.89,172,58,(.71,.88,1)),
   (105,236,122,1.29,100,172,(.83,.93,1)), (-79,184,56,.47,127,38,(1,.855,.72)),
   (120,-205,43,.58,170,65,(.89,.95,1))]:
    bpy.ops.object.light_add(type='AREA',location=mm(x,y,z))
    light=bpy.context.object
    light.data.energy=power;light.data.shape='RECTANGLE'
    light.data.size=w*.001;light.data.size_y=h*.001;light.data.color=c
    light.rotation_euler=(mm(57,48,11)-light.location).to_track_quat('-Z','Y').to_euler()
    lights.append(light)
bpy.ops.object.camera_add()
cam=bpy.context.object;scene.camera=cam
cam.data.clip_start=.001
cam.data.dof.aperture_blades=9
poses={
 'full':((57,48,10),(113,-184,155),50),
 'case':((57,48,28),(-142,-208,166),50),
 'bare':((57,48,6),(-86,-142,187),49),
 'ports':((51,0,11),(36,-150,36),62),
 'rear':((56,95,11),(-33,165,38),63),
 'silicon':((55,48,8),(-44,-56,90),64),
 'storage':((55,49,-4),(72,-86,-186),50),
 'exploded':((57,48,70),(154,-280,123),46)}
def arrange(mode):
    for o in objects:
        group=o.name.split('_')[0]
        o.hide_render= (mode in ['bare','silicon','storage'] and group!='Board') or (mode=='case' and group not in ['Cover','Tray','Hatch'])
        o.location.z=.001*({'Board':40,'Cooler':66,'Caps':109,'Cover':104,'Hatch':-11}.get(group,0) if mode=='exploded' else (31 if mode=='case' and group=='Cover' else 0))
    floor.hide_render=mode=='storage'
    floor.location.z=-.0232 if mode=='exploded' else -.00686 if mode in ['bare','silicon'] else -.01348
def render(mode,px):
    arrange(mode)
    at,offset,lens=poses[mode]
    target=mm(*at);eye=mm(*offset)
    cam.location=target+eye
    cam.rotation_euler=(-eye).to_track_quat('-Z','Y').to_euler()
    cam.data.type='PERSP';cam.data.lens=lens
    cam.data.dof.use_dof=True;cam.data.dof.focus_distance=eye.length-.004
    cam.data.dof.aperture_fstop=32 if mode not in ('rear','ports','silicon') else 25
    scene.render.resolution_x=px
    scene.render.resolution_y=round(px*(.69 if mode in ('rear','ports') else .82))
    scene.render.filepath=str(root/(mode+'-photo.png'))
    bpy.ops.render.render(write_still=True)
for mode in os.getenv('MODES','full bare case ports rear silicon storage exploded').split():
    render(mode,int(os.getenv('PX',1600)))

# Arrange all elevations at the same orthographic scale in a single exposure.
def elevations(mode):
    from mathutils import Matrix
    source=objects.copy()
    for o in source:o.hide_render=True
    for l in lights:l.hide_render=True
    floor.hide_render=True
    bg.inputs[1].default_value=.72
    scene.view_settings.exposure=.14
    center=mm(57,48,14.7 if mode=='bare' else 10)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=.302
    cam.data.dof.use_dof=False
    cam.location=mm(0,0,400)
    cam.rotation_euler=(0,0,0)
    scene.render.resolution_x=1560;scene.render.resolution_y=1392
    scene.render.film_transparent=True
    scene.cycles.samples=5
    scene.cycles.max_bounces=3
    for pos,power,size in [((-165,-129,356),3.6,.32),((184,236,214),2.61,.25),((0,0,410),1.6,.24)]:
        bpy.ops.object.light_add(type='AREA',location=mm(*pos))
        l=bpy.context.object;l.data.energy=power;l.data.size=size
        l.rotation_euler=(-l.location).to_track_quat('-Z','Y').to_euler()
    elevations=[(-75,74,0,0),(75,74,math.pi,0),(-75,-24,-math.pi/2,0),(75,-24,-math.pi/2,math.pi),(-75,-99,-math.pi/2,-math.pi/2),(75,-99,-math.pi/2,math.pi/2)]
    for x,y,tilt,az in elevations:
        transform=Matrix.Translation(mm(x,y,0))@Matrix.Rotation(tilt,4,'X')@Matrix.Rotation(az,4,'Z')@Matrix.Translation(-center)
        for o in source:
            group=o.name.split('_')[0]
            if (mode=='case' and group not in ['Cover','Tray','Hatch']) or (mode=='bare' and group!='Board'):continue
            clone=o.copy();clone.hide_render=False
            scene.collection.objects.link(clone)
            clone.matrix_world=transform@o.matrix_world
    scene.render.filepath=str(root/(mode+'-six.png'))
    bpy.ops.render.render(write_still=True)
if os.getenv('SHEET'):elevations(os.environ['SHEET'])
