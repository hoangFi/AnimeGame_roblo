"""Ghep nhieu manh .obj (tu toolbox_pack_extract.py, toa do Roblox quanh tam Handle) thanh 1 .obj trong KHONG GIAN DAU R6
(Roblox, goc = tam Head part), moi manh dat bang CFrame gan that cua no (Head.Attachment * HandleAttachment:Inverse()).
Dung khi 1 nhan vat co ca mu + toc (Lufy, Mihoke). Ket qua dung voi hair opts cf=CF_IDENTITY trong anime_r6_chars.py.

Chay: python tools/art/toolbox_merge_parts.py <out.obj> <part> [<part> ...]
  part = 'duong_dan.obj|x,y,z,r00,r01,r02,r10,r11,r12,r20,r21,r22|cu=moi,cu=moi|ymax'
         (doi ten vung/vat lieu, vd 'hair=hat,band=band'; phan cuoi co the bo trong)
         ymax (tuy chon): bo mat co tam cao hon ymax (khong gian dau) -> cat gai toc dam xuyen qua mu (Lufy)
Vung 'hair' (neu co) duoc ghi truoc -> slot vat lieu 0.
"""
import sys
from pathlib import Path


def read_obj(path):
    verts, faces, mats, cur = [], [], {}, None
    for line in Path(path).read_text().splitlines():
        t = line.split()
        if not t:
            continue
        if t[0] == 'v':
            verts.append(tuple(float(x) for x in t[1:4]))
        elif t[0] == 'usemtl':
            cur = t[1]
        elif t[0] == 'f':
            faces.append(([int(x.split('/')[0]) for x in t[1:]], cur))
    mtl = Path(path).with_suffix('.mtl')
    if mtl.exists():
        name = None
        for line in mtl.read_text().splitlines():
            t = line.split()
            if t and t[0] == 'newmtl':
                name = t[1]
            elif t and t[0] == 'Kd' and name:
                mats[name] = tuple(float(x) for x in t[1:4])
    return verts, faces, mats


def main():
    out = Path(sys.argv[1])
    all_v, all_f, colors = [], [], {}
    for spec in sys.argv[2:]:
        bits = spec.split('|')
        path, q = bits[0], [float(x) for x in bits[1].split(',')]
        ren = dict(kv.split('=') for kv in bits[2].split(',')) if len(bits) > 2 and bits[2] else {}
        ymax = float(bits[3]) if len(bits) > 3 and bits[3] else None
        P, R = q[:3], (q[3:6], q[6:9], q[9:12])
        verts, faces, mats = read_obj(path)
        base = len(all_v)
        for v in verts:
            all_v.append(tuple(P[i] + sum(R[i][j] * v[j] for j in range(3)) for i in range(3)))
        dropped = 0
        for idx, m in faces:
            if ymax is not None and sum(all_v[base + i - 1][1] for i in idx) / len(idx) > ymax:
                dropped += 1
                continue
            n = ren.get(m, m)
            all_f.append(([base + i for i in idx], n))
            colors.setdefault(n, mats.get(m, (.5, .5, .5)))
        print('PART', path, len(verts), 'verts', len(faces), 'faces', 'dropped', dropped)
    names = sorted(colors, key=lambda n: (n != 'hair', n))
    mtl = out.with_suffix('.mtl')
    mtl.write_text(''.join(f'newmtl {n}\nKd {c[0]} {c[1]} {c[2]}\n\n' for n, c in colors.items()))
    with open(out, 'w') as f:
        f.write(f'mtllib {mtl.name}\n')
        for v in all_v:
            f.write('v %.5f %.5f %.5f\n' % v)
        f.write('o Hair\n')
        for n in names:
            f.write(f'usemtl {n}\n')
            for idx, m in all_f:
                if m == n:
                    f.write('f ' + ' '.join(map(str, idx)) + '\n')
    print('MERGED', out, len(all_v), 'verts', {n: sum(1 for _, m in all_f if m == n) for n in names})


main()
