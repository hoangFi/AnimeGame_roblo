"""R6 pose shared by the Blender preview and Studio (tools/DevArrangeAnimeImports.lua, POSE table): a list of {axis, degrees} steps,
rotated in order about the CHARACTER's axes:
R = character's right (+ : arm/leg goes forward), U = up (+ : turns toward the character's left), F = facing direction.
Blender R6 coordinates: front = -Y, Left Arm = +X -> right = -X, up = +Z, front = -Y (Roblox -> Blender (x,y,z) -> (-x,z,y), det +1, so the angle sign is kept).
Arm pivot = bone head minus 0.5 up (DevArrange ARM_PIVOT_DROP); other bones pivot at the bone head."""
import math
from mathutils import Matrix, Vector

AXIS = {'R': Vector((-1, 0, 0)), 'U': Vector((0, 0, 1)), 'F': Vector((0, -1, 0))}
ARM_PIVOT_DROP = .5


def rot(steps):
    m = Matrix.Identity(3)
    for ax, deg in steps:
        m = Matrix.Rotation(math.radians(deg), 3, AXIS[ax]) @ m
    return m


def pivot(rig, bone):
    p = rig.matrix_world @ rig.data.bones[bone].head_local
    return p - Vector((0, 0, ARM_PIVOT_DROP)) if 'Arm' in bone else p


def to_posed(rig, bone, steps, v):
    """Rest point -> posed point."""
    p = pivot(rig, bone)
    return p + rot(steps) @ (Vector(v) - p)


def to_rest(rig, bone, steps, v):
    """Posed point -> rest point (to build a mesh in the posed pose that is still skinned to the rest bone)."""
    p = pivot(rig, bone)
    return p + rot(steps).inverted() @ (Vector(v) - p)


def apply_pose(rig, pose):
    """Pose the rig for the preview (after the FBX export: the FBX keeps the rest pose, Studio poses it with DevArrange)."""
    for bone, steps in pose.items():
        pb = rig.pose.bones[bone]
        p = pivot(rig, bone)
        M = Matrix.Translation(p) @ rot(steps).to_4x4() @ Matrix.Translation(-p)
        pb.matrix = M @ pb.bone.matrix_local
    import bpy
    bpy.context.view_layer.update()
