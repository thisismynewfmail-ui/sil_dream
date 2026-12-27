"""Wood, metals, dials and Earth."""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from texlib import *
FONTS = os.path.join(OUT, "..", "fonts")
NASA = os.environ.get("SD_NASA", "")


def wood(name, light, mid, dark, seed, rings=16, n=1024, pores=1.0, contrast=1.0):
    """Quarter-sawn board: grain runs along V."""
    u, v = grid(n)
    wu = u + 0.035 * fbm(u, v, 3, 4, seed, fy=1) + 0.010 * fbm(u, v, 12, 3, seed + 1, fy=2)
    ring = (wu * rings) % 1.0
    ring = np.where(ring < 0.78, ring / 0.78, (1 - ring) / 0.22) ** 1.5
    tone = norm01(fbm(u, v, 5, 4, seed + 2, fy=1))
    fib = norm01(fbm(u, v, 170, 3, seed + 3, 0.7, fy=5))
    pore = ss(0.72, 0.96, norm01(fbm(u, v, 240, 2, seed + 4, fy=12))) * pores
    fleck = ss(0.80, 1.0, norm01(ridged(u + 0.02 * fbm(u, v, 6, 2, seed + 7), v, 26, 2, seed + 5, 0.5, 8, fy=9)))
    c = mix(rgb(*light), rgb(*mid), np.clip(ring * 0.55 * contrast + tone * 0.45, 0, 1))
    c = mix(c, rgb(*dark), np.clip(ring ** 3 * 0.42 * contrast + pore * 0.45, 0, 1))
    c = mix(c, rgb(*light) * 1.06, fleck * 0.22)
    c = c * (0.86 + 0.26 * fib)[..., None]
    save(name + "_n", normal_from_height(-pore * 1.6 + fib * 0.7 - ring * 0.5, 1.1), 93)
    return save(name, c)


def metal_env():
    """The reflection every early-90s chrome object had: a sky, a hard horizon and a floor.
    Metals sample this so they read as metal even with nothing but space around them."""
    w, h = 1024, 512
    u, v = grid(w, h)
    t = v * 2 - 1                                             # -1 zenith .. 1 nadir
    sky = mix(rgb(20, 26, 60), rgb(150, 170, 214), ss(-1.0, 0.0, t) ** 1.6)
    hor = np.exp(-(t / 0.045) ** 2) * 1.0
    gnd = mix(rgb(120, 78, 52), rgb(26, 14, 12), ss(0.0, 0.9, t) ** 0.6)
    c = np.where((t < 0)[..., None], sky, gnd)
    c = c + hor[..., None] * rgb(255, 238, 210) * 0.85
    for cu, cv, su, sv, a in ((.20, .24, .035, .13, 1.0), (.27, .24, .010, .13, .7), (.70, .30, .06, .05, .55), (.47, .16, .02, .06, .5)):   # softboxes
        c = c + (np.exp(-(((u - cu) / su) ** 4 + ((v - cv) / sv) ** 4)) * a)[..., None] * rgb(255, 250, 240)
    c = c * (0.93 + 0.14 * norm01(fbm(u, v, 6, 3, 7, fy=3)))[..., None]
    return save("metal_env", c, 95)


def font(n, s):
    return ImageFont.truetype(os.path.join(FONTS, n + ".ttf"), s)


def dial(name, numerals, face=(244, 241, 230), ink=(18, 16, 20), blank=False, runes=False, sub=None, n=1024):
    """Enamel dial, drawn at 2x. Numerals stand radially like a real chapter ring."""
    S = n * 2
    im = Image.new("RGB", (S, S), face)
    d = ImageDraw.Draw(im)
    c = S / 2
    for i in range(60):
        a = np.radians(i * 6)
        r0, r1, w = (.905, .965, 14) if i % 5 == 0 else (.93, .96, 5)
        d.line([(c + c * r0 * np.sin(a), c - c * r0 * np.cos(a)), (c + c * r1 * np.sin(a), c - c * r1 * np.cos(a))], fill=ink, width=w)
    for r, w in ((.90, 5), (.97, 7), (.56, 4)):
        d.ellipse([c - c * r, c - c * r, c + c * r, c + c * r], outline=ink, width=w)
    if not blank:
        f = font("Cinzel-Bold", int(S * .092))
        for i, s in enumerate(numerals):
            a = i * 30
            t = Image.new("L", (S, S), 0)
            td = ImageDraw.Draw(t)
            bb = td.textbbox((0, 0), s, font=f)
            tw, th = bb[2] - bb[0], bb[3] - bb[1]
            g = Image.new("L", (tw + 8, th + 8), 0)
            ImageDraw.Draw(g).text((4 - bb[0], 4 - bb[1]), s, font=f, fill=255)
            k = min(1.0, S * .165 / tw)
            g = g.resize((max(1, int(tw * k)), int(S * .118)), Image.LANCZOS)
            t.paste(g, (int(c - g.size[0] / 2), int(c - c * .735 - g.size[1] / 2)))
            t = t.rotate(-a, Image.BICUBIC, center=(c, c))
            im.paste(Image.new("RGB", (S, S), ink), (0, 0), t)
    if sub:
        f = font("Playfair-Italic", int(S * .030))
        for k, s in enumerate(sub):
            bb = d.textbbox((0, 0), s, font=f)
            d.text((c - (bb[2] - bb[0]) / 2, c + S * (.105 + .038 * k)), s, font=f, fill=ink)
    a = np.asarray(im.resize((n, n), Image.LANCZOS)).astype(F) / 255
    u, v = grid(n)
    rr = np.hypot(u - .5, v - .5) * 2
    a = a * (1 - 0.10 * ss(.7, 1.0, rr))[..., None]
    a = a * (0.965 + 0.05 * norm01(fbm(u, v, 5, 5, 71)))[..., None]
    cr = ridged(*warp(u, v, .06, 6, 72), 5, 3, 73, .5, 34)             # hairline crazing in the enamel
    a = mix(a, rgb(150, 136, 110), ss(.70, 1.0, norm01(cr, 5, 99.8)) * .38)
    return save(name, a, 94)


ROM = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]


def earth():
    Image.MAX_IMAGE_PIXELS = None
    day = Image.open(os.path.join(NASA, "earth_day.jpg")).convert("RGB").resize((4096, 2048), Image.LANCZOS)
    a = np.asarray(day).astype(F) / 255
    lum = a.mean(-1, keepdims=True)
    water = ((a[..., 2] > a[..., 0] * 1.25) & (lum[..., 0] < .42)).astype(F)
    water = np.asarray(Image.fromarray((water * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(F) / 255
    save("earth_day", a, 91)
    cl = np.asarray(Image.open(os.path.join(NASA, "clouds2k.jpg")).convert("L").resize((4096, 2048), Image.BICUBIC)).astype(F) / 255
    u, v = grid(4096, 2048)
    det = fbm(u, v, 96, 4, 5, .62, fy=48)                               # fine structure the 2K source lacks
    cl = np.clip(cl + det * .30 * ss(.06, .5, cl) * (1 - ss(.75, 1, cl)), 0, 1)
    land = (1 - water) * (1 - ss(.60, .85, lum[..., 0]))
    lat = 1 - np.abs(v * 2 - 1)
    city = norm01(fbm(u, v, 40, 5, 9, .75, fy=20)) ** 5 * land * ss(.18, .5, lat)
    r = np.random.default_rng(3).random((2048, 4096)).astype(F)
    city = np.clip(city * 2.2 * (r > .55) + city * .5, 0, 1)
    return save("earth_masks", np.stack([cl, water, city], -1), 92)    # R clouds, G ocean, B city lights


ALL = dict(
    oak=lambda: wood("oak_gold", (236, 172, 92), (206, 128, 54), (122, 62, 22), 200, 15, contrast=.8),
    walnut=lambda: wood("walnut", (140, 88, 56), (98, 56, 34), (44, 24, 16), 230, 12),
    env=metal_env,
    dial_g=lambda: dial("dial_grandfather", ROM, sub=["Tempus", "est quaeso"]),
    dial_t=lambda: dial("dial_tock", ROM, face=(248, 246, 238)),
    earth=earth)
if __name__ == "__main__":
    for k in (sys.argv[1:] or ALL):
        print(ALL[k](), flush=True)
