"""Lop da dau lot duoi toc (scalp) om sat dau R6, voi duong chan toc tuy y (rang cua, mai nhon kieu Vezeta...).
Thay cho vo dau cu (head_shell phong to roi dich theo toc) vi vo cu bi loi ra truoc tran thanh 1 cai gờ tron.

Cach dung (trong Blender):
    from anime_scalp import scalp, hairline
    scalp(bm, body, hem=hairline(front=2.8, side=2.4, back=2.2))
hem(az) -> do cao chan toc (stud) theo goc phuong vi az (do): 0 = chinh giua tran (-y), +90 = ben trai nhan vat (+x),
+-180 = sau gay. Tia ban tu tam dau (0,0,2.5) len be mat dau, day ra `off` theo phap tuyen."""
import math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

C = Vector((0, 0, 2.5))


def head_bvh(body):
    hg = body.vertex_groups['Head'].index
    hv = {v.index for v in body.data.vertices if any(g.group == hg and g.weight > .5 for g in v.groups)}
    pts = [body.matrix_world @ v.co for v in body.data.vertices]
    polys = [list(p.vertices) for p in body.data.polygons if all(i in hv for i in p.vertices)]
    return BVHTree.FromPolygons(pts, polys)


def _dir(az, el):
    a, e = math.radians(az), math.radians(el)
    return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))


def hairline(front=2.8, side=2.45, back=2.2, peak=0.0, peak_w=22, teeth=0.0, teeth_n=7, teeth_span=75, points=None):
    """Duong chan toc tron giua tran -> thai duong -> gay, cong them:
    peak: mai nhon giua tran (V xuong duoi, sau `peak` stud, rong +-peak_w do) - kieu Vezeta;
    teeth: rang cua doc tran (bien do stud, teeth_n rang trong +-teeth_span do);
    points: [(az, z), ...] doi xung, noi suy thang theo |az| - ve duong chan toc tuy y (vd chu M cua The Prince)."""
    def hem(az):
        az = (az + 180) % 360 - 180
        a = abs(az)
        if points:
            z = points[-1][1]
            for (a0, z0), (a1, z1) in zip(points, points[1:]):
                if a <= a1:
                    z = z0 + (z1 - z0) * (a - a0) / (a1 - a0)
                    break
        else:
            t = a / 180
            s = .5 - .5 * math.cos(math.pi * min(1, t / .5))           # 0 o tran -> 1 o 90 do
            b = .5 - .5 * math.cos(math.pi * max(0, (t - .5) / .5))    # 0 o 90 do -> 1 o gay
            z = front + (side - front) * s + (back - side) * b
        z -= peak * max(0, 1 - a / peak_w)
        if teeth and a < teeth_span:
            ph = (az / (2 * teeth_span / teeth_n)) % 1
            z -= teeth * (1 - abs(2 * ph - 1)) * (1 - a / teeth_span) ** .5
        return z
    return hem


def scalp(bm, body, hem, off=.022, segs=120, rows=14, top_el=86, back_only=0, arc=None, edge_off=.003):
    """Them vao bmesh `bm` mot lop da dau om sat dau, tu duong chan toc hem(az) len dinh. Tra ve list face.
    back_only=D (do): chi vá mieng sau gay |az| >= 180-D (khong boc quanh mat), top_el nen thap (~40).
    arc=(tam, nua_rong) (do): chi vá 1 cung bat ky, vd (0, 80) = mieng mai truoc tran.
    edge_off: do day sat mep chan toc (stud) - mep nam sat da, vao trong moi day dan len `off`."""
    if back_only:
        arc = (180, back_only)
    bvh = head_bvh(body)

    def surf(az, el, off=off):
        d = _dir(az, el)
        hit, n, _, _ = bvh.ray_cast(C, d, 3)
        if hit is None:
            hit, n = C + d * .62, d
        out = (n.normalized() + (hit - C).normalized()).normalized()
        return hit + out * off

    def el_at(az, z):
        lo, hi = -75.0, float(top_el)
        for _ in range(30):
            mid = (lo + hi) / 2
            if surf(az, mid).z < z:
                lo = mid
            else:
                hi = mid
        return (lo + hi) / 2
    grid = []
    for j in range(segs + (1 if arc else 0)):
        az = (arc[0] - arc[1] + 2 * arc[1] * j / segs) if arc else -180 + 360 * j / segs
        e0 = el_at(az, hem(az))
        col = []
        for i in range(rows):
            t = (i / (rows - 1)) ** 1.3  # day hon gan chan toc
            o = edge_off + (off - edge_off) * min(1, 3 * t)  # mep chan toc sat da dau, khong 'bay' khoi dau
            col.append(bm.verts.new(surf(az, e0 + (top_el - e0) * t, o)))
        grid.append(col)
    top = None if arc else bm.verts.new(surf(0, 90))
    faces = []
    for j in range(segs):
        a, b = grid[j], grid[j + 1] if arc else grid[(j + 1) % segs]
        for i in range(rows - 1):
            faces.append(bm.faces.new((a[i], b[i], b[i + 1], a[i + 1])))
        if top:
            faces.append(bm.faces.new((a[-1], b[-1], top)))
    return faces
