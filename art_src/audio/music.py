"""The score. python3 music.py hours | hotel | title    Every stem in a set is the same length and loops without a seam."""
import sys
from synth import *


class Song:
    def __init__(self, name, bpm, bars):
        self.name, self.beat, self.n = name, 60 / bpm, int(round(bars * 4 * 60 / bpm * SR)); self.len = self.n / SR; self.bar = 4 * self.beat; self.b = {}

    def buf(self, k):
        if k not in self.b: self.b[k] = np.zeros((self.n + SR * 9, 2))
        return self.b[k]

    def put(self, k, x, bar, beat=0.0, g=1.0, p=None): add(self.buf(k), pan(x, p) if p is not None and x.ndim == 1 else x, bar * self.bar + beat * self.beat, g)

    def done(self, k, level, fx=None, q=.45):
        x = self.buf(k); x = fx(x) if fx else x; x = loudness(fold(x, self.n), level); save("music/%s_%s" % (self.name, k), x, q); print("%s_%s  %.1f s  rms %.1f  peak %.2f" % (self.name, k, len(x) / SR, rms_db(x), np.abs(x).max()), flush=True)


def hours(only=None):
    """Section One. D minor, 120 to the minute, thirty-two bars. Two minutes past twelve, over and over."""
    s = Song("hours", 120, 32); W = lambda k: only is None or k in only
    C = [(38, (62, 65, 69, 72, 76)), (34, (62, 65, 70, 74, 77)), (31, (62, 65, 67, 70, 74)), (33, (61, 64, 67, 70, 74)), (38, (62, 65, 69, 74, 77)), (41, (60, 65, 69, 72, 76)), (40, (62, 64, 67, 70, 74)), (33, (61, 64, 69, 70, 73))]
    if W("still"):      # one instant, held open
        t = T(s.len + 4); x = np.zeros((len(t), 2))
        for m, g in ((38, .8), (45, .6), (50, .5), (57, .42), (64, .30), (69, .22), (76, .13), (81, .10), (88, .05)):
            for q in range(4):
                per = s.len / rng.integers(3, 9); a = .5 + .5 * np.sin(TAU * t / per + rng.random() * 6); f = mtof(m) * 2 ** (rng.normal(0, .05) / 12); f = round(f * s.len) / s.len
                x += pan(np.sin(TAU * f * t + .6 * np.sin(TAU * f * 2 * t) * a) * a * g * .25, rng.uniform(-1, 1))
        air = bp(noise(s.len + 4), 2400, 5200) * (.5 + .5 * np.sin(TAU * t / (s.len / 4))) * .035
        s.buf("still")[:len(x)] += x + pan(air, .2)
        for b, m in ((3, 81), (11, 88), (19, 86), (27, 85)):
            g = st(glass(m, 4, .5))[::-1]; s.put("still", g, b, 0, .35)
        s.done("still", -25, lambda v: space(v, 4.5, .5, 4200))
    if W("pulse"):
        for b in range(32):
            for i in range(4):
                s.put("pulse", tick(.9) if i % 2 == 0 else tock(.9), b, i, 1.0, -.25 if i % 2 == 0 else .25)
                if b % 4 >= 2: s.put("pulse", tick(.28), b, i + .5, 1, .5)
                if b % 8 >= 6: s.put("pulse", tick(.16), b, i + .25, 1, -.6); s.put("pulse", tick(.16), b, i + .75, 1, .6)
            s.put("pulse", kick(.55), b, 0, .8); s.put("pulse", kick(.30), b, .5, .7)
        s.done("pulse", -21, lambda v: space(v, 1.6, .22, 6000))
    if W("choir"):
        for i, (r, ch) in enumerate(C):
            for m in ch[:4]: s.put("choir", choir(m - (12 if m > 70 else 0), 8, .55, "oo" if i % 2 == 0 else "ah", 1.6, 2.2), i * 4)
            s.put("choir", choir(ch[-1], 6, .32, "ah", 2.4, 2.6), i * 4 + 1)
            s.put("choir", choir(r + 12, 8, .45, "oo", 1.4, 2.2), i * 4)
        s.done("choir", -22, lambda v: space(v, 3.8, .45, 4600))
    if W("glass"):      # the theme: a fifth, a climb, and the one wrong note that will not settle
        th = [(0, 0, 69, 1), (0, 2, 74, .9), (1, 0, 76, .85), (1, 1, 77, .95), (1, 3, 73, .8), (2, 0, 74, 1), (4, 0, 70, .9), (4, 2, 74, .8), (5, 0, 77, .9), (5, 2, 76, .7), (6, 0, 74, .9), (8, 0, 67, .9), (8, 2, 70, .8), (9, 0, 74, .9), (9, 1, 72, .7), (9, 3, 70, .7), (10, 0, 69, .95), (12, 0, 73, .9), (12, 2, 76, .8), (13, 0, 79, .9), (13, 2, 77, .7), (14, 0, 76, .85), (14, 3, 73, .6)]
        for o in (0, 16):
            for b, q, m, v in th:
                s.put("glass", glass(m + (12 if o else 0), 3, v), b + o, q, 1, .15); s.put("glass", celesta(m + 12, 2, v * .4), b + o, q + .02, 1, -.3)
        for i, (r, ch) in enumerate(C):
            for b in range(4):
                for k in range(8):
                    if (k * 3 + b) % 8 in (1, 4, 6): s.put("glass", celesta(ch[(k + b * 2) % 5] + 12, 1.4, .26), i * 4 + b, k * .5, 1, np.sin(k * 1.7) * .7)
        s.done("glass", -23, lambda v: space(echo(v, .75, .35, 4, .28), 3.0, .32, 6500))
    if W("bass"):
        for i, (r, ch) in enumerate(C):
            for b in range(4):
                for q, m, v, d in ((0, r, 1, 1.2), (1.5, r, .55, .35), (2, r + 12, .7, .8), (3, r + 7 if i not in (6, 7) else r + 6, .75, .4), (3.5, r + 12, .5, .3)): s.put("bass", pluck(m + (12 if m < 33 else 0), d * s.beat * 1.4, v), i * 4 + b, q)
        s.done("bass", -20, lambda v: space(v, 1.2, .08, 2500))
    if W("drums"):
        for b in range(32):
            for q, f, v in ((0, 78, 1), (.75, 78, .6), (1.5, 98, .75), (2, 78, .9), (2.5, 118, .6), (3, 98, .8), (3.5, 118, .65)): s.put("drums", tom(f, v), b, q, 1, (f - 98) / 60)
            for q in (0, 2): s.put("drums", kick(1.0), b, q, 1.1)
            for k in range(8): s.put("drums", anvil(.55 if k % 4 == 2 else .16, 1180 if k % 2 else 940), b, k * .5, .8, .45 if k % 2 else -.45)
            for k in range(16): s.put("drums", tick(.35 + .3 * (k % 4 == 0)), b, k * .25, .7, .3 * (-1) ** k)
            if b % 4 == 3:
                for k in range(6): s.put("drums", tom(140 - 12 * k, .5 + .08 * k), b, 2.5 + k * .25, 1, .6 - .22 * k)
            if b % 8 == 0: s.put("drums", timp(38 if b % 16 == 0 else 34, 1.2), b, 0)
        s.done("drums", -18, lambda v: space(sat(v * .9, 1.3), 1.8, .18, 4800))
    if W("strings"):
        for i, (r, ch) in enumerate(C):
            up = sorted(ch)
            for b in range(4):
                for k in range(16):
                    m = [r + 24, up[0], up[1], up[0], r + 24, up[1], up[2], up[1]][k % 8]; s.put("strings", stac(m, .10, .55 + .4 * (k % 4 == 0) + .02 * b), i * 4 + b, k * .25)
                s.put("strings", stac(r + 12, .30, .9), i * 4 + b, 0); s.put("strings", stac(r + 12, .22, .7), i * 4 + b, 2.5)
            for m in (up[2], up[3]): s.put("strings", warm(m, 7.6, .55, 1.4, 1.0, 1900), i * 4)
        s.done("strings", -20, lambda v: space(v, 2.2, .24, 5200))
    if W("bells"):
        for i, (r, ch) in enumerate(C):
            s.put("bells", bell(r + 24, 6, 1.0), i * 4, 0, 1, -.2); s.put("bells", bell(ch[2], 5, .55), i * 4 + 2, 0, 1, .3)
            s.put("bells", bell(ch[4], 5, .38), i * 4 + 3, 0, 1, .1)
        s.done("bells", -22, lambda v: space(v, 4.2, .42, 5000))


def hotel(only=None):
    """Bounce Light. A hundred to the minute, F major seventh and its relatives. Somebody's idea of comfort."""
    s = Song("hotel", 100, 32); W = lambda k: only is None or k in only
    C = [(41, (57, 60, 64, 67)), (41, (57, 60, 64, 69)), (40, (55, 59, 62, 66)), (45, (55, 61, 64, 65)), (38, (53, 57, 60, 64)), (36, (53, 57, 60, 64)), (46, (53, 57, 62, 65)), (36, (53, 58, 62, 69)),
         (45, (55, 60, 64, 67)), (38, (54, 60, 63, 69)), (43, (53, 57, 58, 62)), (36, (52, 58, 61, 67)), (41, (52, 57, 60, 67)), (37, (53, 56, 60, 65)), (42, (53, 58, 61, 65)), (36, (53, 58, 62, 67))]
    CH = C + C
    if W("pad"):
        for b in range(0, 32):
            r, ch = CH[b]
            for m in ch: s.put("pad", warm(m, s.bar * .98, .5, .7, 1.3, 900), b)
            s.put("pad", choir(ch[3] + 12, s.bar * .95, .16, "oo", .9, 1.4), b); s.put("pad", warm(r, s.bar * .98, .4, .5, 1.0, 500), b)
        s.done("pad", -25, lambda v: space(chorus(v, .003, .35, .6), 2.8, .34, 4200))
    if W("keys"):
        for b in range(32):
            r, ch = CH[b]
            for q, v in (((0, .75), (1.67, .5), (2.67, .42)) if b % 2 == 0 else ((.67, .6), (2, .7), (3.67, .4))):
                for j, m in enumerate(ch): s.put("keys", ep(m, .9 if q else 1.6, v * (.85 + .05 * j)), b, q + j * .012, .8)
        s.done("keys", -24, lambda v: space(chorus(v, .0016, .9, .35), 1.7, .20, 5200))
    if W("bass"):
        for b in range(32):
            r, ch = CH[b]; nx = CH[(b + 1) % 32][0]
            for q, m, d, v in ((0, r, 1.5, .95), (1.67, r + 7, .5, .5), (2, r + 12 if r < 42 else r, .9, .7), (3.33, nx + (1 if nx < r else -1), .5, .55)): s.put("bass", pluck(m, d * s.beat, v), b, q)
        s.done("bass", -23, lambda v: lp(v, 1400))
    if W("drums"):
        for b in range(32):
            for q, v in ((0, .7), (2.67, .35)): s.put("drums", kick(v), b, q, .8)
            for q in (1, 3): s.put("drums", brush(.9), b, q, 1, .1); s.put("drums", rim(.35), b, q, 1, -.2)
            for i in range(4):
                s.put("drums", hat(.45, .035), b, i, 1, .35); s.put("drums", hat(.25, .025), b, i + .67, 1, .35)
            if b % 8 == 7:
                for i, q in enumerate((2, 2.33, 2.67, 3, 3.33, 3.67)): s.put("drums", brush(.35 + .08 * i, .07), b, q, 1, -.3 + .1 * i)
        s.done("drums", -26, lambda v: space(v, 1.1, .16, 6000))
    if W("melody"):
        th = [(0, 1, 72, 1), (0, 2, 77, 1.6), (1, 0, 79, .8), (1, 1, 81, 2.4), (2, 1, 78, 1), (2, 2, 76, 1), (3, 0, 73, 2.6), (4, 1, 72, 1), (4, 2, 76, 1.2), (5, 0, 77, 2.6), (6, 1, 74, .8), (6, 2, 77, .8), (6, 3, 81, .8), (7, 0, 79, 3), (8, 1, 76, 1), (8, 2, 79, 1.4), (9, 0, 78, .8), (9, 1.67, 75, 1.4), (10, 0, 74, 1), (10, 2, 77, 1), (11, 0, 76, .8), (11, 1.67, 73, 1.6), (12, 0, 72, 3), (13, 1, 77, 1), (13, 2, 80, 1.4), (14, 0, 78, 1), (14, 2, 77, 1), (15, 0, 74, 3)]
        for b, q, m, d in th:
            s.put("melody", vibes(m, d * s.beat, .8), b, q, 1, .1)
            if b % 2: s.put("melody", vibes(m - 12, d * s.beat, .3), b, q + .33, 1, -.4)
        for b, q, m, d in th:
            if b not in (2, 3, 10, 11): s.put("melody", vibes(m + (12 if b > 11 else 0), d * s.beat, .62), b + 16, q + (.33 if b % 3 == 1 else 0), 1, .1)
        s.done("melody", -24, lambda v: space(echo(v, s.beat * 1.33, .3, 3, .2), 2.2, .26, 5600))
    if W("clockwork"):  # what an hour sounds like once it is on a plinth
        for b in range(32):
            r, ch = CH[b]
            for i in range(4): s.put("clockwork", tick(.8) if i % 2 == 0 else tock(.8), b, i, 1, .5 if i % 2 else -.5)
            for k, q in enumerate((0, .67, 1.33, 2, 2.67, 3.33)): s.put("clockwork", celesta(ch[(k * 2 + b) % 4] + 24, 1.2, .34 - .03 * k), b, q, 1, np.sin(k * 2.1) * .6)
            if b % 16 == 0: s.put("clockwork", bell(65, 5, .5), b, 0)
        s.done("clockwork", -25, lambda v: space(v, 2.0, .26, 7000))


def title(only=None):
    """First Render. The same five notes, before anything had happened to them."""
    s = Song("title", 60, 16); W = lambda k: only is None or k in only
    C = [(38, (57, 62, 66, 69, 73)), (43, (59, 62, 66, 69, 74)), (40, (59, 64, 66, 71, 74)), (45, (57, 61, 64, 69, 71)), (47, (57, 62, 66, 71, 73)), (43, (57, 59, 62, 66, 69)), (42, (57, 61, 64, 69, 73)), (45, (55, 61, 62, 66, 69))]
    if W("pad"):
        for i, (r, ch) in enumerate(C):
            for m in ch: s.put("pad", warm(m, 7.8, .5, 2.6, 3.0, 1000), i * 2)
            s.put("pad", warm(r, 7.8, .6, 1.8, 2.6, 420), i * 2)
            for m in ch[2:4]: s.put("pad", choir(m + 12, 7.4, .24, "oo", 2.8, 3.0), i * 2)
        s.done("pad", -24, lambda v: space(chorus(v, .003, .25, .6), 5.0, .48, 4200))
    if W("bells"):
        for b, q, m, v in ((0, 0, 69, 1), (0, 2, 74, .9), (1, 0, 76, .85), (1, 1, 78, .95), (1, 3, 73, .75), (2, 0, 74, .9), (4, 0, 71, .9), (4, 2, 76, .8), (5, 0, 78, .9), (5, 2, 81, .7), (6, 0, 76, .85), (8, 0, 69, 1), (8, 2, 74, .9), (9, 0, 78, .9), (9, 1, 81, .85), (9, 3, 85, .6), (10, 0, 83, .8), (12, 0, 81, .8), (12, 2, 78, .8), (13, 0, 76, .8), (13, 2, 73, .7), (14, 0, 74, .9)):
            s.put("bells", glass(m, 4, v), b, q, 1, .1); s.put("bells", celesta(m + 12, 2, v * .35), b, q + .01, 1, -.35); s.put("bells", glass(m + 12, 3, v * .22), b, q + 1.5, 1, .55)
        s.done("bells", -24, lambda v: space(echo(v, 1.0, .4, 4, .3), 5.0, .45, 6200))


if __name__ == "__main__":
    {"hours": hours, "hotel": hotel, "title": title}[sys.argv[1]](sys.argv[2:] or None)
