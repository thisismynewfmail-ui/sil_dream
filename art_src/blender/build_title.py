"""The title. Thirteen letters thinking and one letter feeling."""
from sdlib import *
reset()
F = os.path.join(ROOT, "assets", "fonts", "Cinzel-Bold.ttf")
W = 8.6


def word(prefix, s, size, depth, m, spacing, bev, z):
    o = text(prefix, s, size, depth, m, F, bev=bev, spacing=spacing); a, b = bounds(o); k = W / (b.x - a.x); move(o, s=(k, 1, k)); a, b = bounds(o); move(o, x=-(a.x + b.x) / 2, z=z - a.z)
    activate(o); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="LOOSE"); bpy.ops.object.mode_set(mode="OBJECT")
    P = sorted(bpy.context.selected_objects, key=lambda q: sum(bounds(q)[i].x for i in (0, 1)))
    assert len(P) == len(s), (s, len(P))
    for i, q in enumerate(P):                       # each letter keeps its feet under it
        a, b = bounds(q); c = Vector(((a.x + b.x) / 2, 0, a.z)); q.data.transform(Matrix.Translation(-c)); q.location = c; q.name = q.data.name = "%s_%d" % (prefix, i); shade(q, 32)
    return P, bounds(P[1])


top = word("sil", "SILICONE", 2.0, .42, "chrome", 1.10, .035, 2.18)[0]
low = word("dre", "DREAMS", 2.0, .46, "gold", 1.10, .035, 0.0)[0]
e = top[-1]; e.data.materials.clear(); e.data.materials.append(mat("silicone_hand"))
modifier(e, "REMESH", mode="VOXEL", voxel_size=.028, use_smooth_shade=True); modifier(e, "SMOOTH", factor=.5, iterations=9); modifier(e, "DECIMATE", ratio=.45); shade(e, 180); uv_box(e)     # poured, not machined
print("[sd] title: top", [round(v, 2) for v in bounds(top[0])[1]], "low", [round(v, 2) for v in bounds(low[1])[1]])
export("title")
