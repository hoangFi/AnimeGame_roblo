"""Verify exported files with Blender, independently of the authoring scene."""
import json
import math
from pathlib import Path

import bpy

OUT = Path(__file__).resolve().parents[2] / "assets/exports/RhinoBaller"
results = {}
for filename in ("RhinoBaller_Rigged.fbx", "RhinoBaller.gltf"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if filename.endswith("fbx"):
        bpy.ops.import_scene.fbx(filepath=str(OUT / filename))
    else:
        bpy.ops.import_scene.gltf(filepath=str(OUT / filename))
    rigs = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    # Blender's glTF importer adds an Icosphere object for bone display.
    bone_shapes = {bone.custom_shape for rig in rigs for bone in rig.pose.bones if bone.custom_shape}
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in bone_shapes]
    assert len(meshes) == 15, (filename, len(meshes))
    assert len(rigs) == 1 and len(rigs[0].data.bones) == 16
    triangles = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
    assert triangles == 600, triangles
    for obj in meshes:
        assert obj.data.uv_layers and obj.data.materials
        assert any(m.type == "ARMATURE" for m in obj.modifiers)
        assert all(v.groups and abs(sum(g.weight for g in v.groups) - 1) < 1e-5 for v in obj.data.vertices)
        assert all(math.isfinite(c) for v in obj.data.vertices for c in v.co)
        images = [n.image for mat in obj.data.materials for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]
        assert images and all(i.packed_file or Path(bpy.path.abspath(i.filepath)).exists() for i in images)
    results[filename] = {"meshes": len(meshes), "bones": len(rigs[0].data.bones), "triangles": triangles,
                         "uv_textures_weights": "passed"}
data = json.loads((OUT / "RhinoBaller.gltf").read_text())
for resource in data.get("buffers", []) + data.get("images", []):
    assert (OUT / resource["uri"]).exists(), resource
results["RobloxStudio"] = "Not yet imported/tested in Roblox Studio"
(OUT / "Validation.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
print("RHINO_EXPORT_VALIDATED", json.dumps(results))
