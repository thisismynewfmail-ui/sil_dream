"""blender -b -P denoise.py -- light.npy geometry.npz out.npy
Open Image Denoise, told what is geometry and what is noise. Strips too thin for it are gathered in world space instead."""
import os, sys, bpy
import numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
x = np.load(a[0]).astype(np.float32); G = np.load(a[1]); cov, nor, pos = G["cov"], G["n"].astype(np.float32), G["p"].astype(np.float32); h, w, _ = x.shape
x = np.clip(np.nan_to_num(x), 0, 40)


def grow(f, m, n):
    """Fill outwards from what is known, n texels."""
    f, m = f.copy(), m.copy()
    for _ in range(n):
        s, c = np.zeros_like(f), np.zeros((h, w), np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): s += np.roll(f * m[..., None], (dy, dx), (0, 1)); c += np.roll(m, (dy, dx), (0, 1))
        k = ~m & (c > 0); f[k] = (s / np.maximum(c, 1)[..., None])[k]; m |= k
    return f, m


def exr(name, im):
    i = bpy.data.images.new(name, w, h, alpha=False, float_buffer=True, is_data=True)
    i.pixels.foreach_set(np.concatenate([im[::-1], np.ones((h, w, 1), np.float32)], -1).ravel()); i.update(); p = "%s.%s.tmp.exr" % (a[2], name); i.filepath_raw = p; i.file_format = "OPEN_EXR"; i.save()
    q = bpy.data.images.load(p); q.colorspace_settings.name = "Non-Color"; return q, p


f, m = grow(x, cov, 8); n8, _ = grow(nor, cov, 8)
sc = bpy.context.scene; sc.use_nodes = True; t = sc.node_tree; t.nodes.clear(); tmp = []
d = t.nodes.new("CompositorNodeDenoise"); d.use_hdr = True; d.prefilter = "NONE"
for k, im in ((0, f), (1, n8), (2, np.repeat(m[..., None], 3, -1).astype(np.float32) * .8)):
    i = t.nodes.new("CompositorNodeImage"); i.image, p = exr("abc"[k], im); tmp.append(p); t.links.new(i.outputs[0], d.inputs[k])
c = t.nodes.new("CompositorNodeComposite"); t.links.new(d.outputs[0], c.inputs[0])
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
r = sc.render; r.resolution_x, r.resolution_y, r.resolution_percentage = w, h, 100; r.engine = "BLENDER_WORKBENCH"
sc.view_settings.view_transform = "Raw"; r.image_settings.file_format = "OPEN_EXR"; r.image_settings.color_depth = "32"; r.filepath = a[2] + ".out.exr"
bpy.ops.render.render(write_still=True)
o = bpy.data.images.load(a[2] + ".out.exr"); o.colorspace_settings.name = "Non-Color"; q = np.empty(w * h * 4, np.float32); o.pixels.foreach_get(q)
q = np.maximum(q.reshape(h, w, 4)[::-1, :, :3], 0)
for p in tmp + [a[2] + ".out.exr"]: os.remove(p)
np.savez(a[2] + ".stage.npz", q=q, x=x)
