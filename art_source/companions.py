"""Blender --background --factory-startup --python art_source/companions.py
Model units match Blockism.blend. GeometryDef supplies the world dimensions.
"""
from pathlib import Path
import bpy
import runpy
from mathutils import Vector

root = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)

def pigment(name, hex_color):
    mat = bpy.data.materials.new(name)
    rgb = bytes.fromhex(hex_color)
    mat.diffuse_color = [((i/255 + 0.055)/1.055)**2.4 for i in rgb] + [1]
    return mat

black = pigment("Carbon", "0d0d0d")
violet = pigment("Iris", "bc87f5")
ivory = pigment("Chalk", "fff9e9")
orange = pigment("Copper", "ff8430")

def model(name, place, layers):
    vertices, faces, materials, slots = [], [], [], []
    for color, outline, front, back in layers:
        if color not in slots:
            slots.append(color)
        start = len(vertices)
        n = len(outline)
        vertices += [(x, y, z) for y in (front,back) for x,z in outline]
        rings = [list(range(n)),list(reversed(range(n,2*n)))]
        for i in range(n):
            j = (i+1)%n
            rings.append([i, i+n, j+n, j])
        faces += [[start+i for i in face] for face in rings]
        materials.extend([slots.index(color)] * len(rings))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    for slot in slots:
        mesh.materials.append(slot)
    for poly,i in zip(mesh.polygons,materials):
        poly.material_index = i
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location.x = place

def bar(w,h,z=0):
    return [(-w,z-h),(w,z-h),(w,z+h),(-w,z+h)]

def diamond(r):
    return [(0,-r),(r,0),(0,r),(-r,0)]

def notch(r,gap):
    return [(-r,-r),(r,-r),(r,-gap),(.1,-gap),(.1,gap),(r,gap),(r,r),(-r,r)]

model('phase', -1.5, [(black,bar(.5,.5),-.47,.5),(violet,bar(.43,.468),-.48,-.47),
                      (black,bar(.08,.31),-.49,-.48),(ivory,bar(.08,.045,.16),-.5,-.49)])
model('chalk',0,[(black,diamond(.5),-.47,.5),(ivory,diamond(.44),-.48,-.47),
                 (black,diamond(.277),-.49,-.48),(ivory,diamond(.225),-.5,-.49)])
model('knot',1.5,[(black,notch(.5,.18),-.48,.5),(orange,notch(.45,.23),-.49,-.48),
                  (black,bar(.06,.24),-.5,-.49)])
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Companions.blend'))
runpy.run_path(str(root/'export.py'))
