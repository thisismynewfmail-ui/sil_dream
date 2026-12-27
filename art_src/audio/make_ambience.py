"""Beds. Each is a seamless loop.  python3 make_ambience.py"""
from synth import *


def loopnoise(d, a, b, slow=3, depth=.4, seed=0):
    r = np.random.default_rng(seed); n = int(d * SR); X = np.fft.rfft(r.normal(0, 1, n)); f = np.fft.rfftfreq(n, 1 / SR); X *= 1 / (1 + (a / np.maximum(f, 1)) ** 4) / (1 + (f / b) ** 4) / np.maximum(f, 20) ** .5
    x = np.fft.irfft(X, n); t = np.arange(n) / n; e = 1 + depth * sum(np.sin(TAU * (k * t + r.random())) / k for k in range(1, slow + 1)); x = x * e; return x / np.sqrt((x ** 2).mean())


def hum(d, f, g, seed=0):
    r = np.random.default_rng(seed); t = np.arange(int(d * SR)) / SR; k = max(1, round(f * d)); a = 1 + .3 * np.sin(TAU * r.integers(1, 5) * t / d + r.random() * 6); return np.sin(TAU * k / d * t + r.random() * 6) * a * g


def sprinkle(d, n, make, spread=1.0, g=1.0, seed=0):
    r = np.random.default_rng(seed); o = np.zeros((int(d * SR) + SR * 8, 2))
    for i in range(n): add(o, pan(make(r), r.uniform(-spread, spread)), r.uniform(0, d), g * r.uniform(.3, 1))
    return fold(o, int(d * SR))


def void(d=48):         # an enormous quiet. somewhere below, weather
    L, R_ = (loopnoise(d, 40, 210, 4, .5, s) for s in (1, 2)); a, b = (loopnoise(d, 900, 3400, 5, .6, s) for s in (3, 4)); x = np.stack([L + a * .06, R_ + b * .06], -1) * .30
    for i, (f, g) in enumerate(((36.7, .16), (55.0, .12), (73.4, .07), (110.2, .035), (146.8, .02))): h = hum(d, f, g, i); x += pan(h, np.sin(i * 2.2) * .5)
    dust = sprinkle(d, 26, lambda r: glass(r.choice([86, 91, 93, 98, 100]), 3, .5) * .04, 1, 1, 5); wood = sprinkle(d, 5, lambda r: modal([r.uniform(70, 130), 260, 410], [.12, .08, .05], [1, .5, .3], .6) * .16, .9, 1, 6)
    return fold(space(x + dust + wood, 5.0, .35, 3200), int(d * SR))


def hotel(d=42):        # tubes, water, a lift thinking about it, and nobody
    a, b = (loopnoise(d, 80, 700, 3, .15, s) for s in (11, 12)); x = np.stack([a, b], -1) * .10
    for i, f in enumerate((50, 100, 150, 200, 300, 400)): x += pan(hum(d, f, .075 / (i + 1) ** .6, i + 20), .3 * (-1) ** i)
    water = np.stack([loopnoise(d, 500, 2600, 6, .5, s) for s in (13, 14)], -1) * .016
    drip = sprinkle(d, 9, lambda r: np.sin(TAU * np.cumsum(np.linspace(r.uniform(500, 900), r.uniform(1100, 1700), int(.05 * SR))) / SR) * np.exp(-T(.05)[:int(.05 * SR)] * 70) * .10, .8, 1, 15)
    far = sprinkle(d, 5, lambda r: lp(vibes(r.choice([65, 69, 72, 77]), 2, .5), 900) * .05, .7, 1, 16); pipe = sprinkle(d, 4, lambda r: modal([r.uniform(180, 330), 610, 905], [.25, .15, .1], [1, .6, .4], 1.0, .02) * .05, .9, 1, 17)
    return fold(space(x + water + drip + far + pipe, 2.6, .30, 3000), int(d * SR))


def farm(d=36):         # sixty beige machines working out what you can see
    x = np.zeros((int(d * SR), 2))
    for i in range(9): x += pan(loopnoise(d, 180 + 60 * i, 1500 + 260 * i, 2, .1, 30 + i) * .05 + hum(d, (98, 102, 117, 121, 143, 196, 204, 233, 286)[i], .05, 40 + i), np.sin(i * 1.7) * .9)
    r = np.random.default_rng(9); o = np.zeros((int(d * SR) + SR, 2))
    for k in range(46):  # a disk seeks
        t0 = r.uniform(0, d); p = r.uniform(-.9, .9); f = r.uniform(700, 1500)
        for j in range(r.integers(3, 15)): add(o, pan(modal([f, f * 1.7, 260], [.008, .006, .015], [1, .6, .6], .06) * .10 * r.uniform(.4, 1), p), t0); t0 += r.choice([.018, .024, .05, .11])
    beep = sprinkle(d, 3, lambda q: modal([1000], [.5], [1], .14) * .03, .7, 1, 50); relay = sprinkle(d, 6, lambda q: tock(.5) * .3, .8, 1, 51); low = np.stack([hum(d, 60, .11, 60), hum(d, 60, .11, 61)], -1) + np.stack([hum(d, 120, .05, 62), hum(d, 120, .05, 63)], -1)
    return fold(space(x + fold(o, int(d * SR)) + beep + relay + low, 1.2, .22, 4200), int(d * SR))


if __name__ == "__main__":
    for n, f, l in (("void", void, -33), ("hotel", hotel, -29), ("farm", farm, -24)): x = loudness(f(), l); save("ambience/" + n, x, .4); print(n, "%.1f s rms %.1f peak %.2f seam %.4f" % (len(x) / SR, rms_db(x), np.abs(x).max(), np.abs(x[0] - x[-1]).max()))
