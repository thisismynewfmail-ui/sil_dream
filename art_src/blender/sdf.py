"""Sculpting with distance fields: smooth, seamless bodies. numpy only, so it runs inside Blender."""
import math
import numpy as np
import bmesh
import bpy
from mathutils import Vector
import sdlib as L


def V(*p):
    return np.array(p, float)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def sphere(P, c, r):
    return np.linalg.norm(P - np.array(c, float), axis=-1) - r


def ellipsoid(P, c, r):
    q = (P - np.array(c, float)) / np.array(r, float)
    k0 = np.linalg.norm(q, axis=-1)
    k1 = np.linalg.norm(q / np.array(r, float), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-9)


def cone(P, a, b, ra, rb):
    """Round cone from a (radius ra) to b (radius rb)."""
    a, b = np.array(a, float), np.array(b, float)
    ba = b - a
    l2 = ba @ ba
    t = np.clip(((P - a) @ ba) / l2, 0, 1)
    return np.linalg.norm(P - a - t[..., None] * ba, axis=-1) - (ra + (rb - ra) * t)


def box(P, c, h, r=0.0):
    q = np.abs(P - np.array(c, float)) - (np.array(h, float) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def chain(P, pts, rad, k=0.0):
    d = None
    for i in range(len(pts) - 1):
        c = cone(P, pts[i], pts[i + 1], rad[i], rad[i + 1])
        d = c if d is None else smin(d, c, k)
    return d


def mesh(name, f, lo, hi, step, mat, smooth_iter=2, decimate=None):  # noqa
    """Naive surface nets over f(P). Returns a Blender object."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.ceil((hi - lo) / step).astype(int) + 1
    ax = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    D = np.empty(n, np.float32)
    for i0 in range(0, n[0], 24):                       # slabs keep memory flat
        X, Y, Z = np.meshgrid(ax[0][i0:i0 + 24], ax[1], ax[2], indexing="ij")
        D[i0:i0 + 24] = f(np.stack([X, Y, Z], -1))
    S = D < 0
    c = [S[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cnt = sum(x.astype(np.int8) for x in c)
    act = (cnt > 0) & (cnt < 8)
    idx = np.argwhere(act)
    ids = -np.ones(act.shape, np.int64)
    ids[act] = np.arange(len(idx))
    pos, w = np.zeros((len(idx), 3)), np.zeros(len(idx))
    for a in range(3):                                  # average the edge crossings of each cell
        for u in (0, 1):
            for v in (0, 1):
                o = [0, 0, 0]
                b1, b2 = [x for x in range(3) if x != a]
                o[b1], o[b2] = u, v
                p = idx + o
                q = p.copy()
                q[:, a] += 1
                d0, d1 = D[tuple(p.T)], D[tuple(q.T)]
                cr = (d0 < 0) != (d1 < 0)
                t = np.where(cr, d0 / np.where(cr, d0 - d1, 1), 0)
                e = p.astype(float)
                e[:, a] += t
                pos += e * cr[:, None]
                w += cr
    pos = lo + pos / w[:, None] * step
    F = []
    for a in range(3):
        b1, b2 = (a + 1) % 3, (a + 2) % 3
        sl0, sl1 = [slice(None)] * 3, [slice(None)] * 3
        sl0[a], sl1[a] = slice(0, -1), slice(1, None)
        s0, s1 = S[tuple(sl0)], S[tuple(sl1)]
        ed = np.argwhere(s0 != s1)
        ok = (ed[:, b1] > 0) & (ed[:, b2] > 0) & (ed[:, b1] < n[b1] - 1) & (ed[:, b2] < n[b2] - 1)
        ed = ed[ok]
        flip = s0[tuple(ed.T)]
        q = []
        for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
            c_ = ed.copy()
            c_[:, b1] -= u
            c_[:, b2] -= v
            q.append(ids[tuple(c_.T)])
        q = np.stack(q, 1)
        q[~flip] = q[~flip][:, ::-1]
        F.append(q)
    F = np.concatenate(F)
    F = F[(F >= 0).all(1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(pos.tolist(), [], F.tolist())
    me.materials.append(L.mat(mat))
    o = L.link(bpy.data.objects.new(name, me))
    if smooth_iter:
        L.modifier(o, "SMOOTH", factor=.5, iterations=smooth_iter)
    if decimate:
        L.modifier(o, "DECIMATE", ratio=min(1.0, decimate / max(1, len(F) * 2)))
    L.shade(o, 180)
    L.uv_box(o)
    return o
