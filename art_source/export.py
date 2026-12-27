"""Bake each Blender mesh with its local origin, face colors and hard normals.
Front = -Y. Layout positions in the model sheet are deliberately ignored.
"""
from pathlib import Path
import struct
import bpy

output = Path(__file__).resolve().parent / ".cache"
output.mkdir(exist_ok=True)
deps = bpy.context.evaluated_depsgraph_get()
names = []
for original in bpy.context.scene.objects:
    if original.type != "MESH" or original.hide_render:
        continue
    ob = original.evaluated_get(deps)
    mesh = ob.to_mesh()
    mesh.calc_loop_triangles()
    vertices, indices = {}, []
    for tri in mesh.loop_triangles:
        mat = mesh.materials[tri.material_index]
        r,g,b,_ = mat.diffuse_color
        accent = int(mat.name.startswith("Signal"))
        glow = int(mat.name.endswith("Light"))
        for loop in reversed(tri.loops):
            x,y,z = original.matrix_basis.to_3x3() @ mesh.vertices[mesh.loops[loop].vertex_index].co
            nx,ny,nz = (original.matrix_basis.to_3x3().inverted().transposed() @ mesh.corner_normals[loop].vector).normalized()
            v = (x,z,-y,nx,nz,-ny,r,g,b,accent,glow)
            indices.append(vertices.setdefault(v,len(vertices)))
    name = original.name
    if not vertices:
        raise ValueError(name)
    names.append(name)
    with (output / (name+".bin")).open('wb') as f:
        f.write(struct.pack("<II", len(vertices),len(indices)))
        for v in vertices:
            f.write(struct.pack("<11f", *v))
        f.write(struct.pack("<%di" % len(indices),*indices))
    ob.to_mesh_clear()
(output / "manifest.txt").write_text("\n".join(sorted(names)),encoding="utf8")
print("Exported",len(names),"models")
