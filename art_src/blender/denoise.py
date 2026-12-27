"""blender -b -P denoise.py -- in.npy out.npy     Open Image Denoise on a lightmap, gutters filled first."""
import os, sys, bpy
import numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
x = np.load(a[0]).astype(np.float32); h, w, _ = x.shape
ok = x.sum(-1) > 1e-6
f, m = x.copy(), ok.copy()
for _ in range(14):                              # grow the islands so the denoiser never sees a hard black edge
    s, c = np.zeros_like(f), np.zeros((h, w), np.float32)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        s += np.roll(f * m[..., None], (dy, dx), (0, 1)); c += np.roll(m, (dy, dx), (0, 1))
    n = ~m & (c > 0); f[n] = (s / np.maximum(c, 1)[..., None])[n]; m |= n
f = np.clip(f, 0, 40)
im = bpy.data.images.new("i", w, h, alpha=False, float_buffer=True, is_data=True)
im.pixels.foreach_set(np.concatenate([f[::-1], np.ones((h, w, 1), np.float32)], -1).ravel()); im.update()
p = a[1] + ".tmp.exr"; im.filepath_raw = p; im.file_format = "OPEN_EXR"; im.save()
sc = bpy.context.scene; sc.use_nodes = True; t = sc.node_tree; t.nodes.clear()
i = t.nodes.new("CompositorNodeImage"); i.image = bpy.data.images.load(p); i.image.colorspace_settings.name = "Non-Color"
d = t.nodes.new("CompositorNodeDenoise"); d.use_hdr = True; d.prefilter = "NONE"
c = t.nodes.new("CompositorNodeComposite"); t.links.new(i.outputs[0], d.inputs[0]); t.links.new(d.outputs[0], c.inputs[0])
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
r = sc.render; r.resolution_x, r.resolution_y, r.resolution_percentage = w, h, 100; r.engine = "BLENDER_WORKBENCH"
sc.view_settings.view_transform = "Raw"; r.image_settings.file_format = "OPEN_EXR"; r.image_settings.color_depth = "32"; r.filepath = a[1] + ".out.exr"
bpy.ops.render.render(write_still=True)
o = bpy.data.images.load(a[1] + ".out.exr"); o.colorspace_settings.name = "Non-Color"; q = np.empty(w * h * 4, np.float32); o.pixels.foreach_get(q)
q = np.maximum(q.reshape(h, w, 4)[::-1, :, :3], 0)
q[~m] = 0
np.save(a[1], q.astype(np.float16)); os.remove(p); os.remove(a[1] + ".out.exr")
print("[sd] denoised", a[0].split("/")[-1], "mean before %.3f after %.3f" % (x[ok].mean(), q[ok].mean()))
