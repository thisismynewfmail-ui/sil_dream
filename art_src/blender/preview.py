"""Contact sheet. blender -b file.blend -P preview.py -- out.png [obj,obj,...|*] [yaw] [cols] [spp] [res]"""
import math, sys, bpy
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index("--") + 1:]
out, sel, yaw, cols, spp, res = a[0], a[1] if len(a) > 1 else "*", float(a[2]) if len(a) > 2 else -30, int(a[3]) if len(a) > 3 else 0, int(a[4]) if len(a) > 4 else 24, int(a[5]) if len(a) > 5 else 1400
sc = bpy.context.scene
roots = [o for o in sc.objects if o.parent is None and (sel == "*" or o.name in sel.split(","))]
for o in list(sc.objects):
    r = o
    while r.parent: r = r.parent
    if r not in roots: o.hide_render = True
def ext(o):
    pts = []
    for c in [o] + list(o.children_recursive):
        if c.type == "MESH" and not c.hide_render: pts += [o.matrix_world.inverted() @ c.matrix_world @ Vector(b) for b in c.bound_box]
    return pts or [Vector()]
bpy.context.view_layer.update()
E = {o.name: ext(o) for o in roots}
S = {n: max((p - q).length for p in v for q in v) or .1 for n, v in E.items()}
cols = cols or math.ceil(math.sqrt(len(roots) * 1.6)); rows = math.ceil(len(roots) / cols)
for i, o in enumerate(roots):   # normalise each to a unit cell
    v = E[o.name]; c = sum(v, Vector()) / len(v); k = .92 / S[o.name]
    o.matrix_world = Matrix.Translation(((i % cols) * 1.0, 0, -(i // cols) * 1.0)) @ Matrix.Rotation(math.radians(12), 4, "X") @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Scale(k, 4) @ Matrix.Translation(-c)
RGH = {"gold": .22, "brass": .28, "chrome": .1, "iron": .4, "steel": .25}
for m in bpy.data.materials:
    b = m.node_tree and m.node_tree.nodes.get("Principled BSDF")
    if b:
        base = m.name.split("_")[0]
        b.inputs["Metallic"].default_value = 1.0 if base in RGH else 0
        b.inputs["Roughness"].default_value = RGH.get(base, .45)
        if m.name.startswith("glass"): b.inputs["Transmission Weight"].default_value = 1; b.inputs["Roughness"].default_value = .02; b.inputs["IOR"].default_value = 1.1
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.ortho_scale = max(cols, rows) if cols >= rows else rows * 1.0
cam.location = ((cols - 1) / 2, -10, -(rows - 1) / 2); cam.rotation_euler = (math.pi / 2, 0, 0)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.30, .33, .38, 1)
for loc, e, s in (((-4, -7, 6), 900, 3), ((8, -5, 2), 260, 4)):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy = e; l.data.size = s; l.location = loc; sc.collection.objects.link(l)
    l.rotation_euler = (Vector(((cols - 1) / 2, 0, -(rows - 1) / 2)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
sc.render.engine = "CYCLES"; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 6
sc.render.resolution_x = res; sc.render.resolution_y = int(res * rows / max(cols, rows)) if cols >= rows else res
if cols < rows: sc.render.resolution_x = int(res * cols / rows)
sc.view_settings.view_transform = "Standard"; sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print("[sd] order:", [o.name for o in roots])
