"""Interior shells: walls with openings, floors with holes, mitred trims. Everything faces the room."""
import math
import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
import sdlib as L


class Shell:
    """Collects faces per material; build() makes one welded mesh."""

    def __init__(self, name):
        self.name, self.q = name, []

    def face(self, pts, mat, sm=False):
        self.q.append(([Vector(p) for p in pts], mat, sm))

    def wall(self, a, b, z0, z1, mat, holes=(), jamb=None, depth=.25, bands=None):
        """Interior is on the left of a->b. holes: (s0, s1, zb, zt[, depth[, jamb material]])."""
        a, b = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
        d = (b - a)
        ln = d.length
        d.normalize()
        n = Vector((-d.y, d.x, 0))
        bands = bands or [(z0, z1, mat)]
        S = sorted({0, ln, *[h[0] for h in holes], *[h[1] for h in holes]})
        Z = sorted({z0, z1, *[h[2] for h in holes], *[h[3] for h in holes], *[x for bd in bands for x in bd[:2]]})
        P = lambda s, z, o=0: a + d * s + n * o + Vector((0, 0, z))
        for i in range(len(S) - 1):
            for j in range(len(Z) - 1):
                sm, zm = (S[i] + S[i + 1]) / 2, (Z[j] + Z[j + 1]) / 2
                if not (z0 < zm < z1) or any(h[0] < sm < h[1] and h[2] < zm < h[3] for h in holes):
                    continue
                m = next((bd[2] for bd in bands if bd[0] <= zm <= bd[1]), mat)
                self.face([P(S[i], Z[j]), P(S[i], Z[j + 1]), P(S[i + 1], Z[j + 1]), P(S[i + 1], Z[j])], m)
        for h in holes:
            s0, s1, zb, zt = h[:4]
            dp = -(h[4] if len(h) > 4 else depth)
            jm = (h[5] if len(h) > 5 else None) or jamb or mat
            if dp == 0:
                continue
            self.face([P(s0, zb), P(s0, zt), P(s0, zt, dp), P(s0, zb, dp)], jm)
            self.face([P(s1, zb), P(s1, zb, dp), P(s1, zt, dp), P(s1, zt)], jm)
            self.face([P(s0, zt), P(s1, zt), P(s1, zt, dp), P(s0, zt, dp)], jm)
            self.face([P(s0, zb), P(s0, zb, dp), P(s1, zb, dp), P(s1, zb)], jm if zb > z0 + 1e-4 else "brass_floor")
        return self

    def poly(self, pts, z, mat, up=True, holes=()):
        rings = [[Vector((x, y, 0)) for x, y in pts]] + [[Vector((x, y, 0)) for x, y in h] for h in holes]
        flat = [p for r in rings for p in r]
        for t in tessellate_polygon(rings):
            v = [Vector((flat[i].x, flat[i].y, z)) for i in t]
            nz = (v[1] - v[0]).cross(v[2] - v[0]).z
            if abs(nz) < 1e-9:
                continue
            if (nz > 0) != up:
                v.reverse()
            self.face(v, mat)
        return self

    def room(self, x0, y0, x1, y1, z0, z1, floor, wall, ceil, holes=None, bands=None, jamb=None, depth=.25):
        """Rectangular room. holes: {'N': [(x0,x1,zb,zt)...], ...} in world coordinates."""
        H = holes or {}
        w = wall if isinstance(wall, dict) else {k: wall for k in "NSEW"}
        conv = {"S": lambda h: (h[0] - x0, h[1] - x0), "E": lambda h: (h[0] - y0, h[1] - y0), "N": lambda h: (x1 - h[1], x1 - h[0]), "W": lambda h: (y1 - h[1], y1 - h[0])}
        ends = {"S": ((x0, y0), (x1, y0)), "E": ((x1, y0), (x1, y1)), "N": ((x1, y1), (x0, y1)), "W": ((x0, y1), (x0, y0))}
        for k in "NSEW":
            hs = [(*conv[k](h), *h[2:]) for h in H.get(k, [])]
            bd = [(a, b, m) for a, b, m in bands] + [(max(b for _, b, _ in bands), z1, w[k])] if bands else None
            self.wall(*ends[k], z0, z1, w[k], hs, jamb, depth, bd)
        c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        if floor:
            self.poly(c, z0, floor, True, H.get("floor", []))
        if ceil:
            self.poly(c, z1, ceil, False, H.get("ceil", []))
        return self

    def trim(self, path, prof, mat, closed=False, gaps=()):
        """Sweep prof [(out, z)...] along a polyline with mitres; the room is on the left. gaps: (index, s0, s1) cut out."""
        n = len(path)
        P = [Vector((x, y, 0)) for x, y in path]
        segs = n if closed else n - 1
        D = [(P[(i + 1) % n] - P[i]).normalized() for i in range(segs)]
        N = [Vector((-d.y, d.x, 0)) for d in D]

        def mit(i):
            if closed or 0 < i < n - 1:
                a, b = N[(i - 1) % segs], N[i % segs]
                m = (a + b)
                return m / max(m.dot(a), .2) if m.length > 1e-6 else a
            return N[0] if i == 0 else N[-1]
        for i in range(segs):
            A, B = P[i], P[(i + 1) % n]
            ma, mb = mit(i), mit((i + 1) % n if closed else i + 1)
            ln = (B - A).length
            cuts, cur = [], 0.0
            for g in sorted([(g[1], g[2]) for g in gaps if g[0] == i]):
                cuts.append((cur, g[0]))
                cur = g[1]
            cuts.append((cur, ln))
            for s0, s1 in cuts:
                if s1 - s0 < 1e-3:
                    continue
                e0 = ma if s0 < 1e-6 else N[i]
                e1 = mb if s1 > ln - 1e-6 else N[i]
                a, b = A + D[i] * s0, A + D[i] * s1
                for k in range(len(prof) - 1):
                    (o0, z0), (o1, z1) = prof[k], prof[k + 1]
                    self.face([a + e0 * o0 + Vector((0, 0, z0)), a + e0 * o1 + Vector((0, 0, z1)), b + e1 * o1 + Vector((0, 0, z1)), b + e1 * o0 + Vector((0, 0, z0))], mat)
                for s, e, fl in ((s0, e0, 0), (s1, e1, 1)):      # returns at openings
                    if 1e-6 < s < ln - 1e-6 or (not closed and (i == 0 and not fl or i == segs - 1 and fl)):
                        c = A + D[i] * s
                        ring = [c + e * o + Vector((0, 0, z)) for o, z in prof]
                        self.face(ring[::-1] if fl else ring, mat)
        return self

    def build(self, smooth=None):
        mats = []
        bm = bmesh.new()
        for pts, m, sm in self.q:
            if m not in mats:
                mats.append(m)
            try:
                f = bm.faces.new([bm.verts.new(p) for p in pts])
            except ValueError:
                continue
            f.material_index = mats.index(m)
            f.smooth = sm
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        o = L.new(self.name, bm, mats, smooth=None, keep_normals=True)
        if smooth:
            L.shade(o, smooth)
        return L.uv_box(o)


BASEBOARD = [(0, 0), (.018, 0), (.018, .11), (.012, .125), (.004, .135), (0, .135)]
CROWN = [(0, -.16), (.012, -.16), (.018, -.13), (.05, -.10), (.055, -.06), (.09, -.03), (.10, 0), (0, 0)]
RAIL = [(0, -.03), (.014, -.026), (.026, -.010), (.026, .010), (.014, .026), (0, .03)]


def shift(prof, z):
    return [(o, h + z) for o, h in prof]
