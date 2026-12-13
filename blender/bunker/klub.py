"""Bajo und die vergitterte Wechselstube. blender -b -P blender/bunker/klub.py"""
import bpy as b
from pathlib import Path
from math import pi
b.ops.wm.read_factory_settings(use_empty=True)
def stoff(name,farbe,metall=0):
    m=b.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*farbe,1)
    p.inputs['Metallic'].default_value=metall
    p.inputs['Roughness'].default_value=.44
    return m
bronze=stoff("Messing",(.53,.25,.055),.65)
gummi=stoff("Gummi",(.018,.021,.022))
mantel=stoff("Tabakleder",(.16,.047,.021))
glas=stoff("Bernstein",(.97,.37,.025),.23)
oliv=stoff("Filz",(.071,.088,.044))
def teil(p,s,m,art=0,w=0):
    if art==1:b.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,location=p)
    elif art==2:b.ops.mesh.primitive_cylinder_add(vertices=16,radius=1,depth=2,location=p)
    else:b.ops.mesh.primitive_cube_add(location=p)
    o=b.context.object
    o.scale=(s[0],s[2],s[1]) if art==2 else s
    o.rotation_euler=(pi/2 if art==2 else 0,w,0)
    o.data.materials.append(m)
teil((0,0,1.24),(.305,.17,.452),mantel,1)
teil((0,0,.49),(.208,.13,.48),gummi)
teil((0,0,1.57),(.242,.19,.099),oliv,1)
teil((0,0,1.78),(.174,.157,.222),gummi,1)
teil((0,0,1.94),(.196,.186,.12),oliv,1)
teil((0,-.153,1.914),(.193,.129,.024),mantel,1)
teil((0,-.18,1.987),(.032,.009,.032),bronze,2)
for i in [-1,1]:
    for y,r,m in [(-.143,.076,bronze),(-.161,.066,gummi),(-.174,.054,glas)]:
        teil((i*.084,y,1.8),(r,.012,r),m,2)
    teil((i*.16,-.151,1.376),(.042,.014,.171),oliv,0,-.48*i)
    teil((i*.307,0,1.30),(.098,.13,.278),mantel,1,-i*.34)
    teil((i*.35,-.197,1.094),(.088,.255,.091),mantel if i==1 else gummi,1)
    for j in range(4):
        teil((i*.35,-.32-j*.025,1.094),(.095,.007,.093),bronze,2)
        teil((i*.35+.032*(j-1.5),-.471,1.085),(.018,.094,.035),gummi if i==1 else bronze,1)
    for j in range(4):
        teil((i*(.585+j*.184),-.37,1.71),(.012,.012,.78),bronze)
    teil((i*.134,-.114,1.687),(.045,.044,.048),bronze,2)
    teil((i*.134,-.153,1.687),(.035,.012,.038),gummi,2)
    teil((i*.11,-.148,1.874),(.084,.032,.019),gummi,1,-.17*i)
    for z in [1.73,1.83]:teil((i*.168,0,z),(.014,.148,.019),oliv)
    teil((i*.14,-.16,1.281),(.086,.042,.092),mantel)
    teil((i*.14,-.199,1.315),(.088,.012,.039),oliv)
    teil((i*.14,-.216,1.301),(.009,.005,.009),bronze,2)
    teil((i*.309,-.115,1.111),(.106,.049,.105),oliv,1)
    teil((i*.22,-.113,1.561),(.065,.067,.041),oliv)
teil((0,-.17,1.705),(.093,.071,.082),gummi,1)
for j in range(5):
    teil((0,-.165-j*.019,1.672),(.072,.01,.071),bronze if j%2==0 else gummi,2)
    teil((0,-.174,1.13+j*.069),(.011,.009,.011),bronze,2)
teil((0,-.37,2.426),(1.2,.04,.063),mantel)
b.ops.object.select_all(action='SELECT')
b.ops.object.join()
b.context.scene.cursor.location=(0,0,0)
b.ops.object.origin_set(type='ORIGIN_CURSOR')
b.context.object.name='Bajo'
b.ops.export_scene.gltf(filepath=str(Path(__file__).resolve().parents[2]/'spiel/assets/bunker/bajo.glb'),export_format='GLB',export_yup=True)
