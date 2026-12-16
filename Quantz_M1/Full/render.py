"""Blender 4.3, run with blender -b -t 2 -P Full/render.py."""
import json
from pathlib import Path
import bpy
from mathutils import Vector

here = Path(__file__).resolve().parent
case = here.parent / "Case"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 5
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.world = bpy.data.worlds.new('Studio')
scene.world.use_nodes = True
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (.54,.64,.77,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value = .55


def material(name, rgb, metal=0, rough=.36):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    node = result.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value = (*rgb, 1)
    node.inputs['Metallic'].default_value = metal
    node.inputs['Roughness'].default_value = rough
    return result


def mm(x, y, z):
    return Vector((x, -y, z)) * .001


def group(name):
    obj = bpy.data.objects.new(name, None)
    scene.collection.objects.link(obj)
    return obj


def finish(obj, parent, mat, bevel=0):
    obj.parent = parent
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Edge light", 'BEVEL')
        mod.width = bevel * .001
        mod.segments = 3
        mod.harden_normals = True
    return obj


def shell(name, mat, parent):
    bpy.ops.wm.stl_import(filepath=str(case/(name+'.stl')), global_scale=.001)
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, parent, mat, .14 if name != 'logo-fill' else .02)


lid, tray, pcb, bolts = [group(name) for name in ("Cover", "Base", "Board", "Fasteners")]
graphite = material('Graphite', (.044,.062,.088), .24, .32)
ink = material('Ink', (.012,.018,.026), .15, .42)
green = material('Jade', (.02,.8,.56), .22, .27)
pale = material('Legends', (.77,.84,.9))
nickel = material('Steel', (.23,.27,.32), .82, .24)
shell('tray', ink, tray)
shell('lid', graphite, lid)
shell('logo-fill', green, lid)
font = bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
def label(text, x, y, width, color=pale):
    bpy.ops.object.text_add(location=mm(x,y,18.823))
    obj = bpy.context.object
    obj.data.font = font
    obj.data.align_x = 'CENTER'
    obj.data.align_y = 'CENTER'
    obj.data.body = text
    obj.data.size = .0031
    bpy.context.view_layer.update()
    obj.data.size *= min(1, width / (1000*obj.dimensions.x))
    bpy.ops.object.convert(target='MESH')
    finish(bpy.context.object, lid, color)


for text,x,y,width in [
    ('BAT',17,6,8), ('USB 1',48,3,9), ('USB 2',59,3,9), ('ETH',82,4,8),
    ('RF PWR',26,25.5,11), ('SERVICE',13,49.5,17), ('RADIO UART',17.5,75,21),
    ('GPIO 1',36,86,12), ('GPIO 2',96,16,10), ('RGB',79,44.8,7),
    ('BOOT',77,60,6.4), ('RST',84,60,6.4), ('USR',91,60,6.4),
    ('TEST',84.5,71,9), ('SWD',93,79,7), ('SD',50,91.8,6),
    ('CAN 1',64,80.6,9), ('CAN 2',75,80.6,9), ('RS485',86,80.6,9),
]:
    label(text,x,y,width)
label('WI-FI   /   BLE',13,70.8,20,green)
label('REV  E',17,91,14,green)
for ref, part in json.loads((here.parent/'parts.json').read_text()).items():
    if not ref.startswith("MH"):
        continue
    for radius,z,depth,sides,mat in ((1.91,17.65,1.7,48,nickel),(.87,18.502,.01,6,ink)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=.001*radius, depth=.001*depth,
                                           location=mm(part['x'],part['y'],z))
        finish(bpy.context.object, bolts, mat, .12 if sides==48 else 0)
before = set(scene.objects)
bpy.ops.import_scene.gltf(filepath=str(here/'board.glb'))
for obj in set(scene.objects)-before:
    if not obj.parent:
        obj.parent = pcb
    if obj.type == 'MESH' and max(obj.dimensions) > .095:
        obj.data.materials.clear()
        obj.data.materials.append(ink)
pcb.location.z = -.0016
bpy.ops.object.select_all(action='DESELECT')
for obj in scene.objects:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(here/'Quantz-M1-Rev-E.glb'), export_format='GLB',
                          use_selection=True, export_apply=True)
bpy.ops.object.select_all(action='DESELECT')
for obj in [lid,tray] + list(lid.children) + list(tray.children):
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(case/'case.glb'), export_format='GLB',
                          use_selection=True, export_apply=True)
bpy.ops.mesh.primitive_plane_add(size=3, location=mm(50,48,-8.76))
bpy.context.object.data.materials.append(material("Sweep",(.58,.64,.71),0,.69))
focus = mm(49.5,48,4)
for x,y,z,power,size,color in [
    (-75,30,220,1.6,165,(.87,.94,1)), (190,-50,135,1.25,125,(1,.97,.87)),
    (60,240,105,.75,140,(.82,.91,1)),
]:
    bpy.ops.object.light_add(type='AREA', location=mm(x,y,z))
    obj=bpy.context.object
    obj.data.energy=power
    obj.data.shape='DISK'
    obj.data.size=size*.001
    obj.data.color=color
    obj.rotation_euler=(focus-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
cam=bpy.context.object
cam.data.type='ORTHO'
cam.data.clip_start=.001
scene.camera=cam


def render(path, center, eye, scale, w, h):
    cam.location = center + mm(*eye)
    cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=scale*.001
    scene.render.resolution_x=w
    scene.render.resolution_y=h
    scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)


render(here/'assembled.png',focus,(-90,186,182),176,1440,1152)
for obj in list(bolts.children_recursive) + list(pcb.children_recursive):
    obj.hide_render=True
tray.location=mm(117,0,0)
lid.location.z=-.0068
render(case/'case.png', mm(108,48,0),(-50,200,235),267,1600,910)
for obj in pcb.children_recursive:
    obj.hide_render=False
tray.location=mm(0,0,0)
pcb.location.z=.0324
lid.location.z=.071
render(here/'exploded.png',mm(49.5,48,39),(-115,220,105),193,1300,1570)
