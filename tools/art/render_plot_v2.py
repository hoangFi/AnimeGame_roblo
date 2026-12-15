"""Render geometry emitted by the real Lua PlotBuilder, without image generation."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Matrix,Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/exports/PlotV2'
rows=json.loads((OUT/'plot_geometry.json').read_text(encoding='utf-8'))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
R=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
materials={}
def material(rgb):
    key=tuple(round(c,4) for c in rgb)
    if key not in materials:
        m=bpy.data.materials.new('PlotColor_'+str(len(materials)));m.diffuse_color=(*rgb,1)
        m.use_nodes=True;s=m.node_tree.nodes.get('Principled BSDF')
        s.inputs['Base Color'].default_value=(*[(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4) for c in rgb],1)
        s.inputs['Roughness'].default_value=.8;materials[key]=m
    return materials[key]
def frame(cf):
    return Matrix(((cf[3],cf[4],cf[5],cf[0]),(cf[6],cf[7],cf[8],cf[1]),(cf[9],cf[10],cf[11],cf[2]),(0,0,0,1)))
for row in rows:
    cf=frame(row['cframe']);size=row['size']
    if 'label' in row:
        if not row['label']:continue
        cu=bpy.data.curves.new('Label','FONT');cu.body=row['label'];cu.align_x='CENTER';cu.align_y='CENTER'
        cu.size=1.1 if len(cu.body)<8 else .9;cu.extrude=.002
        ob=bpy.data.objects.new('Label_'+cu.body,cu);scene.collection.objects.link(ob)
        p=R@cf.translation
        if row['face']=='Top':
            ob.location=p+Vector((0,0,size[1]/2+.035));ob.rotation_euler.z=math.pi
        else:
            ob.location=p+Vector((0,size[2]/2+.035,0));ob.rotation_euler=(math.pi/2,0,math.pi)
        ob.data.materials.append(material(row['color']))
        continue
    if row['shape']=='Ball':bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=6,radius=.5)
    elif row['shape']=='Cylinder':bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.5,depth=1)
    else:bpy.ops.mesh.primitive_cube_add(size=1)
    ob=bpy.context.object;ob.name=row['name']
    transform=Matrix.Diagonal((*size,1))
    if row['shape']=='Cylinder':transform=transform@Matrix.Rotation(math.pi/2,4,'Y')
    ob.matrix_world=R@cf@transform
    ob.data.materials.append(material(row['color']))
    # Light bevels help broad architectural pieces read without changing layout.
    if min(size)>.2 and row['shape']=='Block':
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        mod=ob.modifiers.new('Soft edge','BEVEL');mod.width=.06;mod.segments=1

# Starter NPC for scale: original Street Rookie art, stood in lane 1 only.
path=ROOT/'assets/ballers/rookie/rookie.fbx'
if path.exists():
    bpy.ops.import_scene.fbx(filepath=str(path))
    for ob in list(bpy.context.selected_objects):
        ob.matrix_world=Matrix.Translation(Vector((-15.8,37,3.9)))@Matrix.Rotation(math.pi/2,4,'Z')@ob.matrix_world

# Extend the valley lawn around the plot, leaving the plot edges easy to see.
bpy.ops.mesh.primitive_plane_add(size=450,location=(0,0,-.15))
bpy.context.object.data.materials.append(material((.38,.64,.25)))
world=bpy.data.worlds.new('Valley daylight');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.64,.76,.95,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.65;scene.world=world
bpy.ops.object.light_add(type='SUN',location=(-80,30,120));sun=bpy.context.object;sun.data.energy=2.2
sun.rotation_euler=(math.radians(25),math.radians(-25),math.radians(-30))
scene.view_settings.view_transform='AgX'
engines={e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}
scene.render.engine='BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.resolution_x=1600;scene.render.resolution_y=1200;scene.render.resolution_percentage=100
for name,eye,target,scale in [('Overview',(145,190,185),(0,0,2),196),('Services',(85,135,73),(0,53,3),112),('Top',(0,0,230),(0,0,0),176)]:
    cam.location=eye;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
    scene.render.filepath=str(OUT/('PlotV2_'+name+'.png'));bpy.ops.render.render(write_still=True)
cam.location=(145,190,185);cam.rotation_euler=(Vector((0,0,2))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=196
for img in bpy.data.images:
    if img.source=='FILE':img.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'PlotV2_Preview.blend'))
print('PLOT_V2_RENDER_OK')
