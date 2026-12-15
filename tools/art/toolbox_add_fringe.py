"""Them lon mai che 1 mat cho toc Toolbox (vd Sanjy): sao chep phan toc ru phia SAU cua chinh luoi do (z > zmin, toa do Roblox),
quay 180 do quanh truc dung -> ra phia truoc mat, chi giu nua ben (x_lo < x < x_hi) va dai cao (ylo < y < yhi).
Chay: python tools/art/toolbox_add_fringe.py <in.obj> <out.obj> zmin x_lo x_hi ylo yhi [dz] [yfull]
Ket qua: luoi goc + manh mai (cung vat lieu), bbox khong doi -> fit native van nhu cu."""
import sys
from pathlib import Path

src, out = Path(sys.argv[1]), Path(sys.argv[2])
zmin, xlo, xhi, ylo, yhi = (float(a) for a in sys.argv[3:8])
dz = float(sys.argv[8]) if len(sys.argv) > 8 else 0.0  # day manh mai ra truoc (am = ra phia mat, Roblox -z)
yfull = float(sys.argv[9]) if len(sys.argv) > 9 else ylo  # duoi yfull: day du dz; tu yfull len yhi: giam dan ve 0 (mai cong tu chan toc ra)
lines = src.read_text().splitlines()
verts = [tuple(map(float, l.split()[1:4])) for l in lines if l.startswith('v ')]
faces = [(l, [int(x.split('/')[0]) for x in l.split()[1:]]) for l in lines if l.startswith('f ')]
extra_v, extra_f, n = [], [], len(verts)
for _, idx in faces:
    ps = [verts[i - 1] for i in idx]
    cx, cy, cz = (sum(p[k] for p in ps) / len(ps) for k in range(3))
    if cz > zmin and xlo < -cx < xhi and ylo < cy < yhi:
        new = []
        for p in ps:
            t = max(0.0, min(1.0, (yhi - p[1]) / max(yhi - yfull, 1e-6)))
            extra_v.append((-p[0], p[1], -p[2] + dz * t))
            new.append(n + len(extra_v))
        extra_f.append('f ' + ' '.join(map(str, new)))
outl = []
for l in lines:
    outl.append(l)
    if l.startswith('v ') and l is [x for x in lines if x.startswith('v ')][-1]:
        outl += ['v %.5f %.5f %.5f' % v for v in extra_v]
outl += extra_f
out.write_text('\n'.join(outl) + '\n')
print('FRINGE', len(extra_f), 'faces added')
