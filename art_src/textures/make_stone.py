"""Stone for Level One, matched to the reference: grey and rust marble, cream and rose granite, sand."""
import sys
import numpy as np
from texlib import *

N = 2048


def marble_grey():
    u, v = grid(N)
    wu, wv = warp(u, v, 0.09, 3, 11, 4)
    cloud = norm01(fbm(wu, wv, 4, 6, 21))
    fine = norm01(fbm(wu, wv, 24, 5, 31, 0.62))
    base = mix(rgb(112, 105, 100), rgb(164, 155, 148), cloud)
    base = mix(base, rgb(156, 132, 124), ss(0.55, 0.95, norm01(fbm(wu, wv, 6, 4, 41))) * 0.35)   # pink bloom
    base = mix(base, rgb(128, 132, 122), ss(0.6, 0.95, norm01(fbm(u, v, 5, 4, 43))) * 0.28)       # green-grey bloom
    base = base * (0.80 + 0.40 * fine)[..., None]
    cu, cv = warp(u, v, 0.05, 5, 51, 5)
    d, _ = cells(cu, cv, 46, 61)
    edge = d[1] - d[0]
    crack = 1 - ss(0.0, 0.055, edge)
    crack *= ss(0.30, 0.72, norm01(fbm(u, v, 7, 4, 71)))
    base = mix(base, rgb(62, 60, 58), crack * 0.44)
    halo = (1 - ss(0.0, 0.32, edge)) * 0.13
    base = base * (1 - halo)[..., None]
    lv = ridged(*warp(u, v, 0.12, 4, 81, 4), 3, 3, 91, sharp=26)                                   # pale calcite veins
    brk = ss(0.35, 0.8, norm01(fbm(u, v, 6, 4, 97)))
    base = mix(base, rgb(214, 207, 199), ss(0.62, 1.0, norm01(lv, 5, 99.8)) * 0.42 * brk)
    grain = np.random.default_rng(5).normal(0, 0.020, (N, N)).astype(F)
    base = base + blur(grain, 0.7)[..., None] * 1.4
    return save("marble_grey", base)


def marble_rust():
    u, v = grid(N)
    wu, wv = warp(u, v, 0.13, 3, 12, 5)
    a = norm01(fbm(wu, wv, 4, 6, 22, 0.55))
    b = norm01(fbm(*warp(u, v, 0.10, 6, 14, 4), 9, 5, 32, 0.6))
    base = mix(rgb(92, 60, 48), rgb(146, 100, 80), a)
    base = mix(base, rgb(168, 126, 108), ss(0.62, 1.0, b) * 0.5)
    dark = ss(0.42, 0.85, norm01(fbm(*warp(u, v, 0.16, 4, 16, 5), 5, 6, 42, 0.58)))
    base = mix(base, rgb(58, 50, 46), dark * 0.80)
    vein = ridged(*warp(u, v, 0.15, 5, 18, 5), 5, 4, 52, 0.55, 14)
    base = mix(base, rgb(34, 27, 25), ss(0.30, 0.85, norm01(vein, 5, 99.5)) * 0.82)
    rv = ridged(*warp(u, v, 0.12, 4, 19, 4), 4, 3, 62, 0.5, 30)
    base = mix(base, rgb(214, 160, 132), ss(0.5, 1.0, norm01(rv, 5, 99.8)) * 0.42)
    base = base * (0.84 + 0.32 * norm01(fbm(u, v, 48, 4, 72, 0.65)))[..., None]
    grain = np.random.default_rng(6).normal(0, 0.020, (N, N)).astype(F)
    return save("marble_rust", base + blur(grain, 0.7)[..., None] * 1.2)


def granite_cream():
    """Column shafts: cream, salmon and rose, with olive in the hollows, drawn out along the shaft like the reference."""
    u, v = grid(N)
    wu, wv = warp(u, v, 0.028, 9, 13, 4)
    a = norm01(fbm(wu, wv, 13, 6, 23, 0.58, fy=7))
    b = norm01(fbm(wu, wv, 17, 5, 33, 0.60, fy=9))
    c = norm01(fbm(wu, wv, 11, 5, 37, 0.58, fy=6))
    base = mix(rgb(196, 128, 102), rgb(232, 204, 152), ss(0.42, 0.72, a))          # salmon to cream
    base = mix(base, rgb(186, 98, 88), ss(0.58, 0.88, b) * 0.78)                   # rose
    base = mix(base, rgb(128, 118, 90), ss(0.62, 0.92, c) * 0.62)                  # olive in the hollows
    base = mix(base, rgb(246, 226, 180), ss(0.74, 0.98, norm01(fbm(u, v, 30, 4, 43, 0.62, fy=17))) * 0.55)
    d, i = cells(*warp(u, v, 0.004, 60, 53, 3), 42000, 63)
    r = np.random.default_rng(8).random(42000).astype(F)[i]
    base = base * (0.84 + 0.30 * blur(r, 0.8))[..., None]
    clump = ss(0.35, 0.8, norm01(fbm(u, v, 14, 4, 57, fy=8)))
    base = mix(base, rgb(112, 70, 58), blur((r > 0.82).astype(F), 1.1) * 0.70 * clump)
    vein = norm01(ridged(*warp(u, v, 0.05, 9, 73), 10, 4, 83, 0.55, 20, fy=6), 5, 99.6)
    base = mix(base, rgb(66, 54, 46), ss(0.40, 1.0, vein) * 0.52)
    h = norm01(fbm(u, v, 40, 4, 93)) * 0.7 + r * 0.3
    save("granite_cream_n", normal_from_height(h, 1.0), 95)
    return save("granite_cream", base)


def granite_rose():
    """Hoops: dense rose-red granite, finely speckled."""
    u, v = grid(N)
    d, i = cells(*warp(u, v, 0.008, 40, 54, 3), 15000, 64)
    r = np.random.default_rng(9).random(15000).astype(F)
    t = r[i]
    base = mix(rgb(108, 60, 55), rgb(152, 97, 87), t)
    base = mix(base, rgb(92, 44, 42), ((t < 0.17)).astype(F) * 0.80)
    base = mix(base, rgb(196, 146, 130), ((t > 0.89)).astype(F) * 0.66)
    base = mix(base, rgb(58, 38, 38), ((t > 0.475) & (t < 0.52)).astype(F) * 0.75)
    base = base * (0.78 + 0.42 * norm01(fbm(*warp(u, v, 0.05, 5, 74), 6, 5, 84)))[..., None]
    base = mix(base, rgb(176, 118, 84), ss(0.55, 0.95, norm01(fbm(u, v, 7, 4, 94))) * 0.30)
    base = base * (1 - 0.22 * (1 - ss(0.0, 0.16, d[1] - d[0])))[..., None]
    save("granite_rose_n", normal_from_height(t * 0.5 + norm01(fbm(u, v, 60, 3, 95)) * 0.5, 0.9), 95)
    return save("granite_rose", base)


def sand():
    n = 1024
    u, v = grid(n)
    g = np.random.default_rng(10).random((n, n)).astype(F)
    g = norm01(blur(g, 0.8))
    c = norm01(fbm(u, v, 6, 5, 25))
    base = mix(rgb(124, 84, 72), rgb(186, 138, 122), c)
    base = mix(base, rgb(74, 46, 42), (g < 0.22).astype(F) * 0.6)
    base = mix(base, rgb(236, 208, 188), (g > 0.86).astype(F) * 0.7)
    rip = 0.5 + 0.5 * np.sin((v * 14 + 0.10 * fbm(u, v, 4, 4, 35) * 14) * 2 * np.pi).astype(F)
    save("sand_n", normal_from_height(g * 1.2 + rip * 9.0, 0.8), 95)
    return save("sand", base * (0.86 + 0.24 * rip)[..., None])


def polish():
    """Shared surface wear for polished stone and metal: R smudges, G fine scratches, B dust."""
    n = 1024
    u, v = grid(n)
    sm = norm01(fbm(*warp(u, v, 0.2, 3, 26), 5, 6, 36, 0.6))
    rng = np.random.default_rng(46)
    sc = np.zeros((n, n), F)
    for _ in range(900):
        x, y, a, L = rng.random() * n, rng.random() * n, rng.random() * np.pi, int(rng.integers(20, 260))
        t = np.arange(L)
        c = rng.normal(0, 0.0016)
        xs = (x + np.cos(a + c * t) * t).astype(int) % n
        ys = (y + np.sin(a + c * t) * t).astype(int) % n
        sc[ys, xs] = np.maximum(sc[ys, xs], rng.random() ** 2)
    sc = np.clip(blur(sc, 0.6) * 1.8, 0, 1)
    du = ss(0.55, 0.95, norm01(fbm(u, v, 40, 4, 56, 0.7)))
    return save("polish", np.stack([sm, sc, du], -1), 92)


ALL = dict(marble_grey=marble_grey, marble_rust=marble_rust, granite_cream=granite_cream, granite_rose=granite_rose, sand=sand, polish=polish)
if __name__ == "__main__":
    for k in (sys.argv[1:] or ALL):
        print(ALL[k](), flush=True)
