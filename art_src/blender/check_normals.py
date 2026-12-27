"""Casts rays from inside every room; anything seen from behind would be a hole in the game."""
import bpy, math, random, collections
from mathutils import Vector
sc = bpy.context.scene; dg = bpy.context.evaluated_depsgraph_get(); random.seed(1)
R = {"atrium": [(5, 3, 1.6), (-3, 5, 1.6), (4, -6, 1.6), (0, -5, 7), (-4, 3, 7.5), (7.5, 2, 6.2), (-1, -8, 6.2), (3.8, 0, .6)], "reception": [(0, 10.6, 1.6), (-3, 13, 1.6), (0, 13.2, 1.5)], "office": [(-6, 12.6, 1.6)], "lift": [(4.8, 11.5, 1.4), (4.8, 11.5, -3.6)], "vestibule": [(0, -11, 1.6), (2, -11, 1.6)], "farm": [(0, 11, -3.5), (-6, 13, -3.2)], "corridor": [(0, 12, 6), (0, 22, 6), (0, 28, 6)], "room1": [(-4, 13, 6), (-2.5, 12, 6)], "lounge": [(15, 0, 1.6), (12, -3, 1.6), (16, 4.4, 1.6)], "washroom": [(13.5, -8, 1.6), (15.35, -6.9, 1.6)]}
for room, pts in R.items():
    bad, leak, n = collections.Counter(), 0, 0
    for p in pts:
        for _ in range(3000):
            z = random.uniform(-1, 1); a = random.uniform(0, math.tau); r = math.sqrt(1 - z * z); d = Vector((r * math.cos(a), r * math.sin(a), z))
            h, l, nr, i, o, _m = sc.ray_cast(dg, Vector(p), d); n += 1
            if not h: leak += 1
            elif nr.dot(d) > 1e-4 and o.name not in ("block", "hotel_glass"):
                bad[(o.name, o.data.materials[o.data.polygons[i].material_index].name)] += 1
    print("[sd] %-10s backs %.2f%%  open to void %.1f%%  %s" % (room, 100 * sum(bad.values()) / n, 100 * leak / n, dict(bad.most_common(5))))
