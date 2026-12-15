"""Blender exports and renders from native Roblox model geometry (20 designs)."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Matrix,Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/exports/StationModels_20'
designs=json.loads((OUT/'station_geometry.json').read_text(encoding='utf-8'))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
R=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
materials={}
def mat(rgb,kind):
    key=(tuple(round(v,4) for v in rgb),kind)
    if key not in materials:
        m=bpy.data.materials.new(kind+'_'+str(len(materials)))
        m.use_nodes=True;b=m.node_tree.nodes.get('Principled BSDF')
        linear=[v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in rgb]
        b.inputs['Base Color'].default_value=(*linear,1)
        b.inputs['Roughness'].default_value=.52 if kind in ('Metal','Ice','Glass','Marble') else .8
        if kind=='Metal':b.inputs['Metallic'].default_value=.45
        if kind=='Neon':
            b.inputs['Emission Color'].default_value=(*linear,1);b.inputs['Emission Strength'].default_value=2
        m.diffuse_color=(*linear,1);materials[key]=m
    return materials[key]
def frame(c):return Matrix(((c[3],c[4],c[5],c[0]),(c[6],c[7],c[8],c[1]),(c[9],c[10],c[11],c[2]),(0,0,0,1)))
cube=[(-.5,-.5,-.5),(.5,-.5,-.5),(.5,.5,-.5),(-.5,.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(.5,.5,.5),(-.5,.5,.5)]
cube_faces=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)]
def shape(row):
    if row['shape']=='Ball':
        v=[(.5*math.sin(i*math.pi/6)*math.cos(j*math.tau/12),.5*math.cos(i*math.pi/6),.5*math.sin(i*math.pi/6)*math.sin(j*math.tau/12)) for i in range(7) for j in range(12)]
        f=[(i*12+j,i*12+(j+1)%12,(i+1)*12+(j+1)%12,(i+1)*12+j) for i in range(6) for j in range(12)]
        return v,f
    if row['shape']=='Cylinder':
        v=[(x,.5*math.cos(i*math.tau/16),.5*math.sin(i*math.tau/16)) for x in (-.5,.5) for i in range(16)]
        f=[tuple(reversed(range(16))),tuple(range(16,32))]+[(i,(i+1)%16,(i+1)%16+16,i+16) for i in range(16)]
        return v,f
    if row['class']=='WedgePart':
        return [cube[i] for i in (0,1,4,5,6,7)],[(0,2,3,1),(2,5,4,3),(0,1,4,5),(0,5,2),(1,3,4)]
    return cube,cube_faces

gallery=bpy.data.collections.new('20 Shooting Station Designs');scene.collection.children.link(gallery)
model_objects=[]
stats=[]
for design in designs:
    coll=bpy.data.collections.new(f"{design['id']:02d} {design['name']}");gallery.children.link(coll)
    vertices=[];faces=[];indices=[];mats=[];texts=[]
    for row in design['geometry']:
        matrix=R@frame(row['cframe'])
        size=row['size']
        if 'label' in row:
            if not row['label']:continue
            cu=bpy.data.curves.new('Label','FONT');cu.body=row['label'];cu.align_x='CENTER';cu.align_y='CENTER';cu.size=.8;cu.extrude=.005
            ob=bpy.data.objects.new('Label_'+row['label'],cu);coll.objects.link(ob)
            ob.location=matrix.translation
            if row['face']=='Top':ob.location.z+=size[1]/2+.03
            elif row['face']=='Back':ob.location.y-=size[2]/2+.03;ob.rotation_euler.x=math.pi/2
            else:ob.location.y+=size[2]/2+.03;ob.rotation_euler=(math.pi/2,0,math.pi)
            ob.data.materials.append(mat(row['color'],'SmoothPlastic'));texts.append(ob)
            continue
        v,f=shape(row);offset=len(vertices)
        matrix=matrix@Matrix.Diagonal((*size,1))
        vertices.extend([tuple(matrix@Vector(p)) for p in v])
        faces.extend([tuple(offset+i for i in face) for face in f])
        material=mat(row['color'],row['material'])
        if material not in mats:mats.append(material)
        indices.extend([mats.index(material)]*len(f))
    mesh=bpy.data.meshes.new(f"Station_{design['id']:02d}_Geometry");mesh.from_pydata(vertices,[],faces);mesh.update()
    ob=bpy.data.objects.new(f"Station_{design['id']:02d}_{design['name'].replace(' ','_')}",mesh);coll.objects.link(ob)
    for m in mats:mesh.materials.append(m)
    for poly,index in zip(mesh.polygons,indices):poly.material_index=index
    bevel=ob.modifiers.new('Soft block edges','BEVEL');bevel.width=.08;bevel.segments=1
    bevel.affect='EDGES'
    # Export selection before moving the model into the gallery grid.
    bpy.ops.object.select_all(action='DESELECT')
    for x in [ob]+texts:x.select_set(True)
    bpy.context.view_layer.objects.active=ob
    # Curve labels are converted on export so the text is part of the mesh asset.
    for text in texts:
        bpy.context.view_layer.objects.active=text
        bpy.ops.object.convert(target='MESH')
        text.select_set(False)
    ob.select_set(True)
    for text in texts:text.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.fbx(filepath=str(OUT/f"Style_{design['id']:02d}.fbx"),use_selection=True,
        object_types={'MESH'},axis_forward='-Z',axis_up='Y',bake_anim=False,add_leaf_bones=False)
    model_objects.append((design,coll,[ob]+texts))
    stats.append({'id':design['id'],'name':design['name'],'native_parts':sum('label' not in r for r in design['geometry']),
                  'base_mesh_triangles':sum(len(f)-2 for f in faces)})

studio=bpy.data.collections.new('Studio');scene.collection.children.link(studio)
def studio_move(ob):
    for c in list(ob.users_collection):c.objects.unlink(ob)
    studio.objects.link(ob)
bpy.ops.mesh.primitive_plane_add(size=1000,location=(0,0,.1));floor=bpy.context.object;studio_move(floor)
floor.data.materials.append(mat((.78,.84,.92),'SmoothPlastic'))
world=bpy.data.worlds.new('Studio World');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.65,.76,.95,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.65;scene.world=world
bpy.ops.object.light_add(type='SUN',location=(-30,-40,70));sun=bpy.context.object;studio_move(sun)
sun.rotation_euler=(math.radians(25),math.radians(-25),math.radians(-25));sun.data.energy=2.5
bpy.ops.object.light_add(type='AREA',location=(0,-35,45));light=bpy.context.object;studio_move(light)
light.data.energy=10000;light.data.shape='DISK';light.data.size=40
light.rotation_euler=(Vector((0,0,0))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;studio_move(cam);scene.camera=cam
cam.data.type='ORTHO';cam.data.ortho_scale=56
cam.location=(37,-60,50);cam.rotation_euler=(Vector((0,0,4))-cam.location).to_track_quat('-Z','Y').to_euler()
engines={e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}
scene.render.engine='BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.35
scene.render.resolution_x=1100;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
for design,coll,objs in model_objects:
    for _,other,_ in model_objects:other.hide_render=other!=coll
    scene.render.filepath=str(OUT/f"Built_{design['id']:02d}.png")
    bpy.ops.render.render(write_still=True)
for i,(design,coll,objs) in enumerate(model_objects):
    coll.hide_render=False
    offset=Vector(((i%4)*30, (i//4)*57,0))
    for ob in objs:ob.location+=offset
cam.location=(200,-150,220);cam.rotation_euler=(Vector((45,110,4))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=290
scene.render.resolution_x=1600;scene.render.resolution_y=1300
scene.render.filepath=str(OUT/'Built_All20.png');bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'ShootingStations_20.blend'))
(OUT/'ModelStats.json').write_text(json.dumps(stats,indent=2),encoding='utf-8')
print('STATION_ASSETS_20_DONE')
