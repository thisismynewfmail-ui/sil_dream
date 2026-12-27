"""Every sound effect, built from struck resonators, filtered noise and springs.  python3 make_sfx.py [name ...]"""
import sys, zlib
from multiprocessing import Pool
import synth as S
from synth import *

J = {}          # name -> (function(i), variations, rms level, mono)


def sfx(names, n=1, level=-18, mono=True):
    def deco(f):
        for q in (names if isinstance(names, (list, tuple)) else [names]): J[q] = (f, n, level, mono, q)
        return f
    return deco


R = lambda a, b: float(S.rng.uniform(a, b))


def seq(d, *ev):
    """Mono timeline: (time, sound, gain)."""
    o = np.zeros(int(d * SR))
    for t, x, g in ev:
        i = int(t * SR); x = x if x.ndim == 1 else x.mean(1); n = min(len(x), len(o) - i)
        if n > 0: o[i:i + n] += x[:n] * g
    k = min(len(o), int(min(.06, d * .2) * SR)); o[-k:] *= np.linspace(1, 0, k) ** 2; return o


def nb(d, a, b, at=.002, de=None): x = bp(noise(d), a, b); return x * env(len(x), at, de or d * .35, 0, d * .2)
def low(d, a, b): return nb(d, a, b)
def thump(f=70, d=.12, g=1.0): return sweep(f * 1.7, f, d, .4) * env(int(d * SR), .002, d * .4, 0, .02) * g
def rev(x): return x[::-1].copy()
def shp(x, *pts):
    """Multiply by a line drawn through (fraction, gain) points."""
    p = np.linspace(0, 1, len(x)); e = np.interp(p, [a for a, _ in pts], [b for _, b in pts]); return x * (e if x.ndim == 1 else e[:, None])
def ratchet(n, d, f=1900, jit=.12):
    o = np.zeros(int((d + .15) * SR)); ts = np.linspace(0, d, n) + S.rng.normal(0, d / n * jit, n)
    for k, t in enumerate(ts):
        c = modal([f * R(.96, 1.04), f * 1.62, f * 2.7, 420], [.014, .010, .006, .03], [1, .6, .4, .5], .1) + pad1(click(1.5, 2500) * .6, .1); i = max(0, int(t * SR)); m = min(len(c), len(o) - i); o[i:i + m] += c[:m] * R(.7, 1)
    return o
def spring(f=180, d=1.1, g=1.0):
    """A loose clock spring: a chirping comb that keeps folding over itself."""
    t = T(d); o = np.zeros_like(t)
    for k in range(1, 9): o += np.sin(TAU * (f * k * t + 9 * k ** .5 * np.sin(TAU * 11 * t) * np.exp(-t * 3) / k)) * np.exp(-t * (2.2 + k * .9)) / k ** .8
    return o * g * env(len(t), .001, 9, 0, .1)
def creak(d, f0, f1, g=1.0):
    n = int(d * SR); p = np.linspace(0, 1, n); f = f0 * (f1 / f0) ** p * (1 + .10 * np.interp(p, np.linspace(0, 1, 9), S.rng.normal(0, 1, 9))); ph = np.cumsum(f) / SR; tr = np.zeros(n); k = np.nonzero(np.diff(np.floor(ph)))[0]; tr[k] = S.rng.uniform(.5, 1, len(k))
    x = fftconvolve(tr, modal([310, 640, 1130, 1890, 2900], [.018, .014, .010, .007, .004], [1, .9, .7, .4, .2], .09))[:n]; return x * np.sin(np.pi * p) ** .5 * g
def whoosh(d, a, b, peak=.4):
    n = int(d * SR); x = noise(d); p = np.linspace(0, 1, n); o = np.zeros(n); W = 2048; H = W // 2; w = np.hanning(W)
    for i in range(0, n - W, H):
        c = a * (b / a) ** (i / n); seg = x[i:i + W] * w; X = np.fft.rfft(seg); f = np.fft.rfftfreq(W, 1 / SR); X *= np.exp(-(np.log(np.maximum(f, 1) / c)) ** 2 / .22); o[i:i + W] += np.fft.irfft(X, W)
    return o * np.where(p < peak, p / peak, (1 - p) / (1 - peak)) ** 1.6


# ------------------------------------------------------------ what the world is made of
MAT = {  # modes, decays, noise band, noise length, thump, ring
    "marble": ([1880, 2950, 4300, 6100], [.013, .010, .007, .004], (1500, 9000), .016, 112, .7), "granite": ([1180, 1920, 2750, 4100], [.014, .010, .007, .004], (700, 6000), .024, 96, .55),
    "metal": ([415, 688, 1130, 1840, 2610, 3900], [.17, .14, .10, .07, .05, .03], (1200, 8000), .010, 90, .8), "wood": ([172, 326, 561, 905, 1410], [.060, .045, .032, .020, .012], (300, 3000), .020, 86, .9),
    "glass": ([2310, 3720, 5380, 7650, 9900], [.075, .055, .04, .025, .015], (4000, 14000), .008, 120, .8), "enamel": ([640, 1260, 2130, 3420, 5100], [.075, .055, .035, .022, .012], (1800, 9000), .010, 100, .8),
    "cloth": ([140], [.02], (150, 1100), .060, 72, .1), "carpet": ([120], [.02], (120, 900), .070, 68, .1), "tile": ([1520, 2560, 3880, 5600], [.020, .015, .010, .006], (2000, 10000), .013, 105, .65),
    "concrete": ([520, 980], [.012, .008], (400, 4200), .030, 92, .2), "duct": ([92, 187, 303, 468, 722, 1105, 1690], [.32, .30, .24, .18, .12, .08, .05], (500, 5000), .012, 60, 1.1),
    "plaster": ([235, 418, 760], [.03, .02, .012], (300, 3200), .030, 84, .4), "sand": ([110], [.02], (1000, 7500), .110, 64, .08), "chrome": ([1310, 2620, 3950, 5310, 7900], [.13, .10, .07, .05, .03], (3000, 12000), .007, 100, .8),
    "plastic": ([815, 1420, 2330, 3600], [.026, .020, .014, .009], (1200, 7000), .012, 100, .6), "silicone": ([150, 260], [.05, .03], (120, 1300), .060, 74, .3), "shadow": ([62, 93], [.20, .16], (180, 900), .200, 44, .5)}


def strike(mat, hard=1.0, d=None, size=1.0):
    m, k, (a, b), nl, th, ring = MAT[mat]; d = d or max(.18, max(k) * 5 + .05); m = np.array(m) / size ** .6; k = np.array(k) * size ** .5
    x = modal(m, k, [ring * R(.55, 1) / (i + 1) ** (.75 - .35 * hard) for i in range(len(m))], d, .015); n = nb(max(nl * 2.5, .02), a, min(b, a * 1.2 + (b - a) * (.35 + .65 * hard)), .0008, nl)
    x += pad1(n * (.25 + .55 * hard), d); return x + pad1(thump(th / size ** .4, min(.16, d), .30 + .26 * min(size, 2)), d)


@sfx(["step_" + m for m in MAT], 5, -22, False)
def step(i, name):
    m = name[5:]; h = R(.42, .68); g = R(.055, .085)
    if m == "shadow":       # an exhale under each foot, and a floor that agrees to be there
        x = rev(nb(.16, 180, 1100, .05, .1)) * .5; y = modal([48, 72, 1870 * R(.97, 1.03), 2810], [.13, .11, .09, .06], [1, .5, .045, .03], .42); return space(seq(.5, (0, x, .5), (.10, y, 1)), .8, .25, 1800)
    if m == "sand":
        x = np.zeros(int(.24 * SR))
        for _ in range(70): c = click(R(1, 5), R(900, 4000)); j = int(abs(S.rng.normal(.05, .045)) * SR); q = min(len(c), len(x) - j); x[j:j + q] += c[:q] * R(.05, .35)
        return st(x + pad1(thump(60, .1, .5), .24))
    a = strike(m, h); b = strike(m, h * .55); scuff = nb(.07, 900, 5200, .02, .03) * (.10 if MAT[m][5] > .3 else .05)
    x = seq(max(.36, len(a) / SR + g), (0, a, 1), (g, b, .55), (g * .4, scuff, 1)); return pan(x, .18 * (-1) ** i)


@sfx(["thud_" + m for m in MAT], 3, -17)
def thud(i, name):
    m = name[5:]; a = strike(m, .8, size=1.7); b = strike(m, .5, size=1.5); c = strike(m, .3, size=1.4)
    return seq(max(.6, len(a) / SR + .1), (0, a, 1), (0, thump(58, .18), .8), (R(.07, .11), b, .32), (R(.16, .22), c, .14))


@sfx(["hit_marble", "hit_metal", "hit_wood", "hit_glass", "hit_soft", "hit_enamel"], 4, -16)
def hit(i, name):
    m = {"soft": "silicone"}.get(name[4:], name[4:]); x = seq(.85, (0, strike(m, 1.0, .6, .8), 1), (0, click(4, 1800), .8), (0, thump(120, .07), .5))
    if m in ("marble", "wood", "enamel"):
        for _ in range(9): c = strike(m, .4, .12, .35); j = int(R(.05, .5) * SR); q = min(len(c), len(x) - j); x[j:j + q] += c[:q] * R(.03, .16)
    if m == "metal": z = sweep(R(3200, 4200), R(1100, 1700), .42, .7) * env(int(.42 * SR), .004, .13, 0, .1); x[:len(z)] += z * .22
    if m == "glass": x[:int(.5 * SR)] += modal([3100, 4650, 6900, 8800], [.12, .09, .06, .04], [.5, .4, .3, .2], .5, .05)
    return x


@sfx(["break_" + m for m in MAT if m not in ("carpet", "duct", "shadow", "sand")], 3, -15)
def brk(i, name):
    m = name[6:]; d = 1.7; x = seq(d, (0, strike(m, 1.0, .9, 1.9), 1), (0, nb(.25, 300, 9000, .001, .07), .9), (0, thump(52, .25), 1.1)); nf = {"glass": 95, "enamel": 60, "marble": 55, "plaster": 45, "chrome": 40, "metal": 26}.get(m, 34)
    for _ in range(nf):
        t = .02 + S.rng.exponential(.28)
        if t > d - .25: continue
        c = strike(m, R(.5, 1), .22, R(.12, .7)); j = int(t * SR); q = min(len(c), len(x) - j); x[j:j + q] += c[:q] * R(.06, .4) * np.exp(-t * 1.3)
    return x


# ------------------------------------------------------------ hands and body
@sfx("grab", 2, -22, False)
def _(i, n): return pan(seq(.22, (0, nb(.09, 200, 2200, .008, .03), .7), (.03, thump(90, .08), .7), (.02, strike("silicone", .4), .5)))
@sfx("throw", 2, -20, False)
def _(i, n): return st(whoosh(.36, 380, 1500, .35)) + st(pad1(nb(.06, 200, 1500, .004, .02) * .4, .36))
@sfx("jump", 2, -23, False)
def _(i, n): return st(seq(.3, (0, nb(.10, 150, 1500, .02, .04), .7), (.03, whoosh(.24, 260, 700, .4), .8)))
@sfx("mantle", 2, -20, False)
def _(i, n): return st(seq(.62, (0, strike("silicone", .8), .8), (.05, nb(.30, 250, 2600, .08, .12), .6), (.34, strike("silicone", .6), .9), (.36, thump(66, .14), .9)))
@sfx("land_soft", 1, -17, False)
def _(i, n): return st(seq(1.3, (0, thump(48, .3), 1.2), (.0, nb(.5, 100, 900, .01, .14), .9), (.10, nb(.7, 200, 1600, .1, .2), .35), (.32, thump(60, .12), .4)))
@sfx("hurt", 3, -14, False)
def _(i, n):
    x = seq(.75, (0, strike("silicone", 1.0, .3, 1.5), 1), (0, thump(62, .22), 1.2)); w = modal([1244, 1318, 2637], [.20, .22, .08], [.16, .16, .08], .75); return pan(x, .15 * (-1) ** i) + pan(w, -.3)
@sfx("death", 1, -15, False)
def _(i, n):
    t = T(4.2); x = sum(np.sin(TAU * np.cumsum(mtof(m) * 2 ** (-t * R(.25, .4))) / SR) * np.exp(-t * .55) for m in (50, 53, 57, 62, 65)) * .16; steps = np.maximum(1, (t * 9).astype(int)); h = (steps * 180 % len(t)); y = np.round(x * (14 - 2.6 * t)) / (14 - 2.6 * t).clip(1.5)
    return space(pan(y, 0) + pan(pad1(thump(38, 1.0), 4.2) * .8), 3.5, .4, 2600)
@sfx("use_nothing", 1, -24, False)
def _(i, n): return st(seq(.16, (0, strike("plastic", .3, .1), .7), (.05, thump(140, .06), .5)))
@sfx("paper", 3, -23, False)
def _(i, n):
    d = .55; x = np.zeros(int(d * SR))
    for _ in range(60): c = nb(R(.004, .03), R(900, 2500), R(5000, 11000), .001); j = int(abs(S.rng.normal(.2, .12)) * SR); q = min(len(c), len(x) - j); x[j:j + max(q, 0)] += c[:max(q, 0)] * R(.05, .5)
    return pan(shp(x + whoosh(d, 1500, 4200) * .3, (0, .3), (.3, 1), (1, .1)), R(-.3, .3))
@sfx("draw", 2, -22, False)
def _(i, n): return st(seq(.34, (0, nb(.12, 300, 3000, .02, .05), .6), (.10, strike("plastic", .7), .8), (.16, strike("metal", .3, .16, .4), .3)))
@sfx("dry", 2, -20, False)
def _(i, n): return st(seq(.14, (0, tick(1), 1), (.045, tock(.6), .8)))
@sfx(["torch_on", "torch_off"], 1, -21, False)
def _(i, n):
    u = n == "torch_on"; x = seq(.5, (0, strike("plastic", .9, .1, .5), 1), (.018, tick(.6), .7)); h = modal([118, 236, 354, 4200], [.18, .14, .1, .05], [.3, .2, .15, .06], .48); return st(x + pad1(h if u else h * .25, .5))
@sfx("take_hand", 1, -18, False)
def _(i, n):
    x = seq(1.6, (0, strike("silicone", .6, .3, 2.2), 1), (.12, nb(.45, 120, 900, .1, .2), .6), (.42, strike("silicone", 1, .3, 1.4), .8), (.55, rev(nb(.35, 300, 3200, .1, .2)), .5), (.90, strike("silicone", .9, .25, 1.0), 1), (.905, thump(70, .2), .8)); return space(st(x) + pan(pad1(np.concatenate([np.zeros(int(.9 * SR)), glass(74, 1, .5)[:int(.7 * SR)]]), 1.6)) * .5, 1.4, .25)


# ------------------------------------------------------------ tools
@sfx("ray_fire", 3, -13, False)
def _(i, n):          # a camera shutter that happens to be a gun
    d = .9; z = sweep(5200, 210, .20, .30) * env(int(.20 * SR), .0005, .05, 0, .03); s = modal([1046.5, 2093, 3140, 4186], [.32, .22, .12, .07], [.4, .3, .18, .1], d, .002); x = seq(d, (0, z, 1), (0, thump(74, .16), 1.3), (0, click(5, 1200), 1.1), (.0, nb(.12, 500, 6500, .0005, .03), .8), (.07, tick(1), .35), (0, s, .5))
    return space(pan(sat(x, 1.6), 0) + pan(pad1(whoosh(.4, 2600, 600, .1), d) * .3, .4 * (-1) ** i), .7, .16, 7000)
@sfx("ray_bounce", 3, -17)
def _(i, n): return seq(.6, (0, modal([1568, 2349, 3136, 4699], [.22, .16, .1, .06], [.6, .5, .4, .2], .6, .003), 1), (0, click(2, 4000), .5), (0, sweep(2600, 1400, .08, .5) * env(int(.08 * SR), .001, .03, 0, .02), .5))
@sfx("ray_preview", 1, -26, False)
def _(i, n): return st(seq(.12, (0, modal([2093, 3136], [.03, .02], [.6, .4], .12), 1)))
@sfx("ray_reload", 1, -19, False)
def _(i, n):          # take the exposed plate out, blow on it, put a new one in
    x = seq(1.35, (0, strike("plastic", .9, .14), .9), (.05, strike("metal", .5, .2, .5), .4), (.20, whoosh(.30, 700, 1800, .4), .35), (.58, strike("glass", .5, .2, 1.2), .5), (.70, nb(.14, 600, 4000, .04, .06), .4), (.88, strike("plastic", 1, .14, 1.2), 1), (.90, strike("metal", .7, .25, .7), .5), (1.06, ratchet(5, .14, 2300), .5)); return pan(x, .15)
@sfx("tess_fire", 3, -12, False)
def _(i, n):          # triangles: a cone of small hard edges
    d = .95; x = seq(d, (0, thump(50, .3), 1.7), (0, nb(.18, 180, 7000, .0005, .05), 1.4), (0, click(6, 900), 1.0))
    for _ in range(26): c = strike("enamel", .9, .10, R(.10, .32)); j = int((.004 + abs(S.rng.normal(0, .05))) * SR); q = min(len(c), len(x) - j); x[j:j + q] += c[:q] * R(.1, .35)
    x += pad1(modal([233, 466, 700, 1165], [.20, .13, .09, .05], [.5, .4, .3, .2], .8), d); return space(pan(sat(x, 1.8), .08 * (-1) ** i), .8, .15, 5200)
@sfx("tess_hit", 3, -18)
def _(i, n):
    x = np.zeros(int(.5 * SR))
    for _ in range(18): c = strike("enamel", 1, .12, R(.10, .35)); j = int(abs(S.rng.normal(0, .07)) * SR); q = min(len(c), len(x) - j); x[j:j + q] += c[:q] * R(.15, .5)
    return x
@sfx("tess_pump", 1, -17, False)
def _(i, n): return pan(seq(.62, (0, strike("metal", .9, .2, .8), .8), (.0, nb(.12, 400, 3500, .02, .05), .6), (.21, strike("metal", 1, .22, .65), 1), (.215, thump(95, .1), .8), (.23, modal([466, 932], [.08, .05], [.4, .2], .3), .5)), .1)
@sfx("tess_load", 3, -20, False)
def _(i, n): return pan(seq(.30, (0, strike("enamel", .6, .12, .5), .7), (.05, nb(.06, 700, 4500, .01, .02), .4), (.09, strike("metal", .7, .14, .45), .8)), .1)
@sfx("gizmo_grab", 1, -20, False)
def _(i, n): return space(st(seq(.5, (0, modal([523, 784, 1046], [.10, .09, .07], [.6, .5, .4], .4), 1), (.05, modal([1568, 2093], [.12, .08], [.4, .3], .4), .7), (0, click(2, 3000), .3))), .6, .2)
@sfx("gizmo_release", 1, -21, False)
def _(i, n): return space(st(seq(.5, (0, modal([1046, 1568], [.08, .06], [.6, .4], .3), .8), (.05, modal([523, 784], [.12, .10], [.6, .5], .4), 1))), .6, .2)
@sfx("gizmo_hold", 1, -24, False)
def _(i, n): return st(modal([392, 588, 784], [.2, .16, .12], [.5, .4, .3], .5) * env(int(.5 * SR), .03, 9, 0, .2))
@sfx("gizmo_push", 1, -16, False)
def _(i, n): return st(seq(.7, (0, thump(48, .35), 1.4), (0, whoosh(.45, 250, 1300, .15), 1), (0, modal([196, 392, 784], [.16, .12, .08], [.6, .4, .3], .5), .7)))
@sfx("gizmo_throw", 1, -15, False)
def _(i, n): return st(seq(.8, (0, thump(44, .4), 1.6), (0, whoosh(.6, 300, 2600, .18), 1.2), (0, sweep(260, 1040, .22) * env(int(.22 * SR), .004, .1, 0, .08), .5)))
@sfx("gizmo_fail", 1, -22, False)
def _(i, n): return st(seq(.34, (0, modal([220, 233, 440], [.09, .09, .05], [.6, .6, .3], .2), 1), (.11, modal([174, 185, 349], [.11, .11, .05], [.6, .6, .3], .22), 1)))
@sfx(["scale_up", "scale_down"], 1, -21, False)
def _(i, n): a, b = (330, 660) if n == "scale_up" else (660, 330); x = sweep(a, b, .16) * .5 + sweep(a * 1.5, b * 1.5, .16) * .35 + sweep(a * 3, b * 3, .16) * .12; return st(x * env(len(x), .012, 9, 0, .07))
@sfx("sample", 4, -23, False)
def _(i, n): return pan(modal([mtof(86 + (0, 2, 5, 7)[i]), mtof(98 + (0, 2, 5, 7)[i]), 7200], [.09, .06, .02], [.6, .35, .2], .3), R(-.5, .5))
@sfx("pickup_ammo", 1, -18, False)
def _(i, n): return space(st(seq(.7, (0, strike("enamel", .7, .15, .4), .7), (.06, strike("metal", .6, .2, .5), .5), (.10, celesta(81, 1, .5)[:int(.5 * SR)], .6), (.17, celesta(86, 1, .6)[:int(.5 * SR)], .7))), .8, .15)
@sfx("pickup_heal", 1, -18, False)
def _(i, n): return space(st(seq(1.4, *[(.07 * k, ep(m, .5, .5), .7) for k, m in enumerate((65, 69, 72, 76, 79))])), 1.6, .3)
@sfx("pickup_item", 1, -18, False)
def _(i, n): return space(st(seq(1.5, (0, strike("silicone", .4), .3), *[(.02 + .10 * k, glass(m, 1, .7), .6) for k, m in enumerate((74, 81, 86))])), 1.6, .3)
@sfx("pickup_weapon", 1, -16, False)
def _(i, n): return space(st(seq(2.4, (0, strike("metal", .9, .3, .9), .8), (.09, strike("plastic", .9, .2, 1.2), .7), (.18, ratchet(6, .18, 1700), .4), *[(.42 + .09 * k, bell(m, 2, .6), .5) for k, m in enumerate((62, 69, 74, 78))])), 2.0, .3)
@sfx("vend", 1, -17, False)
def _(i, n): return st(seq(1.9, (0, strike("metal", .6, .3, 1.4), .5), (.10, nb(.7, 90, 420, .1, .5) + pad1(np.sin(TAU * 58 * T(.7)) * .5 * env(int(.7 * SR), .08, 9, 0, .1), .7), .6), (.95, strike("metal", .8, .4, 2.2), .7), (1.02, thump(70, .2), 1.1), (1.15, strike("metal", .5, .3, 2.0), .5), (1.30, strike("enamel", .5, .2, 1.4), .3)))
@sfx("upgrade", 1, -17, False)
def _(i, n): return space(st(seq(2.0, *[(.055 * k, modal([mtof(m), mtof(m) * 2, mtof(m) * 3], [.10, .07, .04], [.6, .3, .15], .3), .6) for k, m in enumerate((62, 65, 69, 72, 76, 77, 81, 84))], (.46, bell(74, 1.5, .8), .7), (.46, thump(60, .2), .6))), 1.6, .3)


# ------------------------------------------------------------ clocks, and things that think they are clocks
def body(k=1.0): return modal([92, 148, 231, 352, 517], [.10, .08, .055, .035, .02], [1, .8, .55, .35, .2], .5) * k
@sfx(["gf_tick", "gf_tock"], 2, -17)
def _(i, n): a = n == "gf_tick"; return seq(.7, (0, tick(1.1) if a else tock(1.1), 1), (.003, body(1.0 if a else 1.15), .8), (.026, tick(.35), .5), (0, thump(74 if a else 62, .12), .7))
@sfx("gf_wind", 3, -17)
def _(i, n): return seq(1.5, (0, ratchet(13, 1.05, 1500, .06), .9), (.05, creak(1.0, 24, 46), .35), (1.12, strike("metal", .8, .3, 1.8), .6), (1.12, body(), .5))
@sfx("gf_key", 1, -17)
def _(i, n): return seq(1.6, (0, strike("metal", .6, .25, .6), .5), (.10, nb(.22, 1500, 7000, .05, .08), .25), (.36, strike("metal", .9, .3, .9), .9), (.37, body(), .5), (.75, creak(.4, 30, 22), .3), (1.08, strike("metal", 1, .35, 1.3), 1), (1.085, body(1.2), .7))
@sfx("gf_pendulum", 1, -17)
def _(i, n): h = modal([110, 220, 331, 523], [1.5, 1.1, .7, .4], [.5, .4, .2, .12], 3.2); return seq(3.4, (0, strike("metal", .8, .5, 2.4), .8), (.18, strike("metal", .6, .3, 1.4), .6), (.32, h, .7), (.5, whoosh(1.1, 110, 210, .5), 1.2), (1.6, whoosh(1.1, 200, 110, .5), 1.1), (1.0, tick(1), .5), (2.0, tock(1), .5))
@sfx("gf_second", 1, -17)
def _(i, n): return seq(4.6, (0, rev(glass(86, 1, .8)[:int(1.5 * SR)]), .8), (1.5, glass(74, 3, 1), .8), (1.5, glass(81, 3, .8), .6), (1.52, bell(62, 3, .7), .6), (1.5, thump(50, .4), .5))
@sfx("gf_door", 1, -19)
def _(i, n): return seq(1.6, (0, strike("wood", .8, .3, 1.2), .7), (.02, tick(1), .6), (.12, creak(1.1, 19, 42), .9), (1.25, strike("wood", .5, .3, 1.5), .7))
@sfx("bell_strike", 1, -14)
def _(i, n): f = 73.4; return seq(8.5, (0, modal([f, f * 2, f * 2.38, f * 3.0, f * 4.0, f * 5.02, f * 6.05, f * 8.4, f * 11], [6.0, 4.6, 3.4, 2.6, 2.9, 1.5, 1.1, .7, .4], [.7, 1, .55, .4, .8, .35, .3, .2, .12], 8.5, .0008), .8), (0, strike("metal", 1, .5, 3), .4), (0, thump(44, .5), 1.0), (0, nb(.05, 800, 5000, .001, .02), .4))
@sfx("last_stroke", 1, -12, False)
def _(i, n):
    x = J["bell_strike"][0](0, "bell_strike"); y = seq(9.5, (.0, x, 1), (0, thump(31, 2.2), 1.6), (0, modal([mtof(m) for m in (50, 57, 62, 66, 69, 74)], [3.2, 3, 2.8, 2.5, 2.2, 2], [.35] * 6, 7), .7)); w = np.stack([noise(3.0), noise(3.0)], -1); w = lp(w, 2200) * np.exp(-T(3.0) * 1.6)[:, None] * .4; z = st(y); z[:len(w)] += w; return space(z, 5.0, .35, 4200)
@sfx("one_second", 1, -13, False)
def _(i, n):          # all of time, for exactly as long as it takes to say so
    x = seq(3.2, (0, tock(1.4), 1.3), (0, thump(36, .9), 1.7), (.02, whoosh(1.0, 90, 1800, .85), 1.1), (1.0, tick(1.6), 1.5), (1.0, thump(46, .4), 1.1), (1.0, glass(74, 2, .8), .5), (1.0, glass(81, 2, .6), .4)); return space(st(x), 2.6, .35, 5200)
@sfx("time_starts", 1, -14, False)
def _(i, n):
    x = seq(4.0, (0, rev(modal([mtof(m) for m in (38, 45, 50, 57, 62)], [.5] * 5, [.5] * 5, 1.6)), 1), (1.55, thump(38, 1.0), 1.8), (1.55, tick(1.5), 1.2), *[(1.55 + .5 * k, tock(1.2) if k % 2 else tick(1.2), .9) for k in range(1, 5)], (1.55, bell(50, 2.4, 1), .8)); return space(st(x) + pad_to(st(rev(lp(noise(1.55), 1500) * np.exp(-T(1.55) * 2.5)) * .4), int(4.0 * SR)), 3.0, .3, 4200)
@sfx("dial_click", 4, -20)
def _(i, n): return seq(.28, (0, strike("marble", .9, .16, 1.5), .9), (.004, strike("metal", .5, .2, 1.1), .5), (0, thump(84, .10), .8))
@sfx("dial_set", 1, -16)
def _(i, n): return seq(1.6, (0, strike("marble", 1, .3, 2.6), 1), (0, thump(48, .4), 1.3), (.03, bell(57, 1.5, .8), .5), (.06, nb(.5, 200, 1800, .05, .2), .3))
@sfx("glass_turn", 1, -16)
def _(i, n): d = 3.0; g = shp(bp(brown(d), 60, 900) * 5 + creak(d, 15, 31) * .5, (0, .1), (.15, 1), (.75, .9), (1, .0)); return seq(d + .7, (0, g, 1), (0, whoosh(d, 90, 240, .5), 1.1), (d - .05, strike("marble", .9, .5, 3), .9), (d - .05, thump(46, .4), 1.1), (d, modal([1240, 1866, 2510], [.5, .4, .25], [.2, .15, .1], .6), .5))
@sfx("glass_set", 1, -16)
def _(i, n): return seq(2.8, (0, strike("glass", .9, .5, 3), .7), (0, thump(56, .3), 1), (.02, glass(69, 2, 1), .7), (.10, glass(76, 2, .8), .5), (.18, glass(81, 2, .7), .4))
@sfx("alarm_ring", 1, -14)
def _(i, n):
    d = 1.6; o = np.zeros(int(d * SR) + SR)
    for k in range(int(d * 26)): c = modal([2210 if k % 2 else 2480, 3630 if k % 2 else 4080, 6300], [.09, .06, .03], [1, .6, .3], .4, .001); j = int(k / 26 * SR); o[j:j + len(c)] += c[:len(o) - j] * R(.8, 1)
    n_ = int(int(d * 26) / 26 * SR); return fold(o, n_).mean(1)
@sfx("alarm_blast", 3, -9)
def _(i, n):
    x = seq(2.6, (0, thump(34, .9), 2.2), (0, nb(1.2, 40, 900, .001, .28), 2.6), (0, nb(.3, 500, 9000, .0005, .06), 1.6), (.01, spring(150, 1.3), .5), (.0, modal([2210, 2480, 3630], [.4, .4, .2], [.4, .4, .2], 1.0), .5))
    for _ in range(24): c = strike("metal", 1, .3, R(.15, .6)); j = int((.08 + S.rng.exponential(.35)) * SR); q = min(len(c), len(x) - j); x[j:j + max(q, 0)] += c[:max(q, 0)] * R(.05, .22)
    return sat(x, 1.8)


@sfx("tock_step", 3, -18)
def _(i, n): return seq(.5, (0, strike("wood", .9, .3, 2.0), 1), (.0, thump(64, .14), 1), (.02, tick(1), .6), (.05, strike("metal", .4, .2, 1.2), .25))
@sfx("tock_raise", 2, -17)
def _(i, n): return seq(.95, (0, ratchet(9, .55, 1300, .08), .9), (.0, creak(.6, 18, 60), .6), (.62, strike("metal", .9, .3, 1.5), .8), (.62, body(), .5))
@sfx("tock_strike", 3, -12)
def _(i, n): return seq(1.4, (0, whoosh(.12, 300, 900, .8), .8), (.08, strike("marble", 1, .5, 3.0), 1.1), (.08, thump(42, .5), 1.9), (.08, strike("wood", 1, .4, 2.4), 1), (.085, bell(45, 1.2, .9), .6), (.10, nb(.4, 200, 5000, .001, .1), .7))
@sfx("tock_stagger", 2, -16)
def _(i, n): return seq(1.2, (0, spring(210, .9), .7), (0, strike("wood", 1, .3, 1.8), 1), (.09, tick(1), .8), (.17, tock(1), .8), (.24, tick(1), .7), (.36, strike("metal", .6, .3), .4))
@sfx("tock_owed", 3, -15)
def _(i, n): return seq(1.6, (0, strike("wood", 1, .3, 1.5), 1), (0, bell(62, 1.5, .8), .7), (0, thump(58, .2), 1), (.01, click(4, 1500), .7), (.03, spring(320, .5), .25))
@sfx("tock_fall", 1, -17)
def _(i, n): return seq(2.6, (0, sweep(620, 70, 2.4, .8) * env(int(2.4 * SR), .02, 9, 0, .8), .25), (0, shp(ratchet(46, 2.2, 1500, .1), (0, 1), (1, .1)), .8), (0, whoosh(2.4, 700, 160, .3), .7))
@sfx("tock_die", 2, -12)
def _(i, n):
    x = seq(3.4, (0, strike("wood", 1, .5, 2.6), 1.2), (0, thump(40, .5), 1.7), (.01, spring(130, 2.0), .8), (.12, spring(240, 1.2), .4), (0, nb(.3, 200, 6000, .001, .08), 1), (.25, bell(50, 2.6, .8), .4))
    for k in range(34): c = strike(("metal", "wood", "enamel")[k % 3], .9, .3, R(.15, .8)); j = int((.05 + S.rng.exponential(.5)) * SR); q = min(len(c), len(x) - j); x[j:j + max(q, 0)] += c[:max(q, 0)] * R(.08, .32)
    for k in range(7): c = tick(1); j = int((1.1 + .16 * k * (1 + k * .16)) * SR); q = min(len(c), len(x) - j); x[j:j + max(q, 0)] += c[:max(q, 0)] * (.5 - .06 * k)
    return sat(x, 1.5)


@sfx("fugit_wings", 1, -20)
def _(i, n):          # two book-covers of a clock face, beating nine times a second
    r = 9; d = 2.0; o = np.zeros(int(d * SR) + SR)
    for k in range(int(r * d)): c = nb(.07, 250, 2600, .014, .024) * R(.8, 1); q = strike("enamel", .5, .06, .5) * .25; j = int(k / r * SR); o[j:j + len(c)] += c; o[j + 300:j + 300 + len(q)] += q
    t = T(d + 1); o += np.sin(TAU * 170 * t) * (.5 + .5 * np.sin(TAU * r * t)) * .10 + np.sin(TAU * 255 * t) * (.5 + .5 * np.sin(TAU * r * t + 1)) * .05; return fold(o, int(d * SR)).mean(1)
@sfx("fugit_wake", 2, -16)
def _(i, n): return seq(1.4, (0, ratchet(7, .16, 2600), .8), (.12, strike("enamel", 1, .3, .9), .8), (.18, sweep(700, 2100, .5, .6) * env(int(.5 * SR), .02, .3, 0, .15) * (1 + .6 * np.sin(TAU * 31 * T(.5))), .35), (.20, spring(520, .8), .3), *[(.30 + .11 * k, nb(.08, 250, 2600, .014, .03), .7) for k in range(7)])
@sfx("fugit_dive", 2, -15)
def _(i, n): d = 1.15; s = sweep(2500, 620, d, 1.3); return seq(1.3, (0, s * (1 + .4 * np.sin(TAU * 24 * T(d))) * env(len(s), .06, 9, 0, .15), .35), (0, whoosh(d, 900, 3200, .85), 1.3))
@sfx("fugit_die", 2, -13)
def _(i, n):
    x = seq(1.9, (0, strike("glass", 1, .4, 1.3), 1), (0, strike("enamel", 1, .4, 1.0), 1), (0, thump(76, .2), 1), (.02, spring(400, 1.1), .6), (0, sweep(1900, 300, .5, .7) * env(int(.5 * SR), .003, .2, 0, .1), .3))
    for _ in range(40): c = strike("glass", 1, .16, R(.15, .5)); j = int((.01 + S.rng.exponential(.25)) * SR); q = min(len(c), len(x) - j); x[j:j + max(q, 0)] += c[:max(q, 0)] * R(.06, .3)
    return x


def mouth(d, f0=92, g=1.0):
    """Something using a voice it has only heard through glass."""
    t = T(d); p = np.cumsum(f0 * (1 + .05 * np.sin(TAU * 3.1 * t) + .03 * np.interp(t, np.linspace(0, d, 12), S.rng.normal(0, 1, 12)))) / SR; s = 2 * (p % 1) - 1 + noise(d)[:len(t)] * .35; o = np.zeros(len(t))
    k = np.linspace(0, d, 8); F1 = np.interp(t, k, S.rng.uniform(280, 760, 8)); F2 = np.interp(t, k, S.rng.uniform(850, 2300, 8)); W = 2048; H = 512; w = np.hanning(W); fr = np.fft.rfftfreq(W, 1 / SR)
    for i in range(0, len(t) - W, H): X = np.fft.rfft(s[i:i + W] * w); X *= np.exp(-((fr - F1[i]) / 110) ** 2) + .6 * np.exp(-((fr - F2[i]) / 190) ** 2) + .15 * np.exp(-((fr - 3100) / 300) ** 2); o[i:i + W] += np.fft.irfft(X, W)
    return rev(o) * g
@sfx("under_loop", 1, -21)
def _(i, n): d = 6.0; x = mouth(d + 1.5, 74); y = mouth(d + 1.5, 111) * .5; b = bp(noise(d + 1.5), 300, 1500) * (.5 + .5 * np.sin(TAU * T(d + 1.5) / 3.0)) ** 2 * .5; z = (x + y) * env(len(x), 1.2, 99, 1, 1.2) + b * env(len(b), 1.2, 99, 1, 1.2) * .3; N = int((d + .3) * SR); return space(fold(z, N), 1.4, .3, 3000, tail=False).mean(1)
@sfx("under_step", 4, -21)
def _(i, n): return rev(pad1(strike("glass", .5, .22, 2.6) * .5 + strike("marble", .6, .22, 1.4), .24))
@sfx("under_wake", 1, -15)
def _(i, n): return seq(2.9, (0, rev(modal([mtof(m) for m in (62, 63, 69, 74, 75)], [.6] * 5, [.5] * 5, 2.0)), .8), (0, shp(mouth(2.0, 98), (0, 0), (1, 1)), .9), (1.98, strike("glass", 1, .6, 1.6), .9), (1.98, thump(44, .5), 1.2))
@sfx("under_touch", 2, -13, False)
def _(i, n): t = T(1.5); s = sum(np.sin(TAU * f * t + 3 * np.sin(TAU * 7 * t + q)) for q, f in enumerate((1661, 1760, 1865, 2489))) * np.exp(-t * 3.2) * .22; return space(pan(s, -.4) + pan(np.roll(s, 700), .4) + st(pad1(thump(40, .5), 1.5)) * 1.3 + st(shp(mouth(1.5, 130), (0, 1), (1, 0))) * .7, 2.0, .3, 6000)
@sfx("under_hit", 3, -15)
def _(i, n): return seq(.9, (0, strike("glass", 1, .5, 1.2), 1), (0, click(4, 2500), .8), (.01, shp(mouth(.5, 150), (0, 1), (1, 0)), 1.2), (0, thump(90, .12), .8))
@sfx("under_die", 1, -12)
def _(i, n):
    x = seq(4.2, (0, strike("glass", 1, 1.0, 2.6), 1.2), (0, nb(.4, 1500, 14000, .0005, .09), 1.2), (0, thump(38, .7), 1.8), (.05, shp(mouth(2.4, 120), (0, 1), (1, 0)), 1.2))
    for _ in range(170): c = strike("glass", 1, .22, R(.12, .9)); j = int((.01 + S.rng.exponential(.55)) * SR); q = min(len(c), len(x) - j); x[j:j + max(q, 0)] += c[:max(q, 0)] * R(.05, .32)
    return x


# ------------------------------------------------------------ sand and stone
def grains(d, rate, lo=1500, hi=9000):
    x = bp(noise(d), lo, hi) * .5; g = np.zeros(len(x)); k = S.rng.integers(0, len(x), int(d * rate)); g[k] = S.rng.normal(0, 1, len(k)) * 5; return x + bp(g, lo * .7, hi)
@sfx("sand_run", 1, -24)
def _(i, n): return fold(np.concatenate([grains(4.4, 2200)]) * env(int(4.4 * SR), .4, 99, 1, .4), int(4.0 * SR)).mean(1)
@sfx("sand_pour", 1, -20)
def _(i, n): return shp(grains(2.4, 1500, 900, 7000) + bp(brown(2.4), 80, 500) * 1.5, (0, 0), (.12, 1), (.6, .8), (1, 0))
@sfx("sand_spray", 2, -16)
def _(i, n): return seq(1.2, (0, shp(grains(1.1, 2600, 700, 9000), (0, 1), (.2, .6), (1, 0)), 1), (0, thump(70, .2), .9), (0, whoosh(.5, 900, 2500, .2), .7))
def rubble(d, dens, lo=.6, hi=3.2):
    o = np.zeros(int(d * SR))
    for _ in range(int(d * dens)): c = strike(("marble", "granite", "concrete")[int(R(0, 2.99))], R(.4, 1), .4, R(lo, hi)); j = int(R(0, d * .9) * SR); q = min(len(c), len(o) - j); o[j:j + q] += c[:q] * R(.1, .7)
    return o + bp(brown(d), 28, 260) * 2.2
@sfx("rubble_warn", 1, -17)
def _(i, n): return shp(rubble(2.0, 16, .3, 1.4) + creak(2.0, 9, 21) * .8, (0, 0), (.3, .7), (.9, 1), (1, .2))
@sfx("rubble_fall", 1, -12)
def _(i, n): return shp(rubble(5.0, 34), (0, .3), (.06, 1), (.4, .9), (1, 0)) + pad1(thump(33, 1.2) * 1.6, 5.0)
@sfx("rubble_rise", 1, -13)
def _(i, n): return shp(rev(rubble(5.0, 30)), (0, .1), (.5, .8), (.95, 1), (1, 0))
@sfx("rubble_lock", 4, -16)
def _(i, n): return seq(.9, (0, strike("marble", 1, .4, R(2.2, 3.4)), 1), (0, thump(R(46, 56), .3), 1.4), (.02, nb(.2, 300, 3500, .002, .06), .5), (.05, strike("granite", .6, .3, 1.6), .4))


# ------------------------------------------------------------ the picture itself
@sfx("render_in", 1, -18, False)
def _(i, n):          # scanlines arriving
    d = 1.9; x = np.zeros((int(d * SR), 2)); sc = (62, 64, 65, 69, 72, 74, 76, 77, 81, 84, 86, 88)
    for k in range(46): p = (k / 46) ** .85; m = sc[int(p * 11.99)] + 12 * (k % 2); c = modal([mtof(m), mtof(m) * 2], [.06, .03], [.4, .2], .16); add(x, pan(c, np.sin(k * 2.4) * .8), p * (d - .3), .25 + .5 * p)
    add(x, whoosh(d, 220, 5200, .85), 0, .5); return space(x, 1.6, .28, 7000)
@sfx("render_world", 1, -15, False)
def _(i, n):
    d = 4.4; t = T(d); x = np.zeros((len(t), 2)); add(x, whoosh(d, 90, 6000, .8), 0, .9)
    for k in range(120): p = k / 120; m = 38 + int(p * 26) // 1 + (0, 7, 12, 19)[k % 4]; c = modal([mtof(m), mtof(m) * 2.0], [.10, .05], [.5, .2], .3); add(x, pan(c, np.sin(k * 1.3) * .9), p * 3.6, .12 + .35 * p)
    add(x, bell(62, 3, .9), 3.55, .7); add(x, thump(40, .9), 3.55, 1.2); return space(x, 3.4, .35, 5600)
@sfx("dream_in", 1, -16, False)
def _(i, n):
    x = np.zeros((int(6.0 * SR), 2))
    for m, g in ((38, .8), (50, .6), (57, .6), (62, .5), (66, .4), (69, .4), (76, .3)): add(x, warm(m, 3.4, .6, 1.8, 1.8, 900), 0, g)
    add(x, rev(glass(86, 2, .7)[:int(2 * SR)]), .4, .5); add(x, glass(81, 3, .8), 2.4, .5); add(x, glass(74, 3, .8), 2.4, .5); add(x, whoosh(2.8, 160, 3200, .85), 0, .5); return space(x, 4.0, .45, 4600)
@sfx("out_of_frame", 1, -15, False)
def _(i, n):          # falling out of the picture: everything gets fewer
    d = 1.7; t = T(d); x = np.sin(TAU * np.cumsum(660 * 2 ** (-2.4 * t)) / SR) * .4 + np.sin(TAU * np.cumsum(990 * 2 ** (-2.4 * t)) / SR) * .25; h = np.maximum(1, (2 + 60 * t).astype(int)); y = x[(np.arange(len(x)) // h) * h % len(x)]; return space(st(shp(y, (0, 1), (.8, .7), (1, 0)) + whoosh(d, 1800, 140, .2) * .9), 1.8, .3, 3500)
@sfx("arcade_ends", 1, -15, False)
def _(i, n):
    x = np.zeros((int(6.0 * SR), 2)); add(x, shp(rubble(2.6, 14, .8, 2.4), (0, 0), (.4, 1), (1, 0)), 0, .5); add(x, whoosh(2.6, 110, 2200, .8), 0, .8)
    for k, m in enumerate((50, 57, 62, 66, 69, 74)): add(x, choir(m, 2.6, .5, "ah", .5, 1.6), 1.6 + .05 * k, .55); add(x, glass(m + 12, 3, .7), 2.4 + .06 * k, .35)
    add(x, thump(40, .8), 2.4, 1.1); return space(x, 4.0, .4, 5000)
@sfx("mirror_sting", 1, -15, False)
def _(i, n):
    x = np.zeros((int(3.6 * SR), 2)); add(x, rev(modal([mtof(m) for m in (74, 75, 81)], [.3] * 3, [.5] * 3, .8)), 0, .6)
    for m, p in ((86, -.7), (87, .7), (93, -.3), (50, 0), (51, 0)): add(x, pan(glass(m, 2.6, .9), p), .8, .5)
    add(x, thump(38, .8), .8, 1.4); add(x, shp(mouth(1.6, 105), (0, .4), (1, 0)), .8, .7); return space(x, 3.0, .4, 6500)
@sfx("acquire", 1, -14)
def _(i, n):          # the fanfare a thing hears when it stops being lost
    ev = [(0, rev(glass(81, 1, .7)[:int(.7 * SR)]), .5)]; ev += [(.7 + .11 * k, bell(m, 3.5, .8), .5) for k, m in enumerate((62, 69, 74, 78, 81, 86))]; ev += [(.7 + .055 * k, celesta(m, 1, .5), .4) for k, m in enumerate((74, 76, 78, 81, 83, 86, 88, 90, 93, 95, 98))]; ev += [(1.36, thump(52, .5), .8)]; return seq(5.2, *ev)
@sfx("collection_chord", 1, -15, False)
def _(i, n):
    x = np.zeros((int(7.5 * SR), 2))
    for k, m in enumerate((41, 53, 57, 60, 64, 67, 72)): add(x, warm(m, 3.6, .6, .5, 2.6, 1500), .05 * k, .6); add(x, ep(m + 12, 3.0, .6), .09 * k, .5)
    for k, m in enumerate((77, 81, 84, 88, 91, 96)): add(x, pan(celesta(m, 2, .7), (k - 2.5) / 3), .55 + .12 * k, .5)
    for k in range(8): add(x, tick(1) if k % 2 == 0 else tock(1), 1.6 + .6 * k, .35)
    return space(x, 3.4, .35, 5600)


# ------------------------------------------------------------ interface: a beige computer that likes you
@sfx("ui_click", 2, -23, False)
def _(i, n): return st(seq(.09, (0, strike("plastic", .8, .05, .45), 1), (.028, strike("plastic", .4, .04, .4), .4)))
@sfx("ui_hover", 1, -28, False)
def _(i, n): return st(modal([1760, 2640], [.014, .010], [.5, .3], .06))
@sfx("ui_open", 1, -22, False)
def _(i, n): return space(st(seq(.4, (0, strike("plastic", .6, .05, .5), .5), (.0, modal([659, 1318], [.07, .04], [.6, .2], .2), .7), (.07, modal([988, 1976], [.10, .06], [.6, .2], .3), .8))), .5, .15)
@sfx("ui_close", 1, -22, False)
def _(i, n): return space(st(seq(.4, (0, modal([988, 1976], [.06, .04], [.6, .2], .2), .7), (.07, modal([659, 1318], [.10, .06], [.6, .2], .3), .8))), .5, .15)
@sfx("key_beep", 1, -22, False)
def _(i, n): return st(seq(.14, (0, strike("plastic", .7, .05, .6), .5), (.004, modal([1209, 770], [.06, .06], [.4, .4], .13), 1)))
@sfx("key_ok", 1, -19, False)
def _(i, n): return st(seq(.8, (0, modal([1046, 2093], [.09, .05], [.6, .2], .3), 1), (.10, modal([1568, 3136], [.16, .09], [.6, .2], .5), 1), (.30, strike("metal", .9, .3, 1.2), .7), (.30, thump(80, .1), .6)))
@sfx("key_bad", 1, -19, False)
def _(i, n): t = T(.42); s = np.sign(np.sin(TAU * 146 * t)) * .4 + np.sign(np.sin(TAU * 155 * t)) * .3; return st(lp(s, 1500) * np.where((t % .2) < .15, 1, 0) * env(len(t), .004, 9, 0, .03))
@sfx("synth_note", 1, -17)
def _(i, n):          # key twelve; the hotel repitches the rest
    f = mtof(60); t = T(2.4); s = saws(f, 2.4, 5, .10).mean(1); x = np.zeros(len(t)); W = 2048; H = 512; w = np.hanning(W); fr = np.fft.rfftfreq(W, 1 / SR)
    for k in range(0, len(t) - W, H): c = 400 + 3800 * np.exp(-k / SR * 3.2); X = np.fft.rfft(s[k:k + W] * w); X *= 1 / np.sqrt(1 + (fr / c) ** 6) * (1 + 1.4 * np.exp(-((fr - c) / (c * .15)) ** 2)); x[k:k + W] += np.fft.irfft(X, W)
    return (x * .5 + np.sin(TAU * f * .5 * t) * .3) * env(len(t), .006, 1.0, .0, .3)


# ------------------------------------------------------------ the hotel
@sfx("bell_desk", 1, -16)
def _(i, n): return seq(3.4, (0, modal([2093, 2110, 4350, 6900, 9400], [1.5, 1.3, .6, .3, .15], [.6, .4, .3, .15, .08], 3.4), 1), (0, strike("metal", .8, .15, .5), .4))
@sfx("pa_chime", 1, -18, False)
def _(i, n): return space(st(lp(seq(3.4, (0, vibes(77, 2, .8), .7), (.45, vibes(72, 2, .8), .7), (.90, vibes(69, 2, .8), .7), (1.35, vibes(65, 2, .9), .8)), 3800)), 2.6, .4, 3000)
@sfx("phone_tone", 1, -22)
def _(i, n): t = T(2.6); return bp((np.sin(TAU * 350 * t) + np.sin(TAU * 440 * t)) * .4 + noise(2.6)[:len(t)] * .03, 300, 3400) * env(len(t), .01, 99, 1, .02) + pad1(strike("plastic", .8, .12), 2.6) * .6
@sfx("knock", 1, -17)
def _(i, n): return seq(1.0, *[(.19 * k + R(-.01, .01), strike("wood", .9, .3, 1.5) + pad1(thump(98, .08), .3) * .7, (.9, .8, 1)[k]) for k in range(3)])
@sfx("door_open", 1, -18)
def _(i, n): return seq(1.4, (0, strike("metal", .7, .2, .8), .6), (.03, tick(1), .5), (.10, creak(.9, 22, 44), .35), (.12, whoosh(.9, 130, 300, .4), .8))
@sfx("door_close", 1, -16)
def _(i, n): return seq(1.2, (0, whoosh(.5, 280, 140, .7), .6), (.44, strike("wood", 1, .4, 2.4), 1), (.44, thump(62, .22), 1.2), (.47, strike("metal", .8, .25, .8), .6))
@sfx("door_locked", 1, -18)
def _(i, n): return seq(.7, *[(t, strike("metal", .8, .2, .9) + pad1(strike("wood", .6, .2, 1.4), .2) * .6, g) for t, g in ((0, .9), (.11, .6), (.27, 1), (.36, .6))])
@sfx("door_unlock", 1, -17)
def _(i, n): return seq(.8, (0, nb(.10, 1500, 7000, .03, .04), .25), (.12, strike("metal", .9, .25, .7), .8), (.30, strike("metal", 1, .3, 1.3), 1), (.30, thump(84, .12), .8))
@sfx("safe_open", 1, -15)
def _(i, n): return seq(2.4, (0, ratchet(10, .5, 2100, .1), .5), (.62, strike("metal", 1, .5, 2.4), 1), (.62, thump(56, .2), 1), (.82, strike("metal", 1, .5, 2.0), .8), (1.0, creak(1.1, 12, 20), .5), (1.0, whoosh(1.2, 90, 160, .4), .9))
@sfx("lift_button", 1, -20)
def _(i, n): return seq(.4, (0, strike("plastic", .8, .1, .9), 1), (.05, modal([880, 1760], [.10, .05], [.4, .15], .3), .5))
@sfx("lift_ding", 1, -18)
def _(i, n): return modal([1318, 2637, 3960, 5290], [.9, .5, .25, .12], [.7, .35, .15, .08], 2.2)
@sfx("lift_door", 1, -18)
def _(i, n): d = 1.3; return seq(1.6, (0, shp(bp(brown(d), 60, 1400) * 4 + np.sin(TAU * 96 * T(d)) * .18, (0, 0), (.15, 1), (.8, .8), (1, 0)), .8), (.02, strike("metal", .6, .3, 2.2), .4), (1.22, strike("metal", .8, .35, 2.6), .6), (1.22, thump(70, .16), .8))
@sfx("lift_move", 1, -18, False)
def _(i, n): d = 3.7; t = T(d); m = sum(np.sin(TAU * f * t + R(0, 6)) * g for f, g in ((49, .7), (98, .5), (147, .22), (196, .16), (311, .06))); e = shp(m + bp(noise(d), 90, 700)[:len(t)] * .22, (0, 0), (.10, 1), (.86, 1), (1, 0)); return st(e) + st(seq(d, (0, thump(46, .35), .9), (0, strike("metal", .5, .4, 3), .35), (d - .5, thump(54, .3), .7), (d - .5, strike("metal", .6, .4, 3), .4)))
@sfx("lift_no", 1, -20)
def _(i, n): return seq(.8, (0, modal([330, 660], [.14, .07], [.6, .2], .3), 1), (.18, modal([262, 524], [.22, .1], [.6, .2], .5), 1))
@sfx(["breaker_on", "breaker_off"], 1, -14)
def _(i, n): on = n == "breaker_on"; h = sum(np.sin(TAU * 60 * k * T(1.6)) / k for k in (1, 2, 3, 5)) * .22; return seq(1.8, (0, strike("metal", 1, .5, 2.4), 1), (0, thump(58, .22), 1.4), (.0, click(5, 1200), .8), (.03, strike("plastic", 1, .15, 1.4), .7), (.05, shp(h, (0, .2 if on else 1), (.3, 1 if on else .3), (1, 0)), .9), (.02, nb(.10, 3000, 12000, .001, .03) if on else thump(40, .5), .5))
@sfx("tap_turn", 1, -21)
def _(i, n): return seq(.5, (0, creak(.28, 70, 120), .6), (.05, strike("chrome", .4, .2, .9), .3))
@sfx("tap_run", 1, -23)
def _(i, n):
    d = 3.0; x = bp(noise(d + .4), 500, 7000) * .5; g = np.zeros(len(x) + 4000)
    for _ in range(420): f = R(500, 2600); c = np.sin(TAU * np.cumsum(f * (1 + .5 * T(.03) / .03)) / SR) * np.exp(-T(.03) * 130); j = int(R(0, d + .3) * SR); g[j:j + len(c)] += c * R(.2, 1)
    return fold((x + g[:len(x)] * .5) * env(len(x), .3, 99, 1, .3), int(d * SR)).mean(1)
@sfx("flush", 1, -17)
def _(i, n):
    d = 5.2; x = bp(noise(d), 200, 4500) * 1.0 + bp(brown(d), 50, 400) * 3; t = T(d); g = np.sin(TAU * np.cumsum(150 + 60 * np.sin(TAU * 7 * t) + 40 * t) / SR) * .3; return shp(x + g, (0, 0), (.05, 1), (.35, 1), (.6, .5), (.75, .22), (1, 0)) + pad1(strike("metal", .8, .3, 1), d) * .6
@sfx("dryer", 1, -17)
def _(i, n): d = 6.5; t = T(d); f = np.interp(t, [0, .8, 5.4, 6.5], [40, 196, 190, 60]); ph = np.cumsum(f) / SR; m = np.sin(TAU * ph) * .3 + np.sin(TAU * ph * 2) * .22 + np.sin(TAU * ph * 5.02) * .10; return shp(bp(noise(d), 300, 5200) * .5 + m, (0, 0), (.12, 1), (.82, 1), (1, 0)) + pad1(strike("chrome", 1, .4, 2), d) * .8
@sfx("coin", 1, -18)
def _(i, n): c = lambda s: modal([3520 / s, 5240 / s, 7900 / s], [.12, .08, .05], [.6, .5, .3], .3, .01); return seq(1.4, (0, c(1), .8), (.10, c(1.02), .6), (.22, c(1.01), .7), (.34, ratchet(4, .10, 2600), .4), (.52, strike("metal", .8, .4, 2), .8), (.80, strike("metal", .6, .3, 1.4), .5))
@sfx("tv_click", 1, -19)
def _(i, n): return seq(.6, (0, strike("plastic", 1, .12, 1.4), 1), (.02, thump(100, .06), .6), (.04, shp(bp(noise(.5), 1500, 9000), (0, .7), (.3, .25), (1, 0)), .35), (.03, modal([15600 / 2, 7900], [.3, .2], [.05, .03], .5), 1))
@sfx("chute", 1, -15, False)
def _(i, n):
    d = 2.6; x = np.zeros((int(d * SR), 2)); add(x, strike("metal", .9, .5, 2.4), 0, .8); add(x, whoosh(2.3, 180, 700, .6), .1, 1.2)
    for k in range(13): add(x, pan(strike("duct", R(.4, .9), 1.0, R(.8, 1.8)), R(-.6, .6)), .18 + 2.1 * (k / 13) ** .8 + R(0, .05), R(.25, .7))
    return space(x, .9, .3, 2600)
@sfx("bed", 1, -20, False)
def _(i, n): return st(seq(1.4, (0, nb(.7, 120, 1300, .12, .25), 1), (.05, creak(.35, 40, 70), .25), (.10, spring(110, .7), .12), (.12, thump(56, .25), .8), (.6, nb(.6, 150, 900, .15, .2), .4)))
@sfx("vent_off", 1, -15)
def _(i, n): return seq(1.6, (0, strike("duct", 1, 1.2, .9), 1), (0, strike("metal", 1, .4, 1.4), .6), (.24, strike("duct", .8, .9, .7), .5), (.42, strike("metal", .6, .3, .9), .35), *[(.3 + .13 * k, strike("metal", .7, .1, .18), .25) for k in range(4)])
@sfx("cat_purr", 1, -19)
def _(i, n):
    d = 3.2; o = np.zeros(int((d + .3) * SR)); t = 0
    while t < d: ex = (t % 1.5) < .85; c = nb(.03, 60, 900 if ex else 1600, .003, .010) * (1 if ex else .6); j = int(t * SR); o[j:j + len(c)] += c * R(.8, 1); t += 1 / (25 if ex else 28)
    return shp(o, (0, 0), (.06, 1), (.9, 1), (1, 0))
@sfx("cat_meow", 2, -17)
def _(i, n):
    d = .75 + .12 * i; t = T(d); f = np.interp(t, [0, d * .3, d * .65, d], [520, 790 + 60 * i, 700, 430]) * (1 + .012 * np.sin(TAU * 6.5 * t)); p = np.cumsum(f) / SR; s = sum(np.sin(TAU * p * k) / k ** .7 for k in range(1, 13)); F1 = np.interp(t, [0, d * .35, d], [420, 1050, 560]); F2 = np.interp(t, [0, d * .35, d], [2400, 1700, 1100]); o = np.zeros(len(t)); W = 1024; H = 256; w = np.hanning(W); fr = np.fft.rfftfreq(W, 1 / SR)
    for k in range(0, len(t) - W, H): X = np.fft.rfft(s[k:k + W] * w); X *= np.exp(-((fr - F1[k]) / 260) ** 2) + .55 * np.exp(-((fr - F2[k]) / 330) ** 2) + .1 * np.exp(-((fr - 4200) / 700) ** 2); o[k:k + W] += np.fft.irfft(X, W)
    return shp(o, (0, 0), (.12, .8), (.45, 1), (1, 0))
@sfx("cat_lod", 1, -21)
def _(i, n): return seq(.4, *[(.045 * k, modal([mtof(84 - 3 * k), mtof(96 - 3 * k)], [.04, .02], [.5, .25], .1), .8) for k in range(5)], (.23, strike("plastic", .7, .08, .6), .7))


# Five more rooms, heard through a door.
def door(x): return lp(hp(x, 45), 620, 2) + lp(x, 230, 2) * .7
@sfx("behind_2", 1, -20)
def _(i, n):          # a machine at a desk, typing on nothing
    ev = []; t = .2
    while t < 6.2: ev.append((t, strike("plastic", .9, .12, R(.7, 1.3)), R(.5, 1))); t += R(.07, .22) if R(0, 1) > .12 else R(.5, .9)
    ev += [(k * 1.7 + .6, sweep(R(180, 300), R(300, 560), .5) * env(int(.5 * SR), .05, 9, 0, .12), .5) for k in range(4)]; return door(seq(7, *ev, (0, bp(noise(7), 80, 300), .25)))
@sfx("behind_3", 1, -20)
def _(i, n): return door(seq(8, *[(k * 1.0, (timp(38 if k % 4 == 0 else 45, 1) + 0), 1 if k % 4 == 0 else .5) for k in range(7)], (.5, choir(45, 5.5, .7, "oo", 1.2, 1.2), 1.4), (.5, choir(52, 5.5, .6, "ah", 1.8, 1.2), 1.0)))
@sfx("behind_4", 1, -20)
def _(i, n): return door(seq(8, (0, sweep(60, 5200, 2.6, 1.4) * env(int(2.6 * SR), .3, 9, 0, .3), .10), (0, shp(bp(noise(7.5), 100, 900), (0, 0), (.3, 1), (.9, 1), (1, 0)), .6), (2.4, bell(65, 4, 1), .8), (2.4, bell(72, 4, .8), .6), (3.4, bell(69, 4, .8), .6)))
@sfx("behind_5", 1, -19)
def _(i, n): return door(seq(7.5, *[(.05 + 4.6 * (k / 15) ** 1.3, mouth(R(1.2, 2.8), R(85, 210)), R(.5, 1.1)) for k in range(15)]))
@sfx("behind_6", 1, -19)
def _(i, n): return door(seq(8, *[(k * 1.15 + o, thump(f, .22), g) for k in range(6) for o, f, g in ((0, 52, 1.5), (.26, 44, 1.1))], (0, shp(sum(np.sin(TAU * f * T(7.5)) for f in (110, 110.7, 165.2, 221)) * .1, (0, 0), (.3, 1), (.9, 1), (1, 0)), 1)))


def run(job):
    name, i = job; f, n, level, mono, q = J[name]; S.rng = np.random.default_rng(zlib.crc32(("%s%d" % (name, i)).encode())); x = trim(np.asarray(f(i, q)))
    loops = name in ("fugit_wings", "under_loop", "sand_run", "tap_run", "alarm_ring"); x = loudness(x, level); x = x.mean(1) if mono else x
    if not loops: k = min(len(x), 40); x[:k] *= np.linspace(0, 1, k) if x.ndim == 1 else np.linspace(0, 1, k)[:, None]
    save("sfx/" + (name if n == 1 else "%s_%d" % (name, i + 1)), x, .5); return name, i, len(x) / SR, float(np.abs(x).max()), rms_db(x)


if __name__ == "__main__":
    want = sys.argv[1:]; jobs = [(k, i) for k, v in J.items() if not want or any(k.startswith(w) for w in want) for i in range(v[1])]
    with Pool(4) as p: R_ = p.map(run, jobs, chunksize=4)
    bad = [r for r in R_ if not np.isfinite(r[3]) or r[3] < .02 or r[2] < .02]; print(len(R_), "files; suspicious:", bad); print("longest:", sorted(R_, key=lambda r: -r[2])[:5]); print("hottest:", sorted(R_, key=lambda r: -r[3])[:4])
