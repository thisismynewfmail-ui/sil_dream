"""Tileable procedural texture toolkit. Everything wraps, so nothing seams."""
import os
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image

OUT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures"))
F = np.float32


def grid(n, m=None):
    m = m or n
    u, v = np.meshgrid((np.arange(n, dtype=F) + 0.5) / n, (np.arange(m, dtype=F) + 0.5) / m)
    return u, v


def noise(u, v, freq, seed, fy=None):
    """Periodic gradient noise at arbitrary coordinates, about -1..1."""
    fx, fy = int(freq), int(fy or freq)
    r = np.random.default_rng(seed)
    ang = r.random((fy, fx), dtype=F) * 2 * np.pi
    gx, gy = np.cos(ang), np.sin(ang)
    x, y = u * fx, v * fy
    x0, y0 = np.floor(x), np.floor(y)
    dx, dy = x - x0, y - y0
    x0, y0 = x0.astype(np.int32) % fx, y0.astype(np.int32) % fy
    x1, y1 = (x0 + 1) % fx, (y0 + 1) % fy
    sx = dx * dx * dx * (dx * (dx * 6 - 15) + 10)
    sy = dy * dy * dy * (dy * (dy * 6 - 15) + 10)
    a = gx[y0, x0] * dx + gy[y0, x0] * dy
    b = gx[y0, x1] * (dx - 1) + gy[y0, x1] * dy
    c = gx[y1, x0] * dx + gy[y1, x0] * (dy - 1)
    d = gx[y1, x1] * (dx - 1) + gy[y1, x1] * (dy - 1)
    top = a + sx * (b - a)
    return ((top + sy * ((c + sx * (d - c)) - top)) * 1.55).astype(F)


def fbm(u, v, freq, octaves, seed, gain=0.5, fy=None):
    out, amp, tot = np.zeros(np.broadcast(u, v).shape, F), 1.0, 0.0
    fy = fy or freq
    for i in range(octaves):
        out += amp * noise(u, v, freq * 2 ** i, seed + i * 101, fy * 2 ** i)
        tot += amp
        amp *= gain
    return out / tot


def ridged(u, v, freq, octaves, seed, gain=0.5, sharp=2.0, fy=None):
    out, amp, tot = np.zeros(np.broadcast(u, v).shape, F), 1.0, 0.0
    fy = fy or freq
    for i in range(octaves):
        out += amp * (1 - np.abs(noise(u, v, freq * 2 ** i, seed + i * 77, fy * 2 ** i))) ** sharp
        tot += amp
        amp *= gain
    return out / tot


def warp(u, v, amount, freq, seed, octaves=3):
    return (u + amount * fbm(u, v, freq, octaves, seed), v + amount * fbm(u, v, freq, octaves, seed + 999))


def cells(u, v, count, seed, k=2):
    """Periodic Worley. Returns distances (k nearest) and nearest id."""
    pts = np.random.default_rng(seed).random((count, 2))
    q = np.stack([np.mod(u, 1).ravel(), np.mod(v, 1).ravel()], 1).astype(np.float64)
    q[q >= 1.0] = 0.0
    d, i = cKDTree(pts, boxsize=1.0).query(q, k=k, workers=1)
    s = np.sqrt(count)
    return [(d[:, j].reshape(u.shape) * s).astype(F) for j in range(k)], i[:, 0].reshape(u.shape)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = t[..., None] if (np.ndim(t) == 2 and (np.ndim(a) in (1, 3) or np.ndim(b) in (1, 3))) else t
    return a * (1 - t) + b * t


def rgb(*c):
    return np.array(c, F) / 255.0


def norm01(x, lo=1, hi=99):
    a, b = np.percentile(x[::4, ::4], [lo, hi])
    return np.clip((x - a) / (b - a + 1e-9), 0, 1).astype(F)


def normal_from_height(h, strength):
    """Tangent-space normal map (OpenGL, +Y up) from a wrapped height field in 'pixels'."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def blur(x, s):
    return gaussian_filter(x, s if x.ndim == 2 else (s, s, 0), mode="wrap")


def save(name, img, q=93, png=False):
    os.makedirs(OUT, exist_ok=True)
    a = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    im = Image.fromarray(a)
    p = os.path.join(OUT, name + (".png" if png else ".jpg"))
    im.save(p, optimize=True) if png else im.save(p, quality=q, subsampling=0)
    return p


def orm(ao, rough, metal):
    return np.stack([ao, rough, metal], -1)
