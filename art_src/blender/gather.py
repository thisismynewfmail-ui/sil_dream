"""python3 gather.py stage.npz geometry.npz out.npy     World-space gather for thin islands and island edges."""
import sys, time
import numpy as np
from scipy.ndimage import distance_transform_edt, label, maximum, median_filter
from scipy.spatial import cKDTree
S, G, t0 = np.load(sys.argv[1]), np.load(sys.argv[2]), time.time(); q, x, cov, thin, nor, pos = S["q"], S["x"], G["cov"], G["thin"], G["n"].astype(np.float32), G["p"].astype(np.float32)
lum = lambda c: c @ np.array([.3, .55, .15], np.float32)
D = distance_transform_edt(cov); lab, n = label(cov, np.ones((3, 3))); wide = np.concatenate([[0], maximum(D, lab, np.arange(1, n + 1))])[lab]      # how fat is the island this texel lives on
u = 1 - np.clip((wide - 8) / 8, 0, 1); u = np.maximum(u, np.clip((5 - D) / 2, 0, 1)) * cov; u[thin] = 1                                                                   # thin islands, and every edge
R = np.float32(.085); P = np.concatenate([pos / R, nor * 1.7], -1)
src = cov; T = cKDTree(P[src]); Lx = x[src]; todo = np.argwhere(u > .02); out = np.zeros((len(todo), 3), np.float32); lost = 0
for i in range(0, len(todo), 40000):
    c = todo[i:i + 40000]; d, k = T.query(P[c[:, 0], c[:, 1]], 72, distance_upper_bound=3.2, workers=-1); ok = np.isfinite(d); k = np.where(ok, k, 0); L = Lx[k]; l = lum(L); l = np.where(ok, l, np.nan)
    lone = ~ok.any(1); lost = lost + lone.sum(); l[lone, 0] = 1.0
    if lone.any(): L[lone, 0] = np.median(Lx[T.query(P[c[lone, 0], c[lone, 1]], 8, workers=-1)[1]], 1); d[lone, 0] = 0; ok[lone, 0] = True        # nobody near: ask the closest eight anyway
    md = np.nanmedian(l, 1, keepdims=True); W = np.exp(-(np.where(ok, d, 9) / 1.6) ** 2) * ok * (l > md * .22) * (l < md * 4.5 + .02); out[i:i + 40000] = (L * W[..., None]).sum(1) / np.maximum(W.sum(1), 1e-6)[:, None]
g = q.copy(); g[todo[:, 0], todo[:, 1]] = out; bad = ~np.isfinite(g).all(-1) | (cov & (lum(g) <= 0)); g[bad] = q[bad]
r = q * (1 - u[..., None]) + g * u[..., None]
known = cov | thin; _, (iy, ix) = distance_transform_edt(~known, return_indices=True); far = np.hypot(iy - np.arange(cov.shape[0])[:, None], ix - np.arange(cov.shape[1])[None]) > 7       # bleed outwards so filtering never touches black
r = r[iy, ix]; spots = 0
for _ in range(3):                                                                                                       # lone specks differ from the median of their neighbours; shadow edges do not
    m5 = np.stack([median_filter(r[..., c], 5) for c in range(3)], -1); e = np.abs(lum(r) - lum(m5)) / np.maximum(lum(m5), .01); t = np.clip((e - .05) / .07, 0, 1); spots += int((t[cov] > .5).sum()); r += (m5 - r) * t[..., None]
r[far] = 0; np.save(sys.argv[3], r.astype(np.float16))
print("[sd] gathered %d of %d texels on %d islands in %.0f s, %d alone, %d specks; mean raw %.3f final %.3f" % (len(todo), cov.sum(), n, time.time() - t0, lost, spots, x[cov].mean(), r[cov].mean()))
