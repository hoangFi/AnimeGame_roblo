"""Doc thong tin .glb (chi doc JSON chunk, khong thuc thi gi): giay phep, tac gia, nguon, mesh, so tam giac, kich thuoc.
Chay:  python -I tools/art/inspect_glb.py <file.glb> [...]
"""
import json
import struct
import sys


def inspect(path):
    with open(path, "rb") as f:
        head = f.read(12)
        magic, ver, total = struct.unpack("<4sII", head)
        if magic != b"glTF":
            return {"file": path, "error": "khong phai glb (magic=%r)" % magic}
        clen, ctype = struct.unpack("<II", f.read(8))
        j = json.loads(f.read(clen))
    asset = j.get("asset", {})
    ex = asset.get("extras", {})
    acc = j.get("accessors", [])
    meshes = []
    tris_total = 0
    for mi, m in enumerate(j.get("meshes", [])):
        tris = 0
        bmin = bmax = None
        for p in m.get("primitives", []):
            if "indices" in p:
                tris += acc[p["indices"]]["count"] // 3
            pa = acc[p["attributes"]["POSITION"]]
            if "min" in pa:
                bmin = pa["min"] if bmin is None else [min(a, b) for a, b in zip(bmin, pa["min"])]
                bmax = pa["max"] if bmax is None else [max(a, b) for a, b in zip(bmax, pa["max"])]
        tris_total += tris
        meshes.append({"name": m.get("name"), "tris": tris, "bmin": bmin, "bmax": bmax})
    return {
        "file": path, "size": total,
        "title": ex.get("title"), "author": ex.get("author"), "license": ex.get("license"), "source": ex.get("source"),
        "nodes": len(j.get("nodes", [])), "meshes": len(meshes), "tris_total": tris_total,
        "materials": len(j.get("materials", [])), "images": len(j.get("images", [])), "mesh_list": meshes[:12],
    }


if __name__ == "__main__":
    for p in sys.argv[1:]:
        r = inspect(p)
        print(json.dumps(r, ensure_ascii=True, indent=1))
