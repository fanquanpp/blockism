"""Run Blender --background --factory-startup --python art_source/expedition.py."""
import bpy
from math import pi, sin, cos
from pathlib import Path
from mathutils import Vector

root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
names=['Gale','Dawn','Tide','Curtain','Page','Moor','Cutter','Pendulum','Binder']
for role,name in enumerate(names):
    vertices,faces,dyes=[],[],[]
    def face(indices,code):
        faces.append(indices)
        dyes.append(code)
    def plate(points,code,depth=.035):
        # Front and backing share their cut. Only the front receives fibres.
        corners=[Vector((x,-z,y)) for x,y,z in points]
        if (corners[1]-corners[0]).cross(corners[2]-corners[0]).y>0:
            corners.reverse()
        n=len(corners)
        i=len(vertices)
        vertices.extend(corners)
        vertices.extend(v+Vector((0,depth,0)) for v in corners)
        face(list(range(i,i+n)),code)
        face(list(reversed(range(i+n,i+n*2))),4)
        for k in range(n):
            a=i+k
            b=i+(k+1)%n
            face([a,a+n,b+n,b],5)
    def pt(r,a,z):return (cos(a)*r,sin(a)*r,z)
    def disc(r,z,code,n=32):
        plate([pt(r,i*2*pi/n,z) for i in range(n)],code)
    def pleat(a,b,c,d,ink=0):
        plate([a,b,c],ink)
        plate([c,d,a],2)
    if role<6:
        disc(.86,-.51,4,12)
        disc(.81,-.49,1,12)
    if role==0:
        for s in [-1,1]:
            for k in range(3):
                y=.78-.32*k
                pleat((.22*s,.2-k*.14,-.34),(.77*s,y-.04,-.31),((1.29-k*.12)*s,y+.23,-.06),(.76*s,y-.29,-.39))
    elif role==1:
        for i in range(16):
            a=i*pi/8
            pleat(pt(.6,a,-.43),pt(.9,a-.18,-.32),pt(1.26 if i%2==0 else 1.07,a,-.15),pt(.9,a+.18,-.32),3 if i%2 else 0)
    elif role==2:
        for i in range(6):
            a=i*pi/3
            pleat(pt(.42,a,-.34),pt(1,a-.45,-.23),pt(1.2,a+.24,.05),pt(.72,a+.38,-.39))
    elif role==3:
        for s in [-1,1]:
            for i in range(4):
                x=.48+i*.17
                pleat((s*x,.84,-.34),(s*(x+.15),.74,-.32),(s*(x+.19),-1.05+i*.11,-.04),(s*(x-.04),-.64,-.35),0 if i%2 else 1)
    elif role==4:
        for k in range(4):
            a=pi/4+k*pi/2
            pleat(pt(.43,a,-.37),pt(1.03,a-.54,-.34),pt(1.23,a,-.12),pt(1.03,a+.54,-.34),1)
    elif role==5:
        for k in range(24):
            a=k*pi/12
            plate([pt(.87,a,-.23),pt(1.06,a,-.34),pt(1.06,a+pi/12,-.34),pt(.87,a+pi/12,-.23)],3 if k%2 else 0)
        for s in [-1,1]:
            pleat((0,-.58,-.25),(.74*s,-.92,-.17),(1.24*s,-.17,-.06),(.79*s,-.57,-.27))
    elif role==6:
        for k in range(12):
            a=k*pi/6
            pleat(pt(.51,a,-.14),pt(.91,a,-.07),pt(1.19,a+.42,.17),pt(.74,a+.47,-.03))
    elif role==7:
        for k in range(12):
            a=k*pi/6
            plate([pt(.64,a,-.14),pt(.99,a,-.1),pt(.99,a+.48,-.1),pt(.64,a+.48,-.14)],3 if k%3==0 else 1)
        pleat((0,1.17,0),(-.52,.62,-.12),(0,.37,.13),(.52,.62,-.12))
    else:
        for s in [-1,1]:
            for i in range(3):
                pleat((s*.2,.18-i*.16,-.31),(s*.75,.74-i*.31,-.19),(s*1.29,.91-i*.38,.16),(s*.91,-.32-i*.23,-.14),1 if i==1 else 0)
    if role>=6:
        disc(.73,.16,4,12)
        disc(.6,.20,0,12)
        disc(.47,.22,2,8)
        plate([(-.43,-.105,.26),(.43,-.105,.26),(.34,.11,.26),(-.34,.11,.26)],4)
        disc(.087,.29,3,8)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    uv=mesh.uv_layers.new(name='Ink')
    for poly,code in zip(mesh.polygons,dyes):
        for idx in poly.loop_indices:
            uv.data[idx].uv=((code+.5)/6,.5)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location.x=(role%3-1)*3.3
    obj.location.z=(1-role//3)*3.3
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art_source'/'Expedition.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'assets'/'models'/'expedition.glb'),export_format='GLB',export_materials='NONE',export_texcoords=True,export_normals=True,export_animations=False,export_cameras=False,export_lights=False)