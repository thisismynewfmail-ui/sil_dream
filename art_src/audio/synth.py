"""A small studio: oscillators, modal resonators, filters, space. Mono in, stereo out, 44.1 kHz."""
import os
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, lfilter

SR = 44100
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio"))
TAU = 2 * np.pi
rng = np.random.default_rng(1993)


def T(d): return np.arange(int(d * SR)) / SR
def mtof(m): return 440.0 * 2 ** ((np.asarray(m) - 69) / 12)
def db(x): return 10 ** (x / 20)


def env(n, a=.005, d=.1, s=.0, r=.05, hold=0.0, curve=5.0):
    """Attack, exponential decay to s, release at the end."""
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-5), s + (1 - s) * np.exp(-np.maximum(t - a - hold, 0) / max(d, 1e-4) * curve / 5))
    k = min(n, int(r * SR))
    if k > 1:
        e[-k:] *= np.linspace(1, 0, k) ** 1.5
    return e


def filt(x, kind, f, order=2):
    f = np.clip(np.asarray(f, float) / (SR / 2), 1e-4, .995)
    return sosfilt(butter(order, f, kind, output="sos"), x, axis=0)


lp = lambda x, f, o=2: filt(x, "low", f, o)
hp = lambda x, f, o=2: filt(x, "high", f, o)
bp = lambda x, a, b, o=2: filt(x, "band", [a, b], o)


def noise(d): return rng.normal(0, 1, int(d * SR))


def brown(d):
    x = lfilter([1], [1, -.998], noise(d)); return x / np.abs(x).max()


def sweep(f0, f1, d, shape=1.0):
    t = np.linspace(0, 1, int(d * SR)) ** shape
    return np.sin(TAU * np.cumsum(f0 * (f1 / f0) ** t) / SR)


def modal(freqs, decays, amps, d, jitter=0.0):
    """Struck things: a sum of dying sines."""
    t = T(d); o = np.zeros_like(t)
    for f, k, a in zip(freqs, decays, amps):
        f = f * (1 + rng.normal(0, jitter))
        if f < SR * .47:
            o += a * np.exp(-t / k) * np.sin(TAU * f * t + rng.random() * .6)
    k = min(len(o), int(min(d * .15, .08) * SR)); o[-k:] *= np.linspace(1, 0, k) ** 2          # never cut a ring short
    return o


def click(ms=2.0, f=3000):
    n = int(ms * SR / 1000); return hp(rng.normal(0, 1, n) * np.linspace(1, 0, n) ** 2, f)


def pan(x, p=0.0):
    """-1 left .. 1 right, equal power."""
    a = (p + 1) * np.pi / 4; return np.stack([x * np.cos(a), x * np.sin(a)], -1) * 1.2


def st(x): return x if x.ndim == 2 else np.stack([x, x], -1)


def add(buf, x, t, g=1.0):
    i = int(round(t * SR)); x = st(x)
    if i < 0: x, i = x[-i:], 0
    n = min(len(x), len(buf) - i)
    if n > 0: buf[i:i + n] += x[:n] * g


def pad_to(x, n):
    x = st(x); return x[:n] if len(x) >= n else np.concatenate([x, np.zeros((n - len(x), 2))])


_ir = {}


def space(x, d=2.2, wet=.25, bright=5200, pre=.018, dry=1.0, tail=True, low=140):
    """Convolution with a synthetic hall: decorrelated noise that loses its top as it dies."""
    k = (d, bright, pre, low)
    if k not in _ir:
        r = np.random.default_rng(int(d * 1000) + int(bright)); t = T(d * 1.3); h = []
        for c in range(2):
            n = r.normal(0, 1, len(t))
            a = lp(n, bright) * np.exp(-t * 6.9 / d) + lp(n, bright * .3) * np.exp(-t * 5.0 / d) * .7
            for q in range(9):
                i = int((pre + r.random() * .06) * SR); a[i] += r.choice([-1, 1]) * 9 * np.exp(-i / SR * 14)
            h.append(hp(a, low))
        h = np.stack(h, -1); h = np.concatenate([np.zeros((int(pre * SR), 2)), h]); _ir[k] = h / np.sqrt((h ** 2).sum(0)).mean()
    h = _ir[k]; x = st(x)
    w = np.stack([fftconvolve(x[:, c], h[:, c]) for c in range(2)], -1)
    o = w * wet; o[:len(x)] += x * dry
    return o if tail else o[:len(x)]


def chorus(x, depth=.0022, rate=.6, mix=.5):
    x = st(x); n = len(x); t = np.arange(n); o = np.empty_like(x)
    for c in range(2):
        dl = (.012 + depth * np.sin(TAU * rate * t / SR + c * 1.9)) * SR
        o[:, c] = np.interp(t - dl, t, x[:, c], left=0)
    return x * (1 - mix * .5) + o * mix


def echo(x, time, fb=.4, n=5, wet=.4, cut=3000):
    x = st(x); L = int(time * SR); o = np.concatenate([x, np.zeros((L * n, 2))]); y = x
    for i in range(1, n + 1):
        y = lp(y[:, ::-1], cut) * fb; o[L * i:L * i + len(y)] += y * wet / fb
    return o


def sat(x, g=1.5): return np.tanh(x * g) / np.tanh(g)
def norm(x, peak=.89): return x / max(np.abs(x).max(), 1e-9) * peak


def rms_db(x): return 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-12)


def loudness(x, target):
    """Gate out silence, set the RMS of what is left as an ear would weigh it, and never clip."""
    y = st(x); w = hp(y, 180, 1); w = w + hp(y, 1800, 1) * .5; e = np.sqrt(np.convolve((w ** 2).mean(1), np.ones(2205) / 2205, "same")); g = w[e > e.max() * .08]
    y = y * db(target - rms_db(g)); p = np.abs(y).max()
    return y if p < .95 else np.tanh(y / p * 1.4) / np.tanh(1.4) * .95


def fold(x, n):
    """Wrap whatever rings past the end back to the beginning, so the loop has no seam."""
    x = st(x); o = x[:n].copy()
    if len(o) < n: o = pad_to(o, n)
    i = n
    while i < len(x):
        s = x[i:i + n]; o[:len(s)] += s; i += n
    return o


def trim(x, thr=-62):
    y = np.abs(st(x)).max(1); k = np.nonzero(y > db(thr) * y.max())[0]
    e = min(len(y), k[-1] + 400) if len(k) else len(y); x = x[:e].copy()
    f = min(len(x), 300); r = np.linspace(1, 0, f); x[-f:] *= r if x.ndim == 1 else r[:, None]
    return x


def save(rel, x, q=.5, mono=False):
    p = os.path.join(OUT, rel + ".ogg"); os.makedirs(os.path.dirname(p), exist_ok=True)
    x = np.clip(x, -.99, .99)
    if mono and x.ndim == 2: x = x.mean(1)
    with sf.SoundFile(p, "w", SR, 1 if x.ndim == 1 else 2, format="OGG", subtype="VORBIS", compression_level=1 - q) as f:
        for i in range(0, len(x), 65536): f.write(x[i:i + 65536])


# ------------------------------------------------------------ instruments: f(midi, seconds, velocity) -> mono or stereo
def ep(m, d, v=.7):
    f = mtof(m); t = T(d + .5); i = 1.6 * v * np.exp(-t * 3.2) + .25
    a = np.sin(TAU * f * t + i * np.sin(TAU * f * t)) * np.exp(-t * (1.1 + m * .008)); b = np.sin(TAU * f * t + .5 * v * np.exp(-t * 22) * np.sin(TAU * f * 14 * t))
    x = (a * .8 + b * .35 * np.exp(-t * 2.2)) * env(len(t), .003, 9, .0, .35); x = lp(x, 4200)
    tr = np.sin(TAU * 4.4 * t) * .22
    return np.stack([x * (1 + tr), x * (1 - tr)], -1) * v


def vibes(m, d, v=.7):
    f = mtof(m); t = T(max(d, 2.2)); x = modal([f, f * 4.0, f * 10.2], [1.5, .35, .07], [1, .28 * v, .12 * v], max(d, 2.2))
    return x * (1 + .28 * np.sin(TAU * 5.1 * t)) * env(len(t), .002, 9, 0, .3) * v


def celesta(m, d, v=.7):
    f = mtof(m); return (modal([f, f * 2.0, f * 4.01, f * 6.8], [1.1, .5, .22, .06], [1, .16, .22, .08 * v], 2.4) + pad1(click(3, 5000) * .03, 2.4)) * v


def pad1(x, d):
    o = np.zeros(int(d * SR)); o[:len(x)] += x[:len(o)]; return o


def glass(m, d, v=.7):
    f = mtof(m); return modal([f, f * 2.32, f * 4.25, f * 6.63, f * 9.38], [1.8, .9, .45, .22, .1], [1, .34, .20, .10, .05], 3.6, .0006) * v


def bell(m, d=5, v=.8):
    f = mtof(m); return modal([f * .5, f, f * 1.19, f * 1.5, f * 2.0, f * 2.52, f * 3.01, f * 4.17, f * 5.43], [4.2, 3.0, 2.1, 1.6, 1.9, .9, .7, .45, .25], [.5, .7, .42, .25, .8, .3, .26, .2, .12], d, .0008) * v * .5 + pad1(click(6, 2500) * .10 * v, d)


def saws(f, d, voices=5, spread=.12):
    t = T(d); o = np.zeros((len(t), 2))
    for i in range(voices):
        q = (i - (voices - 1) / 2) / max(1, (voices - 1) / 2); ph = (f * 2 ** (q * spread / 12) * t + rng.random()) % 1
        s = 2 * ph - 1; dt = f / SR; m1 = ph < dt; m2 = ph > 1 - dt       # polyblep keeps the top clean
        s = s - np.where(m1, 2 * (ph / dt) - (ph / dt) ** 2 - 1, 0) - np.where(m2, ((ph - 1) / dt) ** 2 + 2 * ((ph - 1) / dt) + 1, 0)
        o += pan(s, q * .8)
    return o / np.sqrt(voices)


def warm(m, d, v=.6, a=.9, r=1.6, cut=1100):
    n = d + r; x = saws(mtof(m), n, 5, .14); e = env(len(x), a, 99, 1, r)[:, None]; return lp(x, cut + v * 700, 2) * e * v * .55


def choir(m, d, v=.6, vowel="ah", a=.7, r=1.4):
    F = {"ah": ((700, .9, 90), (1120, .6, 110), (2500, .35, 170), (3300, .16, 220)), "oo": ((330, 1.0, 70), (800, .35, 90), (2300, .10, 160), (3000, .05, 200))}[vowel]
    n = d + r; t = T(n); o = np.zeros((len(t), 2))
    for i in range(6):
        vib = 1 + .0045 * np.sin(TAU * (4.6 + .5 * rng.random()) * t + rng.random() * 6) * np.minimum(t / 1.0, 1); f = mtof(m) * 2 ** (rng.normal(0, .07) / 12)
        ph = np.cumsum(f * vib) / SR + rng.random(); s = 2 * (ph % 1) - 1; o += pan(s, rng.uniform(-.9, .9))
    o += rng.normal(0, .05, o.shape); y = np.zeros_like(o)
    for f, g, b in F: y += bp(o, max(60, f - b), f + b, 1) * g
    return y * env(len(t), a, 99, 1, r)[:, None] * v * .55


def pluck(m, d, v=.8):
    f = mtof(m); n = d + .25; t = T(n); x = np.sin(TAU * f * t) + .45 * np.sin(TAU * f * 2 * t) * np.exp(-t * 7) + .22 * np.sin(TAU * f * 3 * t) * np.exp(-t * 11)
    x += pad1(lp(noise(.03), 900) * .25, n); return sat(x * env(len(t), .006, 1.1, .25, .12), 1.3) * v * .8


def stac(m, d=.13, v=.8):
    x = saws(mtof(m), d + .16, 6, .22); n = len(x); x = lp(x, 2600 + 2200 * v) + rng.normal(0, .02, x.shape); x = x + bp(x, 280, 520) * .4
    return x * env(n, .008, .10, .25, .12)[:, None] * v * .62


def kick(v=1.0): return (sweep(150, 46, .34, .35) * env(int(.34 * SR), .001, .16, 0, .05) + pad1(click(3, 1500) * .25, .34)) * v
def tom(f=95, v=1.0): return (sweep(f * 1.6, f, .55, .3) * env(int(.55 * SR), .001, .25, 0, .1) + pad1(lp(noise(.04), 1800) * .2, .55)) * v
def timp(m, v=1.0): f = mtof(m); return (modal([f, f * 1.504, f * 1.742, f * 2.0, f * 2.245], [1.3, .8, .5, .6, .35], [1, .55, .2, .35, .2], 2.4) + pad1(lp(noise(.05), 700) * .5, 2.4)) * v * .6
def hat(v=1.0, d=.05): return hp(noise(d + .05), 7500, 3) * env(int((d + .05) * SR), .001, d, 0, .02) * v * .35
def brush(v=1.0, d=.16): return bp(noise(d + .08), 1800, 7500) * env(int((d + .08) * SR), .012, d, 0, .05) * v * .4
def rim(v=1.0): return (modal([1720, 2480, 480], [.018, .012, .03], [1, .5, .5], .12) + pad1(click(2, 2500) * .3, .12)) * v * .6
def anvil(v=1.0, f=880): return (modal([f, f * 1.47, f * 2.09, f * 2.56, f * 3.39, f * 4.08, f * 5.21], [.5, .42, .3, .26, .18, .12, .08], [1, .8, .7, .5, .45, .3, .2], 1.3, .004) + pad1(click(4, 2500) * .5, 1.3)) * v * .32
def tick(v=1.0): return (modal([2350, 3520, 5230, 7100], [.010, .008, .006, .004], [1, .7, .5, .3], .09) + pad1(click(1.2, 4000) * .5, .09) + modal([410], [.018], [.5], .09)) * v * .6
def tock(v=1.0): return (modal([1480, 2210, 3300, 4700], [.013, .010, .007, .004], [1, .7, .4, .2], .11) + pad1(click(1.4, 2500) * .5, .11) + modal([290], [.026], [.7], .11)) * v * .6
