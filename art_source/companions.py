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

def solid(name, place, color, points, faces):
    # Model space faces the viewer along +Z. Convert to Blender space.
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x,-z,y) for x,y,z in points], [], faces)
    mesh.materials.append(color)
    mesh.update()
    for poly in mesh.polygons:
        if poly.center.dot(poly.normal) < 0:
            poly.flip()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location.x = place

# Equilateral end caps, centred bounding box, vertical ridge facing the reader.
h = 3**.5 / 4
solid('phase',-1.5,violet,[(x,y,z) for y in (-.5,.5)
      for x,z in [(-.5,-h),(.5,-h),(0,h)]],
      [(0,1,2),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)])
# Looking down the line joining two opposite edge midpoints gives a diamond.
rim = [(0,.5,0),(.5,0,0),(0,-.5,0),(-.5,0,0)]
solid('chalk',0,ivory,rim+[(0,0,.5),(0,0,-.5)],
      [(i,(i+1)%4,tip) for tip in (4,5) for i in range(4)])
z = 2**.5/4
solid('knot',1.5,orange,[(0,.5,z),(.5,0,-z),(0,-.5,z),(-.5,0,-z)],
      [(0,1,2),(0,2,3),(0,3,1),(1,3,2)])
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Companions.blend'))
runpy.run_path(str(root/'export.py'))
