"""Silicone Dreams modelling toolkit (Blender 4.5). Units are metres. Z is up, -Y is the front.
glTF export turns that into Godot's Y-up with the front facing +Z."""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
BLENDS = os.path.join(ROOT, "art_src", "blend")
TAU = math.tau

COL = {  # viewport colours only; the real materials live in assets/materials
    "gold": (.9, .7, .2, 1), "brass": (.75, .55, .25, 1), "chrome": (.8, .8, .85, 1), "iron": (.05, .05, .05, 1),
    "oak_gold": (.8, .5, .2, 1), "walnut": (.3, .17, .1, 1), "glass": (.8, .95, .95, .25), "sand": (.6, .45, .4, 1),
    "granite_cream": (.85, .65, .5, 1), "granite_rose": (.6, .35, .3, 1), "marble_grey": (.6, .58, .56, 1),
    "marble_rust": (.55, .35, .28, 1), "enamel": (.95, .95, .92, 1)}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"


def mat(name):
    m = bpy.data.materials.get(name)
    if not m:
        m = bpy.data.materials.new(name)
        m.diffuse_color = COL.get(name, (.6, .6, .6, 1))
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = m.diffuse_color
    return m


def link(o, parent=None):
    if o.name not in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.link(o)
    if parent:
        o.parent = parent
    return o


def new(name, bm, mats, smooth=40.0, parent=None, loc=None, keep_normals=False):
    if not keep_normals:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in ([mats] if isinstance(mats, str) else mats):
        me.materials.append(mat(m))
    o = link(bpy.data.objects.new(name, me), parent)
    if smooth is not None:
        shade(o, smooth)
    if loc:
        o.location = loc
    return o


def shade(o, angle=40.0):
    me = o.data
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(angle))
    me.update()
    return o


def activate(o):
    for x in bpy.context.selected_objects:
        x.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def modifier(o, kind, **kw):
    m = o.modifiers.new(kind, kind)
    for k, v in kw.items():
        setattr(m, k, v)
    activate(o)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def bevel(o, w=0.01, seg=2, angle=35, weighted=True):
    modifier(o, "BEVEL", width=w, segments=seg, limit_method="ANGLE", angle_limit=math.radians(angle), harden_normals=False)
    shade(o, 60)
    if weighted:
        modifier(o, "WEIGHTED_NORMAL", keep_sharp=True, weight=60)
    return o


def boolean(o, cutter, op="DIFFERENCE", delete=True, solver="EXACT"):
    m = o.modifiers.new("b", "BOOLEAN")
    m.object, m.operation, m.solver = cutter, op, solver
    activate(o)
    bpy.ops.object.modifier_apply(modifier=m.name)
    if delete:
        bpy.data.objects.remove(cutter, do_unlink=True)
    return o


def join(objs, name=None):
    objs = [o for o in objs if o]
    for o in objs:                       # one UV layer, one name, or joining scrambles them
        uv = o.data.uv_layers
        while len(uv) > 1:
            uv.remove(uv[-1])
        if len(uv):
            uv[0].name = "UVMap"
    for x in bpy.context.selected_objects:
        x.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    if name:
        o.name = name
        o.data.name = name
    return o


def apply_tf(o):
    activate(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


def move(o, x=0, y=0, z=0, rx=0, ry=0, rz=0, s=None):
    """Bake a transform into the mesh. Degrees."""
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Rotation(math.radians(rx), 4, "X")
    if s is not None:
        s = (s, s, s) if isinstance(s, (int, float)) else s
        M = M @ Matrix.Diagonal((*s, 1))
    o.data.transform(M)
    if M.to_3x3().determinant() < 0:
        o.data.flip_normals()
    o.data.update()
    return o


def copy(o, name=None, parent=None):
    c = o.copy()
    c.data = o.data.copy()
    if name:
        c.name = name
    return link(c, parent)


def empty(name, loc=(0, 0, 0), parent=None):
    e = bpy.data.objects.new(name, None)
    e.location = loc
    return link(e, parent)


# ---------------------------------------------------------------- UVs, always in metres
def uv_box(o, scale=1.0):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for l in f.loops:
            c = l.vert.co
            p = (c.y * (1 if n.x > 0 else -1), c.z) if ax == 0 else (c.x * (-1 if n.y > 0 else 1), c.z) if ax == 1 else (c.x, c.y)
            l[uv].uv = (p[0] * scale, p[1] * scale)
    bm.to_mesh(o.data)
    bm.free()
    return o


# ---------------------------------------------------------------- primitives
def box(name, sx, sy, sz, m, bev=0.0, seg=2, x=0, y=0, z=0, base=True, uv=True):
    """Box sitting on z (base=True) or centred on it."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, z + (sz / 2 if base else 0))) @ Matrix.Diagonal((sx, sy, sz, 1)), verts=bm.verts)
    o = new(name, bm, m, smooth=30)
    if bev:
        bevel(o, bev, seg)
    if uv:
        uv_box(o)
    return o


def lathe(name, prof, m, segs=32, smooth=40.0, u_rep=None, cap=True, axis="Z", x=0, y=0, z=0, arc=TAU, v_scale=1.0):
    """Revolve [(radius, height), ...]. UVs: U wraps u_rep whole times, V is metres along the profile."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.verify()
    rmax = max(r for r, _ in prof)
    u_rep = u_rep if u_rep is not None else max(1, round(TAU * rmax))
    full = abs(arc - TAU) < 1e-5
    n = segs if full else segs + 1
    rings, vs, acc = [], [], 0.0
    for i, (r, h) in enumerate(prof):
        if i:
            acc += math.hypot(r - prof[i - 1][0], h - prof[i - 1][1])
        vs.append(acc * v_scale)
        if r < 1e-6:
            rings.append([bm.verts.new((0, 0, h))] * n)
        else:
            rings.append([bm.verts.new((r * math.cos(arc * k / segs), r * math.sin(arc * k / segs), h)) for k in range(n)])
    for i in range(len(prof) - 1):
        for k in range(segs):
            k2 = (k + 1) % n
            q = [(rings[i][k], k, i), (rings[i][k2], k + 1, i), (rings[i + 1][k2], k + 1, i + 1), (rings[i + 1][k], k, i + 1)]
            uniq, seen = [], set()
            for t in q:
                if t[0] not in seen:
                    seen.add(t[0])
                    uniq.append(t)
            if len(uniq) < 3:
                continue
            f = bm.faces.new([t[0] for t in uniq])
            for l, t in zip(f.loops, uniq):
                l[uv].uv = (u_rep * t[1] / segs, vs[t[2]])
    if cap and full:
        for ring, h in ((rings[0], 0), (rings[-1], 1)):
            if len(set(ring)) > 2:
                f = bm.faces.new(ring if h else list(reversed(ring)))
                for l in f.loops:
                    l[uv].uv = (l.vert.co.x, l.vert.co.y)
    if axis == "X":
        bmesh.ops.transform(bm, matrix=Matrix.Rotation(math.pi / 2, 4, "Y"), verts=bm.verts)
    elif axis == "Y":
        bmesh.ops.transform(bm, matrix=Matrix.Rotation(math.pi / 2, 4, "X"), verts=bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, z)), verts=bm.verts)
    return new(name, bm, m, smooth)


def cyl(name, r, h, m, segs=32, bev=0.0, r2=None, x=0, y=0, z=0, axis="Z", smooth=40):
    r2 = r if r2 is None else r2
    p = [(0, 0), (r, 0), (r2, h), (0, h)]
    if bev:
        b = bev
        p = [(0, 0), (r - b, 0), (r - b * .3, b * .3), (r, b), (r2, h - b), (r2 - b * .3, h - b * .3), (r2 - b, h), (0, h)]
    return lathe(name, p, m, segs, smooth, x=x, y=y, z=z, axis=axis, cap=False)


def ball(name, r, m, segs=32, rings=16, x=0, y=0, z=0, sz=1.0):
    p = [(max(0, r * math.sin(math.pi * i / rings)), -r * math.cos(math.pi * i / rings) * sz) for i in range(rings + 1)]
    p[0], p[-1] = (0, p[0][1]), (0, p[-1][1])
    return lathe(name, p, m, segs, 180, x=x, y=y, z=z, cap=False)


def torus(name, R, r, m, segs=48, sides=14, x=0, y=0, z=0, axis="Z", arc=TAU):
    pts = [Vector((R * math.cos(arc * i / segs), R * math.sin(arc * i / segs), 0)) for i in range(segs + (0 if abs(arc - TAU) < 1e-5 else 1))]
    o = sweep(name, pts, r, m, sides=sides, closed=abs(arc - TAU) < 1e-5)
    rot = {"X": (0, 90, 0), "Y": (90, 0, 0), "Z": (0, 0, 0)}[axis]
    return move(o, x, y, z, *rot)


def frames(pts, closed):
    n = len(pts)
    tan = []
    for i in range(n):
        a = pts[i - 1] if (i or closed) else pts[0]
        b = pts[(i + 1) % n] if (i < n - 1 or closed) else pts[-1]
        tan.append((b - a).normalized())
    ref = Vector((0, 0, 1)) if abs(tan[0].z) < 0.9 else Vector((1, 0, 0))
    nor = [(ref - tan[0] * ref.dot(tan[0])).normalized()]
    for i in range(1, n):
        q = tan[i - 1].rotation_difference(tan[i])
        v = q @ nor[-1]
        nor.append((v - tan[i] * v.dot(tan[i])).normalized())
    if closed:  # spread the leftover twist
        q = tan[-1].rotation_difference(tan[0])
        end = q @ nor[-1]
        ang = math.atan2(tan[0].dot(end.cross(nor[0])), end.dot(nor[0]))
        nor = [Matrix.Rotation(ang * i / n, 3, tan[i]) @ nor[i] for i in range(n)]
    return tan, nor


def sweep(name, pts, r, m, sides=10, closed=False, shape=None, smooth=60, caps=True, scale=None):
    """Sweep a circle of radius r, or a 2D shape [(a,b)...], along points."""
    pts = [Vector(p) for p in pts]
    tan, nor = frames(pts, closed)
    shape = shape or [(r * math.cos(TAU * k / sides), r * math.sin(TAU * k / sides)) for k in range(sides)]
    bm = bmesh.new()
    uv = bm.loops.layers.uv.verify()
    per = [0.0]
    for k in range(len(shape)):
        a, b = shape[k], shape[(k + 1) % len(shape)]
        per.append(per[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    rings, L = [], [0.0]
    for i, p in enumerate(pts):
        if i:
            L.append(L[-1] + (p - pts[i - 1]).length)
        bi = tan[i].cross(nor[i])
        s = scale(i / max(1, len(pts) - 1)) if scale else 1.0
        rings.append([bm.verts.new(p + nor[i] * a * s + bi * b * s) for a, b in shape])
    n, k_ = len(pts), len(shape)
    tot = L[-1] + (pts[0] - pts[-1]).length
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        la, lb = L[i], (L[j] if j else tot)
        for k in range(k_):
            k2 = (k + 1) % k_
            f = bm.faces.new((rings[i][k], rings[i][k2], rings[j][k2], rings[j][k]))
            for l, c in zip(f.loops, ((per[k], la), (per[k + 1], la), (per[k + 1], lb), (per[k], lb))):
                l[uv].uv = c
    if caps and not closed:
        for ring in (list(reversed(rings[0])), rings[-1]):
            f = bm.faces.new(ring)
            for l in f.loops:
                l[uv].uv = (l.vert.co.x, l.vert.co.z)
    return new(name, bm, m, smooth)


def bez(p0, p1, p2, p3, n=12):
    p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
    return [((1 - t) ** 3) * p0 + 3 * ((1 - t) ** 2) * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3 for t in (i / n for i in range(n + 1))]


def plate(name, loops, depth, m, bev=0.0, seg=1, y=0.0, res=1):
    """Flat extruded shape in the XZ plane (front at -Y). First loop is the outline, the rest are holes."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.fill_mode = "2D", "BOTH"
    cu.extrude, cu.bevel_depth, cu.bevel_resolution = max(0, depth / 2 - bev), bev, seg
    for lp in loops:
        sp = cu.splines.new("POLY")
        sp.points.add(len(lp) - 1)
        for p, (a, b) in zip(sp.points, lp):
            p.co = (a, b, 0, 1)
        sp.use_cyclic_u = True
    o = link(bpy.data.objects.new(name, cu))
    activate(o)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.view_layer.objects.active
    o.data.materials.clear()
    o.data.materials.append(mat(m))
    move(o, 0, y, 0, rx=90)
    clean(o)
    shade(o, 35)
    return uv_box(o)


def text(name, s, size, depth, m, font=None, bev=0.0, align="CENTER", spacing=1.0):
    """Extruded text in the XZ plane, front at -Y."""
    cu = bpy.data.curves.new(name, "FONT")
    cu.body, cu.size, cu.extrude, cu.bevel_depth = s, size, max(0, depth / 2 - bev), bev
    cu.align_x, cu.align_y, cu.space_character = align, "CENTER", spacing
    cu.resolution_u = 4
    if font:
        cu.font = bpy.data.fonts.load(font, check_existing=True)
    o = link(bpy.data.objects.new(name, cu))
    activate(o)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.view_layer.objects.active
    o.data.materials.clear()
    o.data.materials.append(mat(m))
    move(o, rx=90)
    clean(o)
    shade(o, 35)
    return uv_box(o)


def clean(o, d=1e-5):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=d)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(o.data)
    bm.free()
    return o


def bounds(o):
    v = [x.co for x in o.data.vertices]
    return Vector([min(c[i] for c in v) for i in range(3)]), Vector([max(c[i] for c in v) for i in range(3)])


def circle(r, n=48, cx=0, cz=0, a0=0, a1=TAU, end=False):
    k = n + 1 if end else n
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cz + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(k)]


# ---------------------------------------------------------------- output
def export(name, objs=None, blend=True):
    os.makedirs(MODELS, exist_ok=True)
    os.makedirs(BLENDS, exist_ok=True)
    objs = objs or [o for o in bpy.context.scene.objects]
    for x in bpy.context.selected_objects:
        x.select_set(False)
    tris = 0
    for o in objs:
        o.select_set(True)
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            tris += len(o.data.loop_triangles)
    p = os.path.join(MODELS, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_materials="EXPORT", export_image_format="NONE", export_cameras=False, export_lights=False,
                              export_extras=False, export_skins=True, export_animations=True)
    if blend:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDS, name + ".blend"), compress=True)
    print(f"[sd] {name}: {len(objs)} objects, {tris} tris")


def rect_loft(name, w, d, prof, m, x=0, y=0, z=0, cap=(True, True), smooth=30):
    """Mitred rectangular moulding: prof = [(outset, height), ...] around a w x d rectangle."""
    bm = bmesh.new()
    rings = []
    for o, h in prof:
        a, b = w / 2 + o, d / 2 + o
        rings.append([bm.verts.new((x + sx * a, y + sy * b, z + h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for i in range(len(rings) - 1):
        for k in range(4):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % 4], rings[i + 1][(k + 1) % 4], rings[i + 1][k]))
    if cap[0]:
        bm.faces.new(list(reversed(rings[0])))
    if cap[1]:
        bm.faces.new(rings[-1])
    return uv_box(new(name, bm, m, smooth))


def ogee(out, h, n=6, flip=False):
    """S-curve moulding from outset 0 to `out` over height h."""
    r = [(out * (0.5 - 0.5 * math.cos(math.pi * i / n)), h * i / n) for i in range(n + 1)]
    return [(out - a, b) for a, b in r] if flip else r


def pivot(o, x, y, z):
    """Put the object's origin at a world point without moving its geometry."""
    o.data.transform(Matrix.Translation((-x, -y, -z)))
    o.location = (x, y, z)
    return o
