"""blender -b --factory-startup -P tools/blender_nature.py

Rebuild a study of the valley's flora and export local transforms, materials and
dimensions. The game instantiates the same solids without per-mesh asset IDs.
Pass -- --preview to render a contact sheet alongside the project (one level up).
"""
from pathlib import Path
import math
import sys

import bpy
from mathutils import Euler, Matrix, Vector

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
models = {}
# In Blender the positive Y axis points toward the back of the valley.
basis = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def model(key, x, y, scale=1):
    global group
    group = bpy.data.objects.new(key, None)
    scene.collection.objects.link(group)
    group.location = (x, y, 0)
    group.scale = (scale,) * 3
    models[key] = group


def piece(name, pos, size, color, material, shape="Block", angles=(0, 0, 0)):
    if shape == "Ball":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.5)
        bpy.ops.object.shade_smooth()
    elif shape == "Cylinder":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.5, depth=1)
        bpy.context.object.data.transform(Matrix.Rotation(math.pi / 2, 4, 'Y'))
    elif shape == "wedge":
        mesh = bpy.data.meshes.new(name)
        verts = [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1),
                 (-1, 1, 1), (1, 1, 1)]
        mesh.from_pydata([basis @ (Vector(a) * 0.5) for a in verts], [],
                         [(0, 1, 2, 3), (3, 2, 5, 4), (1, 5, 2), (0, 3, 4), (0, 4, 5, 1)])
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    if shape != "wedge":
        obj = bpy.context.object
    obj.name = name
    obj.parent = group
    obj.location = basis @ Vector(pos)
    obj.rotation_euler = (basis @ Euler(angles).to_matrix() @ basis.transposed()).to_euler()
    obj.scale = (size[0], size[2], size[1])
    mat = bpy.data.materials.get(color) or bpy.data.materials.new(color)
    mat.diffuse_color = [pow(v / 255, 2.2) for v in bytes.fromhex(color)] + [1]
    obj.data.materials.append(mat)
    obj["piece"], obj["material"], obj["shape"] = name, material, shape


def bark(x, y, z, length, radius, tilt, color="69503A"):
    piece("Bark", (x, y, z), (length, radius, radius), color, "Wood",
          "Cylinder", (0, 0, math.pi / 2 + tilt))


def leaves(name, pos, size, color, tilt=0):
    piece(name, pos, size, color, "LeafyGrass", "Ball", (0, tilt * 3, tilt))


model("oak", -15, 5)
bark(0, 4.2, 0, 10, 1.65, 0.08)
bark(-1.9, 7.3, 0.3, 5.6, 0.94, 0.74)
bark(1.35, 7.9, -0.4, 6.2, 1.05, -0.65)
for i in range(3):
    a = i * 2.094
    piece("Root", (-math.sin(a), 0.45, -math.cos(a)), (0.88, 2.1, 2.6),
          "60432E", "Wood", "wedge", (0, a, 0))
for x, y, z, w, h, color, tilt in [
    (-3.4, 10.3, 0.8, 6.6, 5, "3F602E", 0.18),
    (3.1, 10.8, -0.6, 7, 5.6, "455F32", -0.21),
    (0, 11.2, 2.3, 7.7, 5.8, "526F34", 0.22),
    (-0.7, 11.7, -3, 7.4, 6.8, "527338", -0.18),
    (-3.1, 12.9, 0, 6.4, 5.4, "77913D", 0.26),
    (2.2, 13.6, 0.2, 6.8, 5.9, "66843A", -0.17),
    (-0.65, 15.1, -0.3, 6.2, 5.1, "839F48", 0.1),
]:
    leaves("Crown" if y > 15 else "Bough", (x, y, z), (w, h, w * 0.89), color, tilt)

model("poplar", -4, 5)
bark(0, 5.2, 0, 12, 1.05, -0.035, "947A55")
leaves("Bough", (0, 10.2, 0), (5.1, 12, 5.8), "466331")
leaves("Bough", (1.15, 12, 0.45), (4.1, 11.8, 4.2), "608136", -0.12)
leaves("Bough", (-1, 12.6, 0), (3.7, 10.2, 4.6), "77953F", 0.14)
leaves("Crown", (0, 16.7, 0), (4.1, 9.3, 4.3), "91A246", 0.07)

model("cedar", 5, 5)
bark(0, 5.2, 0, 12, 1.28, 0)
for layer, color in enumerate(("284D3D", "35654A", "497953", "67925B")):
    radius = 5.5 - 0.87 * layer
    for i in range(3):
        a = i * math.tau / 3 + layer * 0.68
        piece("Crown" if layer == 3 and i == 1 else "Spray",
              (-math.sin(a) * radius * 0.39, 7.2 + layer * 3.02 + 0.24 * i, -math.cos(a) * radius * 0.39),
              (radius * 0.96, 5.3, radius * 1.24), color, "LeafyGrass", "wedge", (0.24, a, 0))

leaves("Tip", (0, 17.4, 0), (3.1, 6.4, 3.2), "699363")
model("granite", 17, 5, 1.6)
for x, y, z, w, h, d, color, tilt, turn, shape in [
    (-0.6, 1.16, 0, 4.5, 5.4, 4.3, "736F6A", 0.23, 0.27, "wedge"),
    (1.7, 1.1, -0.8, 3.4, 4.5, 3.6, "99938A", -0.42, 0.37, "Block"),
    (-2.6, 0.89, 0.8, 2.8, 3.4, 3.7, "8B8881", 0.44, 1.82, "wedge"),
    (0.6, 0.2, 2, 4.5, 2.4, 3.3, "A89D8F", 0.16, 0.83, "wedge"),
    (-0.9, 1.91, -0.6, 4.13, 4.25, 3.8, "ABA897", 0.13, 0.67, "wedge"),
    (3, 0.29, 1.8, 1.7, 1.8, 2.1, "595F5B", -0.3, 1.4, "Block"),
    (-2.4, 0.38, 2.5, 1.72, 1.41, 1.55, "6A7263", 0.29, -1.5, "Block"),
]:
    piece("Granite", (x, y, z), (w, h, d), color, "Rock", shape, (-0.16, turn, tilt))

model("reeds", -11, -6, 2.3)
for i in range(6):
    a = i * 2.4
    h = 2.8 + 0.7 * math.sin(i * 8)
    x, z = math.cos(a) * 0.92, math.sin(a) * 0.92
    piece("Blade", (x, h * 0.4, z), (0.31, h, 0.54), "8F9B4A" if i % 2 else "687F42",
          "Grass", "wedge", (0.45, -a, 0))
    if i % 2 == 0:
        bark(x, h / 2, z, h, 0.1, 0, "9C9B50")
        bark(x, h, z, 0.82, 0.28, 0, "785132")

model("heather", 0, -6, 2.2)
for i in range(5):
    a = i * 2.4
    x, z = math.cos(a), math.sin(a)
    leaves("Bush", (x, 0.58, z), (1.9, 1.7, 2.1), "627D39" if i % 2 else "426733", 0.38)
    piece("Bloom", (x * 1.25, 1.34, z), (0.52, 0.63, 0.48), "D3ADE4" if i % 2 else "AA8AC4",
          "SmoothPlastic", "Ball")

model("fern", 11, -6, 2.6)
for i in range(8):
    a = i * math.pi / 4
    piece("Frond", (-math.sin(a) * 0.83, 0.64, -math.cos(a) * 0.83),
          (0.74, 0.48, 2.85 if i % 2 else 2.2), "90A944" if i % 2 else "638641",
          "LeafyGrass", "wedge", (0.57 if i % 2 else 0.96, a, 0))


def fmt(seq):
    return ",".join(str(round(x, 5) or 0) for x in seq)


bpy.context.view_layer.update()
lines = ["-- Generated by tools/blender_nature.py. Local X/Y/Z sizes followed by a CFrame.", "return {"]
for key, parent in models.items():
    lines.append("    " + key + "={")
    for obj in parent.children:
        pos = basis.transposed() @ obj.location
        rot = basis.transposed() @ obj.rotation_euler.to_matrix() @ basis
        assert abs(rot.determinant() - 1) < 0.0001
        values = [obj["piece"], obj["shape"], obj["material"], obj.data.materials[0].name]
        data = [obj.scale.x, obj.scale.z, obj.scale.y, *pos, *rot[0], *rot[1], *rot[2]]
        lines.append("        {" + "".join(f'"{v}",' for v in values) + fmt(data) + "},")
    lines.append("    },")
lines.append("}")
(root / "src/client/BotanicalModels.luau").write_text("\n".join(lines) + "\n")
print("Exported", {k: len(v.children) for k, v in models.items()})

if "--preview" in sys.argv:
    bpy.ops.mesh.primitive_plane_add(size=120)
    mat = bpy.data.materials.new("Grass")
    mat.diffuse_color = (0.29, 0.33, 0.12, 1)
    bpy.context.object.data.materials.append(mat)
    bpy.ops.object.light_add(type='SUN', location=(0, 0, 30))
    sun = bpy.context.object
    sun.data.energy = 3
    sun.rotation_euler = (0.48, -0.48, -0.28)
    scene.world = bpy.data.worlds.new("Day")
    scene.world.color = (0.62, 0.68, 0.87)
    bpy.ops.object.camera_add(location=(10, -60, 43))
    cam = bpy.context.object
    cam.rotation_euler = (Vector((0, 2, 6.5)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 54
    scene.camera = cam
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 9
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = 900, 516
    scene.render.filepath = str(root.parent / "flora.png")
    bpy.ops.render.render(write_still=True)
