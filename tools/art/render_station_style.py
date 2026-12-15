"""Render 1 kieu san slot tu hinh hoc that cua game (assets/exports/StationModels_20/station_geometry.json,
do tools/build_plot_offline.py xuat ra tu ShootingStation.lua) -> xem truoc dung nhu Part trong Roblox.

Chay:  D:\\blender.exe -b --python tools/art/render_station_style.py -- <styleId> [out.png]
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SID = int(args[0]) if args else 1
OUTP = Path(args[1]) if len(args) > 1 else ROOT / "assets/plotkit/_preview" / ("station_%02d.png" % SID)
designs = json.loads((ROOT / "assets/exports/StationModels_20/station_geometry.json").read_text(encoding="utf-8"))
design = next(d for d in designs if d["id"] == SID)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
RB = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender
MATS = {}


def mat(rgb, kind):
    key = (tuple(round(v, 4) for v in rgb), kind)
    if key not in MATS:
        m = bpy.data.materials.new("m%d" % len(MATS))
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        lin = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb]
        b.inputs["Base Color"].default_value = (*lin, 1)
        b.inputs["Roughness"].default_value = .55 if kind == "Metal" else .85
        if kind == "Neon":
            b.inputs["Emission Color"].default_value = (*lin, 1)
            b.inputs["Emission Strength"].default_value = 2
        MATS[key] = m
    return MATS[key]


def frame(c):
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


CUBE = [(-.5, -.5, -.5), (.5, -.5, -.5), (.5, .5, -.5), (-.5, .5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (.5, .5, .5), (-.5, .5, .5)]
CUBE_F = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)]


def shape(row):
    if row["shape"] == "Ball":
        v = [(.5 * math.sin(i * math.pi / 8) * math.cos(j * math.tau / 16), .5 * math.cos(i * math.pi / 8),
              .5 * math.sin(i * math.pi / 8) * math.sin(j * math.tau / 16)) for i in range(9) for j in range(16)]
        f = [(i * 16 + j, i * 16 + (j + 1) % 16, (i + 1) * 16 + (j + 1) % 16, (i + 1) * 16 + j) for i in range(8) for j in range(16)]
        return v, f, True
    if row["shape"] == "Cylinder":
        v = [(x, .5 * math.cos(i * math.tau / 16), .5 * math.sin(i * math.tau / 16)) for x in (-.5, .5) for i in range(16)]
        f = [tuple(reversed(range(16))), tuple(range(16, 32))] + [(i, (i + 1) % 16, (i + 1) % 16 + 16, i + 16) for i in range(16)]
        return v, f, False
    if row["class"] == "WedgePart":
        return [CUBE[i] for i in (0, 1, 4, 5, 6, 7)], [(0, 2, 3, 1), (2, 5, 4, 3), (0, 1, 4, 5), (0, 5, 2), (1, 3, 4)], False
    return CUBE, CUBE_F, False


for i, row in enumerate(design["geometry"]):
    M = RB @ frame(row["cframe"])
    if "label" in row:
        if not row["label"] or row["face"] not in ("Back", "Front"):
            continue
        sx, sy, sz = row["size"]
        nz = .5 * sz + .02 if row["face"] == "Back" else -.5 * sz - .02
        bpy.ops.object.text_add()
        t = bpy.context.object
        t.data.body = row["label"]
        t.data.align_x, t.data.align_y = "CENTER", "CENTER"
        t.data.size = sy * .85
        t.data.extrude = .01
        fp = Path("C:/Windows/Fonts/ariblk.ttf")
        if fp.exists():
            t.data.font = bpy.data.fonts.load(str(fp), check_existing=True)
        # chu nam tren mat phang XY cua Part, mat chu huong +Z (Back) hoac -Z (Front) Roblox
        rot = Matrix.Rotation(0 if row["face"] == "Back" else math.pi, 4, "Y")
        t.matrix_world = M @ Matrix.Translation((0, 0, nz)) @ rot
        t.data.materials.append(mat(row["color"], "Plastic"))
        continue
    if row.get("transparency", 0) >= 1:
        continue
    v, f, smooth = shape(row)
    S = Matrix.Diagonal((*row["size"], 1))
    me = bpy.data.meshes.new("p%d" % i)
    me.from_pydata([tuple((M @ S @ Vector((*p, 1)))[:3]) for p in v], [], f)
    if smooth:
        me.shade_smooth()
    o = bpy.data.objects.new(row["name"], me)
    me.materials.append(mat(row["color"], row["material"]))
    scene.collection.objects.link(o)

world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.70, 0.86, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
scene.world = world
bpy.ops.object.light_add(type="SUN")
sun = bpy.context.object
sun.data.energy = 2.6
sun.data.angle = math.radians(8)
sun.rotation_euler = (RB.to_3x3() @ Vector((0.55, -1.0, -0.3))).to_track_quat("-Z", "Y").to_euler()
bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, 0))
bpy.context.object.data.materials.append(mat((0.78, 0.83, 0.92), "Plastic"))
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 1448, 1086


def shoot(eye, at, lens, path):
    e, a = RB.to_3x3() @ Vector(eye), RB.to_3x3() @ Vector(at)
    cam.location = e
    cam.data.lens = lens
    cam.rotation_euler = (a - e).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


# toa do Roblox cua station: mat truoc +Z (o nem z=16.2), ro o -Z
shoot((-19, 36, 56), (1.5, 2.5, -1.5), 40, OUTP)
shoot((0, 16, 44), (0, 4, 0), 30, OUTP.with_name(OUTP.stem + "_front.png"))
shoot((-9, 11, -2), (0.5, 3.2, -20), 30, OUTP.with_name(OUTP.stem + "_back.png"))  # can cuoi san
shoot((-8, 7, 34), (0, 1.2, 19), 30, OUTP.with_name(OUTP.stem + "_frontclose.png"))  # can mat truoc
print("[station] wrote", OUTP)
