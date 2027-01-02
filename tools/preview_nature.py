"""Check the exported GLB and render a closer view plus the RTS view in Blender."""
import json
import struct
import random
from pathlib import Path
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
path = root/'assets/AON_Nature.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
data = path.read_bytes()
header = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
assert len(header['materials']) == len(header['images']) == 1
assert 'bufferView' in header['images'][0]
bpy.ops.import_scene.gltf(filepath=str(path))
scene = bpy.context.scene
library = {o.name:o for o in scene.objects}
assert set(library) == set('oak elm poplar pine granite slate reeds heather fern bloom meadow horse horsefore horsehind stag stagfore staghind hare carriage bronze wheel'.split())
for name,o in library.items():
    assert len(o.data.uv_layers) and o.data.materials and o.data.materials[0].use_nodes
    assert max(v[2] for v in o.bound_box)>0
    if name in 'horse horsefore horsehind stag stagfore staghind hare carriage bronze wheel'.split():
        o.hide_render=True
    assert len(o.data.polygons)<=2400
    if name in ('reeds','heather','fern','meadow','bloom'):
        o.scale=(1.28,)*3
bpy.ops.mesh.primitive_plane_add(size=600, location=(0,0,0))
mat = bpy.data.materials.new('Prairie')
mat.use_nodes = True
nodes = mat.node_tree.nodes
links = mat.node_tree.links
noise = nodes.new('ShaderNodeTexNoise')
noise.inputs['Scale'].default_value = 42
noise.inputs['Detail'].default_value = 5
ramp = nodes.new('ShaderNodeValToRGB')
ramp.color_ramp.elements[0].color = (.077,.109,.029,1)
ramp.color_ramp.elements[1].color = (.29,.31,.12,1)
links.new(noise.outputs['Fac'],ramp.inputs[0])
links.new(ramp.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
bpy.context.object.data.materials.append(mat)
bpy.ops.object.light_add(type='SUN')
sun = bpy.context.object
sun.data.energy = 3.05
sun.rotation_euler = (.54,-.54,-.3)
sun.data.angle = .17
scene.world = bpy.data.worlds.new('Day')
scene.world.color = (.66,.72,.81)
bpy.ops.object.camera_add(location=(6,-70,43))
cam = bpy.context.object
cam.rotation_euler = (Vector((0,0,6))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 53
scene.camera = cam
scene.view_settings.view_transform = 'Standard'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 40
scene.cycles.max_bounces = 2
scene.cycles.use_denoising = False
scene.render.resolution_x,scene.render.resolution_y = 1160,650
scene.render.image_settings.color_mode = 'RGB'
scene.render.filepath = str(root/'assets/NaturePreview.png')
bpy.ops.render.render(write_still=True)
# Inspect a grove at the 8-stud grid pitch with the game's camera inclination.
for o in library.values():
    o.hide_render = True
rng = random.Random(3)
def place(key, x, y, scale=1):
    o=library[key].copy()
    o.hide_render=False
    o.location=(x,y,0)
    o.rotation_mode='XYZ'
    o.rotation_euler[2]=rng.uniform(0,6.28)
    o.scale=(scale,)*3
    bpy.context.collection.objects.link(o)
for x0,y0,key in [(-44,-20,'oak'),(-52,-28,'elm'),(-60,-20,'oak'),(-52,-12,'poplar'),
                  (-36,-36,'oak'),(-44,-52,'pine'),(-68,-44,'poplar'),(-36,-20,'pine'),
                  (-44,-36,'elm'),(-52,-44,'oak'),(-60,-36,'poplar'),(-60,-28,'oak'),
                  (-76,-52,'elm'),(-84,-44,'oak'),(-84,-60,'oak'),(-92,-68,'pine'),
                  (-18,-44,'granite'),(-10,-36,'slate'),(-2,-44,'granite')]:
    place(key,x0+50,-y0-35,rng.uniform(.84,1.04))
for i in range(75):
    place(rng.choice(['bloom','meadow','fern','meadow','heather']),rng.uniform(-60,60),rng.uniform(-34,35),rng.uniform(.73,1.07))
cam.location=(0,-.68*88,88)
cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='PERSP'
cam.data.sensor_fit='VERTICAL'
cam.data.angle=.95993
scene.cycles.samples = 16
scene.render.resolution_x,scene.render.resolution_y = 1260,660
scene.render.filepath=str(root/'assets/GrovePreview.png')
bpy.ops.render.render(write_still=True)

# Assemble the moving pieces in their rest poses at the gameplay scales.
for o in list(scene.objects):
    if o.type=='MESH' and o.name!='Plane':
        o.hide_render=True
def piece(name, x, y, k, angle, dx=0):
    from math import sin,cos
    o=library[name].copy()
    o.hide_render=False
    o.location=(x+dx*cos(angle)*k,y+dx*sin(angle)*k,0)
    o.rotation_mode='XYZ'
    o.rotation_euler[2]=angle
    o.scale=(k,k,k)
    bpy.context.collection.objects.link(o)
for name,px,py,k,angle in [('horse',-10,0,1,-2.19),('stag',4,1,.72,2.03)]:
    piece(name,px,py,k,angle)
    for side in [-.66,.66]:
        for limb in ['fore','hind']:
            piece(name+limb,px,py,k,angle,side)
piece('hare',3,-3,.74,2.44)
piece('hare',5,-3.3,.63,-2.03)
piece('carriage',11,0,.94,2.44)
piece('bronze',11,0,.94,2.44)
for side in [-2.2,2.2]:
    piece('wheel',11,0,.94,2.44,side)
for x,y in [(-6,-2),(-3,2),(7,1),(2,-3),(-15,3),(-14,-2),(11,-3)]:
    piece('meadow',x,y,.79,x)
for x,y in [(4,9),(-11,10),(10,11),(-3,10)]:
    piece('oak',x,y,.82,x)
    piece('fern',x+2,y-2,1,x)
cam.location=(0,-48,21)
cam.rotation_euler=(Vector((0,0,3))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.sensor_fit='HORIZONTAL'
cam.data.ortho_scale=34
scene.cycles.samples=36
scene.render.resolution_x,scene.render.resolution_y = 1200,480
scene.render.filepath=str(root/'assets/FieldPreview.png')
bpy.ops.render.render(write_still=True)
