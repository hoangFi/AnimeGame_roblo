"""Render actual Lua-built plot decor, including standalone kiosk comparison views."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Matrix,Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/exports/PlotGardenV5'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
R=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
materials={}
def mat(rgb,kind):
    key=(tuple(round(c,4) for c in rgb),kind)
    if key not in materials:
        m=bpy.data.materials.new(kind+'_'+str(len(materials)));m.use_nodes=True
        bs=m.node_tree.nodes.get('Principled BSDF')
        linear=[c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in rgb]
        bs.inputs['Base Color'].default_value=(*linear,1)
        bs.inputs['Roughness'].default_value=.74 if kind!='Metal' else .48
        if kind=='Metal':bs.inputs['Metallic'].default_value=.25
        if kind=='Neon':
            bs.inputs['Emission Color'].default_value=(*linear,1);bs.inputs['Emission Strength'].default_value=.7
        if kind in ('Wood','WoodPlanks','Concrete','Ground','Asphalt'):
            noise=m.node_tree.nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=3
            noise.inputs['Detail'].default_value=2
            geo=m.node_tree.nodes.new('ShaderNodeNewGeometry');m.node_tree.links.new(geo.outputs['Position'],noise.inputs['Vector'])
            bump=m.node_tree.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.12;bump.inputs['Distance'].default_value=.035
            m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height']);m.node_tree.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
        materials[key]=m
    return materials[key]
cube=[(-.5,-.5,-.5),(.5,-.5,-.5),(.5,.5,-.5),(-.5,.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(.5,.5,.5),(-.5,.5,.5)]
faces=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)]
def geometry(row):
    if row['shape']=='Ball':
        v=[(.5*math.sin(i*math.pi/6)*math.cos(j*math.tau/10),.5*math.cos(i*math.pi/6),.5*math.sin(i*math.pi/6)*math.sin(j*math.tau/10)) for i in range(7) for j in range(10)]
        f=[(i*10+j,i*10+(j+1)%10,(i+1)*10+(j+1)%10,(i+1)*10+j) for i in range(6) for j in range(10)]
        return v,f
    if row['shape']=='Cylinder':
        v=[(x,.5*math.cos(i*math.tau/16),.5*math.sin(i*math.tau/16)) for x in (-.5,.5) for i in range(16)]
        f=[tuple(reversed(range(16))),tuple(range(16,32))]+[(i,(i+1)%16,(i+1)%16+16,i+16) for i in range(16)]
        return v,f
    if row['class']=='WedgePart':return [cube[i] for i in (0,1,4,5,6,7)],[(0,2,3,1),(2,5,4,3),(0,1,4,5),(0,5,2),(1,3,4)]
    return cube,faces
def frame(c):return Matrix(((c[3],c[4],c[5],c[0]),(c[6],c[7],c[8],c[1]),(c[9],c[10],c[11],c[2]),(0,0,0,1)))
def build(name,path):
    coll=bpy.data.collections.new(name);scene.collection.children.link(coll)
    vertices=[];polys=[];indices=[];mats=[]
    for row in json.loads(path.read_text(encoding='utf-8')):
        local=frame(row['cframe']);size=row['size']
        if 'label' in row:
            if not row['label']:continue
            cu=bpy.data.curves.new('Text','FONT');cu.body=row['label'];cu.align_x='CENTER';cu.align_y='CENTER'
            # Text fits its actual source panel, including long fascia titles.
            cu.size=min(size[0]/max(1,len(row['label']))*1.5,size[1]*.86) if row['face']!='Top' else .8
            cu.extrude=.012
            o=bpy.data.objects.new('Text_'+cu.body,cu);coll.objects.link(o)
            if row['face']=='Front':
                basis=Matrix(((-1,0,0,0),(0,1,0,0),(0,0,-1,-size[2]/2-.03),(0,0,0,1)))
            elif row['face']=='Back':basis=Matrix.Translation(Vector((0,0,size[2]/2+.03)))
            else:basis=Matrix(((-1,0,0,0),(0,0,1,size[1]/2+.03),(0,1,0,0),(0,0,0,1)))
            o.matrix_world=R@local@basis
            o.data.materials.append(mat(row['color'],'SmoothPlastic'))
            continue
        matrix=R@local@Matrix.Diagonal((*size,1))
        v,f=geometry(row);offset=len(vertices)
        vertices.extend(tuple(matrix@Vector(p)) for p in v)
        polys.extend(tuple(offset+i for i in face) for face in f)
        m=mat(row['color'],row['material'])
        if m not in mats:mats.append(m)
        indices.extend([mats.index(m)]*len(f))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],polys);mesh.update()
    o=bpy.data.objects.new(name,mesh);coll.objects.link(o)
    for m in mats:mesh.materials.append(m)
    for poly,i in zip(mesh.polygons,indices):poly.material_index=i
    bevel=o.modifiers.new('Small part edge highlights','BEVEL');bevel.width=.045;bevel.segments=1
    return coll

plot=build('Complete Plot',OUT/'plot_geometry.json')
coach=build('Coach Kiosk',OUT/'CoachShop_geometry.json')
balls=build('Ball Upgrade Kiosk',OUT/'BasketballShop_geometry.json')
world=bpy.data.worlds.new('Garden Daylight');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.68,.79,.96,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.7;scene.world=world
bpy.ops.object.light_add(type='SUN',location=(-45,30,75));sun=bpy.context.object
sun.rotation_euler=(math.radians(28),math.radians(-20),math.radians(-35));sun.data.energy=2.6;sun.data.angle=math.radians(12)
bpy.ops.object.light_add(type='AREA',location=(-30,35,55));fill=bpy.context.object
fill.data.energy=25000;fill.data.shape='DISK';fill.data.size=50
fill.rotation_euler=(Vector((0,0,2))-fill.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.mesh.primitive_plane_add(size=600,location=(0,0,-.12));backdrop=bpy.context.object
backdrop.data.materials.append(mat((.69,.79,.9),'SmoothPlastic'))
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
engines={e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}
scene.render.engine='BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.3
def shot(name,visible,eye,target,scale,res=(1500,1100)):
    backdrop.data.materials.clear();backdrop.data.materials.append(mat((.4,.64,.26) if plot in visible else (.69,.79,.9),'SmoothPlastic'))
    for coll in (plot,coach,balls):coll.hide_render=coll not in visible
    cam.location=eye;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
    scene.render.resolution_x,scene.render.resolution_y=res;scene.render.resolution_percentage=100
    scene.render.filepath=str(OUT/(name+'.png'));bpy.ops.render.render(write_still=True)
shot('Built_BallUpgrade',[balls],(12,45,19),(0,0,5.5),34,(1400,1100))
shot('Built_Coach',[coach],(12,45,19),(0,0,5.5),34,(1400,1100))
shot('Plot_Overview',[plot],(125,175,145),(0,0,3),191,(1700,1300))
shot('Plot_Entrance',[plot],(40,145,77),(0,53,4),111,(1700,1100))
shot('Plot_Garden',[plot],(100,-115,60),(0,-65,4),126,(1600,950))
plot.hide_render=False;coach.hide_render=True;balls.hide_render=True
coach.hide_viewport=True;balls.hide_viewport=True
cam.location=(125,175,145);cam.rotation_euler=(Vector((0,0,3))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=191
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'PlotGardenV5.blend'))
print('PLOT_GARDEN_V5_RENDERED')
