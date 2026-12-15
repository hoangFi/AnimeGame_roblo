"""
Blender (headless): import mesh phu kien cua Buck, dung dau mau (tru bo goc), xuat FBX cho Roblox + render anh kiem tra.
Chay:  D:\\blender.exe -b --python tools/art/blender_buck_preview.py
"""

import math
import os

import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MESH = os.path.join(ROOT, "assets", "meshes")
R = 0.6

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def mat(name, rgb, alpha=1.0, rough=0.6):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    if alpha < 1:
        bsdf.inputs["Alpha"].default_value = alpha
    return m


def srgb(h):
    h = h.lstrip("#")
    return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))


# Dau mau: tru bo goc (gan dung dau Roblox co dien). Roblox: Y len, -Z truoc -> Blender: Z len, -Y truoc? (OBJ import tu doi truc)
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=R, depth=1.2)
head = bpy.context.object
head.name = "HeadRef"
bev = head.modifiers.new("bevel", "BEVEL")
bev.width = 0.18
bev.segments = 6
head.data.materials.append(mat("skin", srgb("D6A076")))
bpy.ops.object.shade_smooth()

parts = {
    "buck_mustache": mat("gray", srgb("C8C8C8"), rough=0.8),
    "buck_hairring": mat("hair", srgb("D2D2D2"), rough=0.85),
    "buck_goggles": mat("frame", srgb("2A2A2E"), rough=0.4),
    "buck_lens": mat("lens", srgb("8FD3FF"), alpha=0.55, rough=0.1),
}
imported = []
for name, material in parts.items():
    bpy.ops.wm.obj_import(filepath=os.path.join(MESH, name + ".obj"), forward_axis="NEGATIVE_Z", up_axis="Y")
    obj = bpy.context.selected_objects[0]
    obj.name = name
    obj.data.materials.clear()
    obj.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    imported.append(obj)
    # FBX tung phu kien (1 mesh / file, dung yeu cau rigid accessory)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(filepath=os.path.join(MESH, name + ".fbx"), use_selection=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", add_leaf_bones=False, bake_anim=False, path_mode="COPY",
                             embed_textures=True)

# Den + camera: 3 goc
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
scene.render.resolution_x = 520
scene.render.resolution_y = 520
scene.render.film_transparent = False
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.82, 0.84, 0.88, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
scene.world = world
bpy.ops.object.light_add(type="SUN", location=(2, -3, 4))
bpy.context.object.data.energy = 3.5
bpy.context.object.rotation_euler = (math.radians(50), 0, math.radians(30))

bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam
cam.data.lens = 60


def shoot(name, loc):
    cam.location = loc
    direction = -cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(MESH, "_preview_" + name + ".png")
    bpy.ops.render.render(write_still=True)


from mathutils import Vector  # noqa: E402

shoot("front", Vector((0.0, 4.2, 0.3)))
shoot("three_quarter", Vector((2.8, 3.0, 0.9)))
shoot("back", Vector((-2.2, -3.5, 1.2)))
print("[blender] done")
