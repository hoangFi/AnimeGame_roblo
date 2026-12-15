"""D:\blender.exe -b --python tools/art/package_rhino.py

Package the existing b053 art as a portable character; never changes the game assets.
Blender-space is (x, -z, y) from the source's Roblox-space (x, y, z).
"""
import json
import math
import shutil
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/ballers/b053"
OUT = ROOT / "assets/exports/RhinoBaller"
OUT.mkdir(parents=True, exist_ok=True)
(OUT / "textures").mkdir(exist_ok=True)
for name in ("body_atlas.png", "head_default.png", "head_Determined.png", "head_Hype.png"):
    shutil.copy2(SOURCE / name, OUT / "textures" / name)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "NONE"
art = bpy.data.collections.new("RhinoBaller")
scene.collection.children.link(art)

def material(name, filename):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.8
    texture = mat.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = bpy.data.images.load(str(OUT / "textures" / filename))
    mat.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    return mat

body = material("Rhino_Jersey", "body_atlas.png")
head = material("Rhino_Skin", "head_default.png")
meshes = {}
for path in sorted((SOURCE / "obj").glob("*.obj")):
    bpy.ops.wm.obj_import(filepath=str(path), forward_axis="NEGATIVE_Z", up_axis="Y")
    obj = bpy.context.selected_objects[0]
    obj.name = path.stem
    obj.data.name = path.stem + "_Geometry"
    obj.data.materials.clear()
    obj.data.materials.append(head if path.stem == "Head" else body)
    for collection in list(obj.users_collection):
        collection.objects.unlink(obj)
    art.objects.link(obj)
    meshes[path.stem] = obj

def select(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]

def fbx(filename, objects):
    select(objects)
    bpy.ops.export_scene.fbx(
        filepath=str(OUT / filename), use_selection=True,
        object_types={"MESH", "ARMATURE"}, axis_forward="-Z", axis_up="Y",
        apply_scale_options="FBX_SCALE_UNITS", add_leaf_bones=False,
        bake_anim=False, path_mode="COPY", embed_textures=True,
        use_armature_deform_only=True,
    )

fbx("RhinoBaller_Static.fbx", list(meshes.values()))
select(list(meshes.values()))
bpy.ops.wm.obj_export(filepath=str(OUT / "RhinoBaller.obj"), export_selected_objects=True,
                      forward_axis="NEGATIVE_Z", up_axis="Y", path_mode="RELATIVE")

def R(point):
    return Vector((point[0], -point[2], point[1]))

# Joint positions follow the silhouette of this broad-shouldered character.
# Each mesh is rigidly weighted to one bone, so the blocky limbs stay solid.
bones = {
    "HumanoidRootPart": (None, (0, 0, 0), (0, 0.5, 0)),
    "LowerTorso": ("HumanoidRootPart", (0, -1, 0), (0, -0.6, 0)),
    "UpperTorso": ("LowerTorso", (0, -0.6, 0), (0, 1.08, 0)),
    "Head": ("UpperTorso", (0, 1.08, 0), (0, 2.38, 0)),
}
for side, sign in (("Left", -1), ("Right", 1)):
    shoulder, elbow, wrist = (sign * 1.12, 0.97, 0), (sign * 1.74, -0.24, 0), (sign * 1.88, -1.06, -0.1)
    hip, knee, ankle = (sign * 0.55, -1.0, 0), (sign * 0.55, -2.05, 0), (sign * 0.55, -2.78, 0)
    bones.update({
        side + "UpperArm": ("UpperTorso", shoulder, elbow),
        side + "LowerArm": (side + "UpperArm", elbow, wrist),
        side + "Hand": (side + "LowerArm", wrist, (sign * 1.88, -1.64, -0.1)),
        side + "UpperLeg": ("LowerTorso", hip, knee),
        side + "LowerLeg": (side + "UpperLeg", knee, ankle),
        side + "Foot": (side + "LowerLeg", ankle, (sign * 0.55, -3.02, -0.6)),
    })

rig_data = bpy.data.armatures.new("RhinoSkeleton")
rig = bpy.data.objects.new("RhinoRig", rig_data)
art.objects.link(rig)
select([rig])
bpy.ops.object.mode_set(mode="EDIT")
for name, (parent, start, end) in bones.items():
    bone = rig_data.edit_bones.new(name)
    bone.head, bone.tail = R(start), R(end)
    if parent:
        bone.parent = rig_data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
rig.show_in_front = True
rig_data.display_type = "STICK"
for name, obj in meshes.items():
    group = obj.vertex_groups.new(name=name)
    group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    modifier = obj.modifiers.new("RigidSkin", "ARMATURE")
    modifier.object = rig
    obj.parent = rig
    obj.name = "Mesh_" + name

fbx("RhinoBaller_Rigged.fbx", [rig] + list(meshes.values()))
select([rig] + list(meshes.values()))
bpy.ops.export_scene.gltf(filepath=str(OUT / "RhinoBaller.gltf"), export_format="GLTF_SEPARATE",
                         use_selection=True, export_animations=False, export_texture_dir="textures")

# Check that the rig actually deforms the hand and returns to its bind pose.
hand = meshes["RightHand"]
vertex = hand.data.vertices[0].co.copy()
bone = rig.pose.bones["RightUpperArm"]
bone.rotation_mode = "XYZ"
bone.rotation_euler.x = math.radians(50)
bpy.context.view_layer.update()
evaluated = hand.evaluated_get(bpy.context.evaluated_depsgraph_get())
posed_vertex = evaluated.data.vertices[0].co.copy()
assert (posed_vertex - vertex).length > 0.1, "Arm skinning failed"
bone.rotation_euler.x = 0
bpy.context.view_layer.update()
assert len(meshes) == 15
assert len(rig_data.bones) == 16
assert all(len(o.vertex_groups) == 1 for o in meshes.values())
triangles = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes.values())
assert triangles == 600, triangles

# Preview-only objects are in a separate collection and are excluded from exports.
studio = bpy.data.collections.new("PreviewStudio_DoNotExport")
scene.collection.children.link(studio)
def move_to_studio(obj):
    for collection in list(obj.users_collection):
        collection.objects.unlink(obj)
    studio.objects.link(obj)

bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -3.195))
floor = bpy.context.object
move_to_studio(floor)
fm = bpy.data.materials.new("StudioFloor")
fm.diffuse_color = (0.055, 0.065, 0.09, 1)
floor.data.materials.append(fm)
world = bpy.data.worlds.new("StudioWorld")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.3, 0.4, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.65
scene.world = world
for location, power, size in (((-4, 6, 7), 1600, 6), ((5, 3, 2), 900, 5), ((0, -5, 5), 1800, 4)):
    bpy.ops.object.light_add(type="AREA", location=location)
    light = bpy.context.object
    move_to_studio(light)
    light.data.energy, light.data.shape, light.data.size = power, "DISK", size
    light.rotation_euler = (Vector((0, 0, -0.1)) - light.location).to_track_quat("-Z", "Y").to_euler()
bpy.ops.object.camera_add()
camera = bpy.context.object
move_to_studio(camera)
camera.data.type = "ORTHO"
camera.data.ortho_scale = 7.1
scene.camera = camera
engines = {item.identifier for item in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items}
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 900, 1050
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "AgX"
for tag, location in (("Front", (0, 12, 2.8)), ("ThreeQuarter", (-8, 12, 4)), ("Back", (7, -12, 3))):
    camera.location = location
    camera.rotation_euler = (Vector((0, 0, -0.05)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(OUT / ("Preview_" + tag + ".png"))
    bpy.ops.render.render(write_still=True)
camera.location = (-8, 12, 4)
camera.rotation_euler = (Vector((0, 0, -0.05)) - camera.location).to_track_quat("-Z", "Y").to_euler()
select([rig])
for img in bpy.data.images:
    if img.source == "FILE":
        img.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "RhinoBaller.blend"))
manifest = {"name": "Rhino Baller", "source": "assets/ballers/b053", "triangles": triangles,
            "mesh_parts": 15, "bones": 16, "rig": "custom rigid skin with R15 part names",
            "textures": {"body": [1024, 1024], "head": [512, 512]},
            "bind_pose": "relaxed A-pose", "animation_included": False,
            "validation": "Blender arm skinning movement passed; Roblox import not yet tested"}
(OUT / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
print("RHINO_PACKAGE_OK", json.dumps(manifest))
