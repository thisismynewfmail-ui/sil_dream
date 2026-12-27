"""blender -b ../blend/hotel.blend -P bake_hotel.py -- lm <group> <size> <spp> <out.npy>   |   probes <spp> <out dir>"""
import math, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Vector
import hotel_lights
a = sys.argv[sys.argv.index("--") + 1:]
sc = bpy.context.scene
hotel_lights.add()
sc.render.engine = "CYCLES"
c = sc.cycles
c.max_bounces, c.diffuse_bounces, c.sample_clamp_indirect, c.use_denoising = 8, 8, 8.0, False
c.caustics_reflective = c.caustics_refractive = False
sc.render.bake.use_pass_direct = sc.render.bake.use_pass_indirect = True
sc.render.bake.use_pass_color = False
t0 = time.time()


def only(o):
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o


if a[0] == "lm":
    g, size, c.samples, out = int(a[1]), int(a[2]), int(a[3]), a[4]
    o = bpy.data.objects["hotel_%d" % g]
    img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
    for s in o.material_slots:
        nt = s.material.node_tree
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; nt.nodes.active = n
        u = nt.nodes.new("ShaderNodeUVMap"); u.uv_map = "Light"; nt.links.new(u.outputs[0], n.inputs[0])
    o.data.uv_layers.active = o.data.uv_layers["Light"]
    o.data.uv_layers["Light"].active_render = True
    only(o)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=6, margin_type="EXTEND", use_clear=True)
    px = np.empty(size * size * 4, np.float32); img.pixels.foreach_get(px)
    np.save(out, px.reshape(size, size, 4)[::-1, :, :3].astype(np.float16))
    print("[sd] lightmap %d %dpx %dspp in %.0f s, max %.1f mean %.3f" % (g, size, c.samples, time.time() - t0, px.max(), px[px > 0].mean()))
else:
    c.samples, out = int(a[1]), a[2]
    lo, step, n = Vector((-10.0, -13.4, -5.0)), Vector((1.0, 1.0, 1.03)), (33, 44, 17)     # Blender axes
    dg = bpy.context.evaluated_depsgraph_get()
    dirs = [Vector(d).normalized() for d in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1), (1, 1, 1), (-1, 1, 1), (1, -1, 1), (1, 1, -1), (-1, -1, 1), (-1, 1, -1), (1, -1, -1), (-1, -1, -1)]]
    ok = np.zeros(n, bool); pos = []
    for i in range(n[0]):
        for j in range(n[1]):
            for k in range(n[2]):
                p = lo + Vector((step.x * (i + .5), step.y * (j + .5), step.z * (k + .5)))
                front = back = 0
                for d in dirs:
                    h, loc, nor, *_ = sc.ray_cast(dg, p, d)
                    if h:
                        if nor.dot(d) < 0: front += 1
                        else: back += 1
                if front > 7 and back <= 3:
                    ok[i, j, k] = True; pos.append((i, j, k, p))
    R = .035
    F = [((1, 0, 0), (0, 1, 0), (0, 0, 1)), ((-1, 0, 0), (0, -1, 0), (0, 0, 1)), ((0, 1, 0), (-1, 0, 0), (0, 0, 1)), ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (-1, 0, 0), (0, 1, 0))]
    F = [tuple(Vector(v) for v in f) for f in F]
    vs, fs = [], []
    for *_, p in pos:
        for nrm, u, v in F:
            b = len(vs)
            vs += [p + (nrm + u * s + v * t) * R for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            fs.append((b, b + 1, b + 2, b + 3))
    me = bpy.data.meshes.new("probes"); me.from_pydata([tuple(v) for v in vs], [], fs)
    m = bpy.data.materials.new("probe"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (.5, .5, .5, 1); b.inputs["Specular IOR Level"].default_value = 0; b.inputs["Roughness"].default_value = 1
    me.materials.append(m)
    me.color_attributes.new("light", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color_index = 0
    o = bpy.data.objects.new("probes", me); sc.collection.objects.link(o)
    o.visible_diffuse = o.visible_shadow = o.visible_glossy = False                    # they measure the light, they do not take part
    only(o)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
    col = np.empty(len(me.loops) * 4, np.float32); me.color_attributes["light"].data.foreach_get("color", col)
    col = col.reshape(-1, 6, 4, 4)[..., :3].mean(2)                                    # probe, face, rgb
    G = np.zeros((*n, 6, 3), np.float32)
    for q, (i, j, k, _) in enumerate(pos): G[i, j, k] = col[q]
    W = ok.astype(np.float32)
    for _ in range(4):                                                                 # let light seep one cell into the walls, never through them
        A, B = G * W[..., None, None], W
        sA, sB = np.zeros_like(A), np.zeros_like(B)
        for ax in range(3):
            for s in (1, -1):
                sA += np.roll(A, s, ax); sB += np.roll(B, s, ax)
        new = (W == 0) & (sB > 0)
        G[new] = (sA / np.maximum(sB, 1e-6)[..., None, None])[new]; W = np.where(new, 1, W)
    # to Godot axes: x, y=z, z=-y ; faces: +X -X | +Y(b)=-Z -Y(b)=+Z | +Z(b)=+Y -Z(b)=-Y
    G = G.transpose(0, 2, 1, 3, 4)[:, :, ::-1]                                         # [x, y_g, z_g, face, rgb]
    pos_ = np.stack([G[..., 0, :], G[..., 4, :], G[..., 3, :]], 0); neg_ = np.stack([G[..., 1, :], G[..., 5, :], G[..., 2, :]], 0)
    os.makedirs(out, exist_ok=True)
    for nm, V in (("probe_p", pos_), ("probe_n", neg_)):                               # slices along z, three blocks
        V.transpose(0, 3, 2, 1, 4).astype(np.float16).tofile(os.path.join(out, nm + ".bin"))
    import json
    json.dump({"size": [n[0], n[2], n[1]], "min": [lo.x, lo.z, -(lo.y + step.y * n[1])], "extent": [step.x * n[0], step.z * n[2], step.y * n[1]]}, open(os.path.join(out, "probes.json"), "w"))
    hotel_lights.dump(os.path.join(out, "lights.json"))
    print("[sd] %d of %d probes in %.0f s, max %.2f" % (len(pos), np.prod(n), time.time() - t0, col.max()))
