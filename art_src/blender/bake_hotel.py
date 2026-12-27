"""blender -b ../blend/hotel.blend -P bake_hotel.py -- lm <group> <size> <spp> <out.npy>   |   geo <group> <size> <out.npz>   |   probes <spp> <out dir>"""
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


if a[0] in ("lm", "geo"):
    g, size, c.samples, out = int(a[1]), int(a[2]), int(a[3]) if a[0] == "lm" else 1, a[-1]
    o = bpy.data.objects["hotel_%d" % g]
    img = bpy.data.images.new("lm", size, size, alpha=False, float_buffer=True, is_data=True)
    for s in o.material_slots:
        nt = s.material.node_tree
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; nt.nodes.active = n
        u = nt.nodes.new("ShaderNodeUVMap"); u.uv_map = "Light"; nt.links.new(u.outputs[0], n.inputs[0])
    o.data.uv_layers.active = o.data.uv_layers["Light"]
    o.data.uv_layers["Light"].active_render = True
    only(o)
    px = np.empty(size * size * 4, np.float32)
    if a[0] == "geo":                                                                  # where every texel is and which way it faces: guides for the denoiser
        img.alpha_mode, G = "NONE", {}
        for k, kw in (("n", {"type": "NORMAL", "normal_space": "OBJECT"}), ("p", {"type": "POSITION"})):
            bpy.ops.object.bake(margin=0, use_clear=True, **kw); img.pixels.foreach_get(px); G[k] = px.reshape(size, size, 4)[::-1, :, :3].copy()
        cov = G["n"].sum(-1) > 1e-4; G["n"] = np.where(cov[..., None], G["n"] * 2 - 1, 0)
        me = o.data; me.calc_loop_triangles(); nt = len(me.loop_triangles); L = np.empty(nt * 3, np.int32); me.loop_triangles.foreach_get("loops", L)   # slivers thinner than a texel: no texel centre ever lands in them
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers["Light"].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)[L].reshape(nt, 3, 2) * size
        vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", vi); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)[vi[L]].reshape(nt, 3, 3)
        cn = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get("vector", cn); cn = cn.reshape(-1, 3)[L].reshape(nt, 3, 3)
        e = uv[:, [1, 2, 0]] - uv; ln = np.linalg.norm(e, axis=-1); ar = np.abs(e[:, 0, 0] * e[:, 1, 1] - e[:, 0, 1] * e[:, 1, 0]); thin = np.nonzero(ar / np.maximum(ln.max(1), 1e-6) < 2.5)[0]; added = 0
        for i in thin:
            k = int(min(ln[i].max() * 2 + 2, 400)); j = max(2, int(ar[i] / max(ln[i].max(), 1e-6) * 2 + 2)); a_ = ln[i].argmax(); q = [a_, (a_ + 1) % 3, (a_ + 2) % 3]
            s_, t_ = np.meshgrid(np.linspace(.01, .99, k), np.linspace(.02, .98, j)); B = np.stack([(1 - s_) * (1 - t_), s_ * (1 - t_), t_], -1).reshape(-1, 3); U = (B @ uv[i][q]).astype(int); y, x = size - 1 - U[:, 1], U[:, 0]; ok = (x >= 0) & (x < size) & (y >= 0) & (y < size)
            ok[ok] &= ~cov[y[ok], x[ok]]; G["p"][y[ok], x[ok]] = B[ok] @ co[i][q]; G["n"][y[ok], x[ok]] = B[ok] @ cn[i][q]; added += ok.sum()
        thin = (np.abs(G["n"]).sum(-1) > 1e-4) & ~cov; print("[sd] %d sliver texels" % thin.sum())
        np.savez(out, n=G["n"].astype(np.float16), p=G["p"], cov=cov, thin=thin)
        print("[sd] geometry %d in %.0f s, %.1f%% covered" % (g, time.time() - t0, cov.mean() * 100)); sys.exit(0)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=6, margin_type="EXTEND", use_clear=True)
    img.pixels.foreach_get(px)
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
