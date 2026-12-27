"""Hotel Radiosity: terrazzo, carpet, wallpaper, tile, plaster, concrete, upholstery and printed things."""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from texlib import *
from make_props import font
N = 1024


def terrazzo(name, base, chips, seed, n=2048, count=5200):
    u, v = grid(n)
    d, i = cells(*warp(u, v, .006, 30, seed, 3), count, seed)
    r = np.random.default_rng(seed)
    size = r.random(count).astype(F)
    pick = r.integers(0, len(chips), count)
    jit = r.normal(1, .10, count).astype(F)
    c = np.broadcast_to(rgb(*base), (n, n, 3)).copy() * (.95 + .10 * norm01(fbm(u, v, 8, 5, seed + 1)))[..., None]
    pal = np.stack([rgb(*x) for x in chips])[pick] * jit[:, None]
    edge = d[1] - d[0]
    m = ss(.10 + .50 * (1 - size[i]), .16 + .50 * (1 - size[i]), edge) * (size[i] > .30)
    c = mix(c, pal[i].astype(F), m)
    d2, i2 = cells(u, v, count * 5, seed + 5, 2)
    s2 = r.random(count * 5).astype(F)
    m2 = (d2[0] < .26 * s2[i2]).astype(F) * (1 - m)
    c = mix(c, pal[i2 % count].astype(F) * .96, blur(m2, .6))
    return save(name, c, 93)


def carpet():
    """Guest corridor: Memphis by way of an airport. Repeats every 1.6 m."""
    n, S = N, 2 * N
    im = Image.new("RGB", (S, S), (52, 40, 84))
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(12)
    T, Cc, M, L = (38, 150, 146), (236, 112, 92), (236, 182, 62), (182, 150, 220)

    def wrap(fn, x, y):
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                fn(x + ox, y + oy)
    for k, (x, y) in enumerate([(.16, .18), (.66, .12), (.40, .46), (.88, .52), (.14, .74), (.62, .82)]):
        x, y, q = x * S, y * S, S * .095
        col = [T, Cc, M, L, Cc, T][k]
        kind = k % 3
        if kind == 0:
            wrap(lambda a, b: d.arc([a - q, b - q, a + q, b + q], 30 + 50 * k, 250 + 50 * k, fill=col, width=int(S * .028)), x, y)
        elif kind == 1:
            wrap(lambda a, b: d.polygon([(a + q * 1.1 * np.cos(t), b + q * 1.1 * np.sin(t)) for t in (.4 + k, 2.5 + k, 4.6 + k)], fill=col), x, y)
        else:
            pts = [(-q * 1.5 + q * .5 * i, q * .34 * (1 if i % 2 else -1)) for i in range(7)]
            wrap(lambda a, b: d.line([(a + p, b + s) for p, s in pts], fill=col, width=int(S * .020), joint="curve"), x, y)
    for _ in range(70):
        x, y, q = r.random() * S, r.random() * S, S * r.uniform(.004, .009)
        col = [T, Cc, M, L, (230, 224, 210)][r.integers(5)]
        wrap(lambda a, b: d.ellipse([a - q, b - q, a + q, b + q], fill=col), x, y)
    a = np.asarray(im.resize((n, n), Image.LANCZOS)).astype(F) / 255
    u, v = grid(n)
    tuft = norm01(noise(u, v, 256, 5)) * .5 + r.random((n, n)).astype(F) * .5
    a = a * (.72 + .46 * tuft)[..., None] * (.90 + .16 * norm01(fbm(u, v, 5, 4, 9)))[..., None]
    save("carpet_n", normal_from_height(blur(tuft, .7), 2.4), 92)
    return save("carpet", a, 93)


def wallpaper():
    n = N
    u, v = grid(n)
    fx, fy = 6, 6
    x, y = u * fx, v * fy
    row = np.floor(y)
    x2 = x + .5 * (row % 2)
    cx, cy = x2 % 1 - .5, y % 1 - .5
    fan = np.zeros_like(u)
    for k in range(4):                      # stepped fans
        r_ = np.hypot(cx, cy + .5)
        fan += (np.abs(r_ - (.22 + .19 * k)) < .022) * (cy > -.5)
    fan = np.clip(fan, 0, 1)
    base = mix(rgb(222, 196, 158), rgb(232, 210, 176), norm01(fbm(u, v, 6, 5, 3)))
    c = mix(base, rgb(196, 146, 92), blur(fan.astype(F), .8) * .85)
    dot = (np.hypot(cx, cy + .5) < .07).astype(F)
    c = mix(c, rgb(172, 84, 72), blur(dot, .8))
    line = norm01(noise(u, v, 512, 4, 8))
    save("wallpaper_n", normal_from_height(blur(fan.astype(F), 1.0) * 1.6 + line * .3, 1.0), 92)
    return save("wallpaper", c * (.94 + .09 * line)[..., None], 93)


def tile():
    n = N
    u, v = grid(n)
    k = 10
    cx, cy = (u * k) % 1, (v * k) % 1
    e = np.minimum(np.minimum(cx, 1 - cx), np.minimum(cy, 1 - cy))
    g = 1 - ss(.018, .045, e)
    ids = np.floor(u * k) + np.floor(v * k) * k
    r = np.random.default_rng(8).random(k * k).astype(F)[ids.astype(int)]
    c = mix(rgb(178, 222, 214), rgb(196, 234, 226), r)
    acc = np.isin(ids.astype(int) % 37, (5, 17))
    c = np.where(acc[..., None], rgb(240, 150, 132) * (.95 + .1 * r)[..., None], c)
    c = mix(c, rgb(206, 200, 188), g)
    save("tile_n", normal_from_height(blur(ss(.010, .075, e), .8) * 5, 1.0), 93)
    return save("tile", c, 93)


def plaster():
    u, v = grid(N)
    h = norm01(fbm(u, v, 14, 6, 41, .6)) * .7 + norm01(ridged(*warp(u, v, .05, 5, 42), 9, 4, 43, .5, 3)) * .3
    save("plaster_n", normal_from_height(blur(h, .8) * 6, 1.0), 91)
    c = np.ones((N, N, 3), F) * (.93 + .07 * norm01(fbm(u, v, 5, 6, 44)))[..., None]
    return save("plaster", c, 91)


def concrete():
    u, v = grid(N)
    a = norm01(fbm(*warp(u, v, .06, 4, 51), 5, 6, 52, .6))
    c = mix(rgb(108, 106, 104), rgb(146, 143, 138), a)
    d, i = cells(u, v, 900, 53)
    pit = (d[0] < .10 * np.random.default_rng(1).random(900).astype(F)[i]).astype(F)
    c = mix(c, rgb(62, 60, 58), blur(pit, .8) * .8)
    st = ss(.55, .95, norm01(fbm(u, v, 4, 5, 54, fy=2)))
    c = mix(c, rgb(92, 82, 70), st * .35)
    save("concrete_n", normal_from_height(blur(a * 2 - pit * 4, .7), 1.2), 91)
    return save("concrete", c * (.93 + .1 * norm01(fbm(u, v, 80, 3, 55)))[..., None], 92)


def fabric():
    u, v = grid(N)
    w = .5 + .5 * np.sin(u * TAU_ * 128) * np.sign(np.sin(v * TAU_ * 64))
    h = blur(w.astype(F), .6) + .4 * norm01(noise(u, v, 256, 3))
    save("fabric_n", normal_from_height(h * 1.8, 1.0), 91)
    c = np.ones((N, N, 3), F) * (.80 + .20 * norm01(h) * (.8 + .2 * norm01(fbm(u, v, 6, 4, 61))))[..., None]
    return save("fabric", c, 91)


TAU_ = 2 * np.pi


def signs():
    """Printed matter, screens, labels and pictures. Small, many, drawn once."""
    def lab(n, w, h, bg, fn):
        im = Image.new("RGB", (w * 2, h * 2), bg)
        fn(ImageDraw.Draw(im), w * 2, h * 2, im)
        im.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, n + ".jpg"), quality=93, subsampling=0)

    def center(d, s, f, x, y, fill):
        b = d.textbbox((0, 0), s, font=f)
        d.text((x - (b[0] + b[2]) / 2, y - (b[1] + b[3]) / 2), s, font=f, fill=fill)

    def aa(d, w, h, im):
        d.rectangle([0, 0, w, h * .24], fill=(24, 84, 88))
        center(d, "ANTI-ALIAS", font("Michroma", int(h * .11)), w / 2, h * .12, (255, 250, 236))
        for i in range(9):
            y = h * .74 - i * h * .045
            d.rectangle([w * (.10 + .042 * i), y, w * (.142 + .042 * i), y + h * .05], fill=(208, 60, 50))
        d.line([(w * .56, h * .78), (w * .92, h * .36)], fill=(208, 60, 50), width=int(h * .035))
        center(d, "takes the edges off", font("Playfair-Italic", int(h * .11)), w / 2, h * .90, (40, 40, 60))
    lab("label_antialias", 512, 256, (246, 238, 214), aa)

    def scr(d, w, h, im):
        r = np.random.default_rng(4)
        for i in range(7):
            x = w * .12
            y = h * (.14 + .115 * i)
            while x < w * (.86 - .2 * (i == 6)):
                L = r.uniform(.05, .16) * w
                d.line([(x, y + r.normal(0, 2)), (x + L, y + r.normal(0, 3))], fill=(52, 46, 80), width=int(h * .018))
                x += L + w * .03
    lab("scribble", 256, 256, (255, 255, 255), scr)
    Image.open(os.path.join(OUT, "scribble.jpg")).save(os.path.join(OUT, "scribble.png"))
    os.remove(os.path.join(OUT, "scribble.jpg"))

    def flo(d, w, h, im):
        rows = ["9  not rendered", "8  not rendered", "7  not rendered", "6  not rendered", "5  not rendered", "4  soon", "3  not rendered", "2  not rendered", "1  guest rooms", "L  lobby", "B  staff only"]
        center(d, "HOTEL RADIOSITY", font("Limelight", int(w * .080)), w / 2, h * .07, (232, 196, 120))
        for i, s in enumerate(rows):
            on = i in (8, 9)
            d.text((w * .14, h * (.15 + .073 * i)), s, font=font("PlexSans-Bold" if on else "PlexSans", int(h * .046)), fill=(255, 246, 220) if on else (118, 112, 104))
    lab("sign_floors", 384, 640, (26, 24, 30), flo)

    def pics(k):
        def f(d, w, h, im):
            y, x = np.mgrid[0:h, 0:w].astype(F)
            U, V_ = x / w, y / h
            if k == 0:      # sphere over a horizon
                a = mix(rgb(250, 200, 160), rgb(90, 80, 150), 1 - V_ * 1.4) if False else mix(rgb(96, 84, 156), rgb(250, 196, 158), np.clip(V_ * 1.6, 0, 1))
                a = np.where((V_ > .62)[..., None], mix(rgb(44, 120, 128), rgb(20, 50, 70), (V_ - .62) * 2.6), a)
                rr = np.hypot((U - .5) * w / h, V_ - .46) / .27
                nz = np.sqrt(np.clip(1 - rr * rr, 0, 1))
                li = np.clip((-(U - .5) * 1.8 - (V_ - .46) * 2.4) + nz * .7, 0, 1.2)
                a = np.where((rr < 1)[..., None], mix(rgb(120, 30, 50), rgb(255, 176, 130), li), a)
            elif k == 1:    # three cones
                a = mix(rgb(238, 226, 196), rgb(220, 160, 130), V_)
                for cx, hh, c in ((.28, .50, (34, 128, 124)), (.55, .70, (222, 96, 78)), (.78, .40, (232, 178, 60))):
                    t = (V_ - (.90 - hh)) / hh
                    m = (t > 0) & (V_ < .90) & (np.abs(U - cx) < t * .15)
                    s = np.clip(1.15 - (U - cx + t * .15) / (t * .3 + 1e-4), .25, 1.2)
                    a = np.where(m[..., None], rgb(*c) * s[..., None], a)
            else:           # checkerboard to infinity
                a = mix(rgb(28, 20, 60), rgb(214, 90, 120), np.clip(V_ * 1.9, 0, 1) ** 2)
                z = 1 / np.maximum(V_ - .5, 1e-3)
                c = ((np.floor((U - .5) * z * 1.6) + np.floor(z * 1.4)) % 2)
                a = np.where((V_ > .5)[..., None], mix(mix(rgb(240, 232, 214), rgb(40, 34, 60), c), rgb(214, 90, 120), np.clip(z / 26, 0, 1)), a)
            im.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)))
        return f
    for k in range(3):
        lab("picture_%d" % k, 512, 384, (0, 0, 0), pics(k))
    return "signs"


ALL = dict(terr=lambda: terrazzo("terrazzo", (232, 218, 196), [(226, 128, 106), (66, 142, 138), (226, 178, 84), (246, 240, 228), (120, 96, 88), (196, 176, 158)], 31),
           terr2=lambda: terrazzo("terrazzo_teal", (34, 92, 94), [(210, 222, 212), (236, 138, 112), (22, 60, 66), (92, 160, 154), (226, 190, 120)], 33, 1024, 2600),
           carpet=carpet, wallpaper=wallpaper, tile=tile, plaster=plaster, concrete=concrete, fabric=fabric, signs=signs)
if __name__ == "__main__":
    for k in (sys.argv[1:] or ALL):
        print(ALL[k](), flush=True)
