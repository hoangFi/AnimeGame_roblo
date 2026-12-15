"""Three Blender concept stills, not captures of the Roblox runtime VFX."""
import math
import random
from pathlib import Path
import bpy
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/exports/RhinoSlamPreview'
OUT.mkdir(parents=True, exist_ok=True)
random.seed(34)

def mat(name, color, emission=0, alpha=1):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value = (*color, alpha)
    b.inputs['Roughness'].default_value = .8
    if emission:
        b.inputs['Emission Color'].default_value = (*color, 1)
        b.inputs['Emission Strength'].default_value = emission
    return m

def box(name, location, size, material):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    o = bpy.context.object
    o.name = name
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    return o

def path(name, points, radius, material):
    c = bpy.data.curves.new(name, 'CURVE')
    c.dimensions = '3D'
    c.bevel_depth, c.bevel_resolution = radius, 0
    s = c.splines.new('POLY')
    s.points.add(len(points)-1)
    for p, co in zip(s.points, points): p.co = (*co, 1)
    o = bpy.data.objects.new(name, c)
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(material)
    return o

def circle(name, center, radius, thickness, material):
    return path(name, [(center[0]+radius*math.cos(i*math.tau/64), center[1]+radius*math.sin(i*math.tau/64), center[2]) for i in range(65)], thickness, material)

def aim(rig, name, target):
    b = rig.pose.bones[name]
    head = b.head.copy()
    local_target = rig.matrix_world.inverted() @ Vector(target)
    rotation = (local_target-head).to_track_quat('Y','Z').to_matrix().to_4x4()
    b.matrix = Matrix.Translation(head) @ rotation
    bpy.context.view_layer.update()

for index, title in enumerate(('01_Dunk', '02_Landing', '03_CraterCloseup')):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT/'assets/exports/RhinoBaller/RhinoBaller.blend'))
    scene = bpy.context.scene
    rig = bpy.data.objects['RhinoRig']
    rig.location.z = 3.192 + (2.3 if index == 0 else 0)
    bpy.context.view_layer.update()
    grey = mat('Court Asphalt', (.12,.16,.21))
    dark = mat('Deep fracture', (.012,.016,.022))
    rockmat = mat('Broken asphalt', (.2,.24,.28))
    white = mat('Court paint', (.9,.94,1))
    gold = mat('Impact amber', (1,.42,.025), 4)
    orange = mat('Ball orange', (.95,.24,.018))
    metal = mat('Hoop support', (.065,.075,.09))
    red = mat('Rim orange', (1,.15,.025))
    floor = next(o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Plane'))
    floor.location.z = -.025
    floor.data.materials.clear()
    floor.data.materials.append(grey)
    # Court markings, a restrained backdrop, and an actual hoop silhouette.
    for x in (-8,8): path('Sideline', [(x,-12,.005),(x,14,.005)], .035, white)
    path('Key', [(-3.5,12,.008),(-3.5,1,.008),(3.5,1,.008),(3.5,12,.008)], .04, white)
    circle('FreeThrow', (0,1,.009), 3.5, .035, white)
    box('Backboard', (0,4.5,8), (5,.18,3), white)
    path('Target square', [(-1,4.38,7),(-1,4.38,8.2),(1,4.38,8.2),(1,4.38,7)], .06, red)
    box('Pole', (0,5.2,4), (.32,.4,8), metal)
    rim = (0,3.1,7)
    circle('Hoop rim', rim, 1.05, .085, red)
    for i in range(12):
        a=i*math.tau/12
        path('Net', [(1.05*math.cos(a),3.1+1.05*math.sin(a),7),(.65*math.cos(a+.25),3.1+.65*math.sin(a+.25),5.65)], .025, white)
    circle('Net bottom', (0,3.1,5.65), .65, .025, white)
    if index == 0:
        for side, sign in (('Left',-1),('Right',1)):
            aim(rig,side+'UpperArm',(sign*.85,1,7.3))
            aim(rig,side+'LowerArm',(sign*.35,2.7,8))
            aim(rig,side+'Hand',(sign*.25,3,7.3))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=.68, location=(0,2.65,7.55))
        ball=bpy.context.object
        ball.name='Dunk basketball'
        ball.data.materials.append(orange)
        for rot in (0,math.pi/2):
            seam=circle('Ball seam',(0,0,0),.688,.022,dark)
            seam.rotation_euler.x=rot
            seam.location=ball.location
        circle('Dunk shock ring',rim,1.75,.065,gold)
        for i in range(14):
            a=i*math.tau/14
            path('Dunk sparks',[(math.cos(a)*1.5,3.1+math.sin(a)*1.5,7),(math.cos(a)*2.4,3.1+math.sin(a)*2.4,7+random.uniform(-.5,.5))],.035,gold)
    else:
        # Crouched upper-body silhouette; this remains a concept still.
        for side, sign in (('Left',-1),('Right',1)):
            aim(rig,side+'UpperArm',(sign*1.75,.6,2.7))
            aim(rig,side+'LowerArm',(sign*1.5,1.2,1.9))
        # A dark inset sits on the unmodified floor; lifted chunks imply depth.
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=2.65, depth=.025, location=(0,0,.015))
        bpy.context.object.name='Visual crater inset'
        bpy.context.object.data.materials.append(dark)
        for i in range(18):
            a=i*math.tau/18
            o=box('Raised crater rim',(math.cos(a)*2.7,math.sin(a)*2.7,.14), (random.uniform(.6,1.1),random.uniform(.65,1.1),.42), rockmat)
            o.rotation_euler=(random.uniform(-.35,.35),random.uniform(-.35,.35),a)
        for i in range(10):
            a=i*math.tau/10
            points=[]
            for j in range(6):
                r=1+j*.85
                aa=a+random.uniform(-.07,.07)
                points.append((math.cos(aa)*r,math.sin(aa)*r,.045))
            path('Radial crack',points,.045,dark)
            p=points[3]
            path('Branch fracture',[p,(p[0]+math.cos(a+.55)*1.3,p[1]+math.sin(a+.55)*1.3,.045)],.026,dark)
        if index == 1:
            circle('Landing shockwave',(0,0,.09),4.8,.055,gold)
            for i in range(22):
                a=random.uniform(0,math.tau); r=random.uniform(2.8,4.4)
                o=box('Flying debris',(math.cos(a)*r,math.sin(a)*r,random.uniform(.4,2.3)),(.22,.27,.24),rockmat)
                o.rotation_euler=(a,1,2)
            # Low-poly dust puffs, kept away from face and jersey.
            dust=mat('Dust',( .42,.36,.27))
            for i in range(9):
                a=i*math.tau/9
                bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=random.uniform(.25,.5),location=(math.cos(a)*3.5,math.sin(a)*3.5,.3))
                o=bpy.context.object; o.name='Dust puff'; o.scale.z=.6; o.data.materials.append(dust)
    cam=scene.camera
    cam.data.ortho_scale=14 if index==0 else (13 if index==1 else 10.5)
    target=Vector((0,1.3,4)) if index==0 else Vector((0,0,2.1 if index==1 else .9))
    cam.location=((18,8,12) if index==0 else ((18,7,13) if index==1 else (15,5,16)))
    cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.resolution_x,scene.render.resolution_y=1280,900
    scene.render.filepath=str(OUT/(title+'.png'))
    # Saved scene includes a clear provenance note in Blender's Text Editor.
    text=bpy.data.texts.new('ABOUT_PREVIEW.txt')
    text.write('Blender concept still for Rhino Slam. Not a Roblox Studio screenshot.\nRuntime module: src/ReplicatedStorage/Shared/RhinoVFX.lua\n')
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(title+'.blend')))
    bpy.ops.render.render(write_still=True)
print('RHINO_SLAM_PREVIEWS_DONE')
