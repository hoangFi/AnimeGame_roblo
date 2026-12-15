"""Reference-based Waddle rebuild, independent from b051 and duck assets."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/exports/DuckBaller_v2'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
COLORS=['yellow','wing','orange','bill','mouth','cheek','black','white','sole']
material=bpy.data.materials.new('Duck_Atlas')
material.use_nodes=True
shader=material.node_tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.72
tex=material.node_tree.nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(OUT/'Duck_Atlas.png'))
material.node_tree.links.new(tex.outputs['Color'],shader.inputs['Base Color'])
parts={}

def uv_color(obj,color):
    if not obj.data.uv_layers: obj.data.uv_layers.new()
    i=COLORS.index(color)
    for p in obj.data.uv_layers.active.data: p.uv=((i*100+48)/1024,1-695/1024)
    obj.data.materials.clear();obj.data.materials.append(material)

def cube(part,loc,size,color='yellow',bevel=.025,rotation=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object;o.name=part+'_detail'
    o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    uv_color(o,color)
    if bevel:
        b=o.modifiers.new('Small bevel','BEVEL');b.width=bevel;b.segments=1
        bpy.ops.object.modifier_apply(modifier=b.name)
    o.rotation_euler.y=rotation
    parts.setdefault(part,[]).append(o)
    return o

def prism(part,outline,y0,y1,color='yellow',bevel=.02):
    # X/Z silhouette extruded in depth. Used for wing feathers and lower bill.
    n=len(outline)
    verts=[(x,y,z) for y in (y0,y1) for x,z in outline]
    faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh=bpy.data.meshes.new(part+'_shape');mesh.from_pydata(verts,[],faces);mesh.update()
    o=bpy.data.objects.new(part+'_detail',mesh);scene.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
    uv_color(o,color)
    if bevel:
        b=o.modifiers.new('Edge bevel','BEVEL');b.width=bevel;b.segments=1
        bpy.ops.object.modifier_apply(modifier=b.name)
    parts.setdefault(part,[]).append(o)
    return o

# Torso and shorts establish the compact toy silhouette of the supplied concept.
torso=cube('UpperTorso',(0,0,3.65),(2.38,1.18,2.02),'yellow',0)
for face in torso.data.polygons:
    if abs(face.normal.y)>.9:
        for loop in face.loop_indices:
            p=torso.data.vertices[torso.data.loops[loop].vertex_index].co
            local_u=.5-p.x/2.38 if face.normal.y>0 else .5+p.x/2.38
            torso.data.uv_layers.active.data[loop].uv=((local_u+(0 if face.normal.y>0 else 1))*.5,.5+(p.z/2.02+.5)*.5)
b=torso.modifiers.new('Subtle torso bevel','BEVEL');b.width=.025;b.segments=1
bpy.context.view_layer.objects.active=torso;bpy.ops.object.modifier_apply(modifier=b.name)
cube('LowerTorso',(0,-.01,2.34),(2.22,1.12,.60),'yellow')
for side,s in [('Left',-1),('Right',1)]:
    # Thighs are shorts; legs remain separated and short, no human socks or fists.
    prism(side+'UpperLeg',[(s*x,z) for x,z in [(.05,2.44),(1.1,2.44),(1.26,1.51),(.13,1.51)]],-.575,.575,'yellow',.025)
    prism(side+'UpperLeg',[(s*x,z) for x,z in [(.13,1.64),(1.24,1.64),(1.28,1.48),(.13,1.48)]],-.59,.59,'orange',.02)
    cube(side+'LowerLeg',(s*.68,-.03,.99),(.87,.83,.89),'yellow',.025,rotation=s*.025)
    cube(side+'Foot',(s*.7,.04,.48),(.91,.94,.16),'orange',.02)
    cube(side+'Foot',(s*.7,.23,.24),(1.12,1.38,.37),'orange',.035)
    # Three overlapping feather slabs hang diagonally downwards, as in the reference.
    def wing(part,coords,y0,y1,col='wing'):
        return prism(side+part,[(s*(x-.2),z) for x,z in coords],y0,y1,col,.025)
    cube(side+'UpperArm',(s*1.16,0,4.2),(.32,.94,.7),'yellow',.025)
    wing('UpperArm',[(1.25,4.54),(1.97,4.5),(2.29,3.73),(1.57,3.48)],-.5,.52)
    wing('LowerArm',[(1.44,3.99),(2.0,3.97),(2.27,3.05),(1.59,2.9)],-.4,.45)
    wing('LowerArm',[(1.52,3.55),(2.03,3.55),(2.16,2.77),(1.64,2.65)],-.3,.52)
    wing('Hand',[(1.6,2.95),(2.12,2.92),(2.02,2.48),(1.83,2.39),(1.6,2.52)],-.24,.47)

cube('Head',(0,0,5.49),(1.97,1.48,1.66),'yellow',.045)
for s in (-1,1):
    cube('Head',(s*.42,.755,5.76),(.24,.045,.32),'black',.008)
    cube('Head',(s*.42-.035,.785,5.83),(.067,.015,.082),'white',.002)
    cube('Head',(s*.91,.8,5.19),(.4,.24,.43),'cheek',.05)
# Bill overhang plus a trapezoid orange lower jaw, inset red mouth cavity.
cube('Head',(0,.95,5.38),(1.26,.57,.27),'bill',.025)
prism('Head',[(-.51,5.29),(.51,5.29),(.38,4.88),(-.38,4.88)],.83,1.06,'orange',.015)
prism('Head',[(-.37,5.24),(.37,5.24),(.27,5.0),(-.27,5.0)],1.065,1.075,'mouth',.005)
# Three sculpted, angular crest feathers rather than stacked cubes.
prism('Head',[(-.37,6.25),(-.42,6.62),(-.2,6.67),(-.09,6.24)],-.12,.14,'yellow',.02)
prism('Head',[(-.12,6.27),(-.15,6.91),(.1,6.94),(.24,6.24)],-.08,.18,'wing',.02)
prism('Head',[(.1,6.27),(.19,6.53),(.4,6.49),(.25,6.24)],-.11,.13,'yellow',.02)

objects={}
for name,group in parts.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in group:o.select_set(True)
    bpy.context.view_layer.objects.active=group[0]
    bpy.ops.object.join()
    o=bpy.context.object;o.name=name
    # Normalize to a common origin before skinning; all vertices remain in place.
    scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    objects[name]=o

def select(objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
def export(name,objs):
    select(objs)
    bpy.ops.export_scene.fbx(filepath=str(OUT/name),use_selection=True,axis_forward='-Z',axis_up='Y',
        add_leaf_bones=False,bake_anim=False,path_mode='COPY',embed_textures=True,object_types={'MESH','ARMATURE'})
export('DuckBaller_Static.fbx',list(objects.values()))

bones={'HumanoidRootPart':(None,(0,0,2.6),(0,0,3)),
       'LowerTorso':('HumanoidRootPart',(0,0,2.3),(0,0,2.65)),
       'UpperTorso':('LowerTorso',(0,0,2.65),(0,0,4.66)),
       'Head':('UpperTorso',(0,0,4.66),(0,0,6.3))}
for side,s in [('Left',-1),('Right',1)]:
    bones.update({side+'UpperArm':('UpperTorso',(s*1.25,0,4.4),(s*1.67,0,3.55)),
        side+'LowerArm':(side+'UpperArm',(s*1.67,0,3.55),(s*1.8,0,2.88)),
        side+'Hand':(side+'LowerArm',(s*1.8,0,2.88),(s*1.8,0,2.4)),
        side+'UpperLeg':('LowerTorso',(s*.59,0,2.3),(s*.68,0,1.43)),
        side+'LowerLeg':(side+'UpperLeg',(s*.68,0,1.43),(s*.7,0,.5)),
        side+'Foot':(side+'LowerLeg',(s*.7,0,.5),(s*.7,.6,.2))})
ad=bpy.data.armatures.new('DuckSkeleton');rig=bpy.data.objects.new('DuckRig',ad);scene.collection.objects.link(rig)
select([rig]);bpy.ops.object.mode_set(mode='EDIT')
for name,(parent,a,b) in bones.items():
    bone=ad.edit_bones.new(name);bone.head=a;bone.tail=b
    if parent:bone.parent=ad.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT');rig.show_in_front=True
for name,o in objects.items():
    vg=o.vertex_groups.new(name=name);vg.add(list(range(len(o.data.vertices))),1,'REPLACE')
    m=o.modifiers.new('RigidSkin','ARMATURE');m.object=rig;o.parent=rig;o.name='Mesh_'+name
export('DuckBaller_Rigged.fbx',[rig]+list(objects.values()))
select([rig]+list(objects.values()))
bpy.ops.export_scene.gltf(filepath=str(OUT/'DuckBaller.gltf'),export_format='GLTF_SEPARATE',use_selection=True,export_animations=False)

triangles=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in objects.values())
assert len(objects)==15 and len(ad.bones)==16
assert all(len(o.vertex_groups)==1 and o.data.uv_layers for o in objects.values())
# Skinning movement check.
hand=objects['RightHand'];before=hand.data.vertices[0].co.copy()
rig.pose.bones['RightUpperArm'].rotation_mode='XYZ';rig.pose.bones['RightUpperArm'].rotation_euler.x=.5
bpy.context.view_layer.update()
after=hand.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.vertices[0].co.copy()
assert (after-before).length>.05
rig.pose.bones['RightUpperArm'].rotation_euler.x=0;bpy.context.view_layer.update()

floor_mat=bpy.data.materials.new('Backdrop');floor_mat.diffuse_color=(.32,.43,.64,1)
bpy.ops.mesh.primitive_plane_add(size=200);bpy.context.object.data.materials.append(floor_mat)
world=bpy.data.worlds.new('Soft studio');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.55,.68,.9,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.6;scene.world=world
for loc,power,size in [((-4,6,10),1100,5),((5,3,6),700,5),((1,-5,8),1100,4)]:
    bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size
    o.rotation_euler=(Vector((0,0,3))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=8
engines={e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}
scene.render.engine='BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.8
scene.render.resolution_x=900;scene.render.resolution_y=1100;scene.render.resolution_percentage=100
for name,loc in [('Front',(0,16,7)),('ThreeQuarter',(-8,16,8)),('Back',(8,-16,7))]:
    cam.location=loc;cam.rotation_euler=(Vector((0,0,3.45))-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(OUT/('Preview_'+name+'.png'));bpy.ops.render.render(write_still=True)
cam.location=(-8,16,8);cam.rotation_euler=(Vector((0,0,3.45))-cam.location).to_track_quat('-Z','Y').to_euler()
tex.image.pack();select([rig]);bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'DuckBaller.blend'))
(OUT/'manifest.json').write_text(json.dumps({'name':'Waddle rebuild v2','mesh_parts':15,'bones':16,'triangles':triangles,
    'rig':'Custom rigid skin; not a validated Roblox R15 avatar','animation_included':False,
    'source_assets_modified':False,'validation':'Blender skinning passed; Studio import not yet tested'},indent=2))
print('DUCK_V2_OK',triangles)
