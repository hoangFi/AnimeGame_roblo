"""
Mo phong dang dung cho dac biet (vd. khi dot chong tay) de xem truoc trong Blender: doc assets/ballers/<key>/obj,
xoay tung khuc quanh khop R15 uoc luong (cast_generic.gorilla_pose_point), ghi ra assets/ballers/<key>_pose/.
Chay:  python tools/art/pose_preview.py b063 [crouch tilt arm elbow spread head]
Roi:   D:\\blender.exe -b --python tools/art/blender_cast.py -- <tag> <key>_pose
"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_generic as CG  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
key = sys.argv[1]
pose = dict(CG.GORILLA_IDLE)
for k, val in zip(("crouch", "tilt", "arm", "elbow", "spread", "head"), sys.argv[2:]):
    pose[k] = float(val)
src = os.path.join(ROOT, "assets", "ballers", key)
dst = src + "_pose"
os.makedirs(os.path.join(dst, "obj"), exist_ok=True)
for f in os.listdir(src):
    if f.endswith(".png"):
        shutil.copy(os.path.join(src, f), dst)
info = json.load(open(os.path.join(src, "info.json")))
info["name"] += " (pose)"
json.dump(info, open(os.path.join(dst, "info.json"), "w"))
lows = {}
for f in os.listdir(os.path.join(src, "obj")):
    path = os.path.join(src, "obj", f)
    if f.endswith(".mtl"):
        shutil.copy(path, os.path.join(dst, "obj", f))
        continue
    if not f.endswith(".obj"):
        continue
    part = f[:-4]
    pp = "Head" if part == "Hair" else part
    out = []
    for line in open(path):
        if line.startswith("v "):
            p = tuple(float(x) for x in line.split()[1:4])
            q = CG.gorilla_pose_point(pp, p, pose)
            lows[part] = min(lows.get(part, 9), q[1])
            out.append("v %.5f %.5f %.5f\n" % q)
        elif line.startswith("vn "):
            n = tuple(float(x) for x in line.split()[1:4])
            q = CG.gorilla_pose_point(pp, n, pose, is_n=True)
            out.append("vn %.5f %.5f %.5f\n" % q)
        else:
            out.append(line)
    open(os.path.join(dst, "obj", f), "w").writelines(out)
print("thap nhat: tay %.2f / %.2f, chan %.2f / %.2f (dat = -3.19)" % (
    lows.get("RightHand", 9), lows.get("LeftHand", 9), lows.get("RightFoot", 9), lows.get("LeftFoot", 9)))
