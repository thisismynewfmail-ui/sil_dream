"""Sundial, 3.7 m. Gold drum that turns; stone face, iron numerals and gold gnomon that do not.
A horizontal dial with the night missing: VI to VI, 20 degrees an hour, twelve at -Z (north)."""
from sdlib import *
FONT = os.path.join(ROOT, "assets", "fonts", "Cinzel-Bold.ttf"); ITAL = os.path.join(ROOT, "assets", "fonts", "Playfair-Italic.ttf")
reset()
R, H, RI = 1.85, .45, 1.36
drum = [lathe("dr", [(R - .10, .008), (R - .012, .008), (R, .02), (R, H - .012), (R - .012, H), (R - .055, H), (R - .055, H - .05)], "gold", 128, 30, u_rep=8, cap=False)]
drum += [torus("groove", R + .002, .006, "gold", 128, 6, z=H - .07), torus("groove2", R + .002, .006, "gold", 128, 6, z=.07)]
sun = [ball("s", .105, "gold", 28, 16)]
for k in range(16):
    a = TAU * k / 16
    L = .11 if k % 2 == 0 else .075
    sun.append(move(move(cyl("r", .024, L, "gold", 6, r2=.002), 0, 0, .10), 0, 0, 0, ry=360 * k / 16))
sm = join(sun, "sm"); move(sm, 0, -(R + .035), H / 2, s=(1, .5, 1))
drum.append(sm)                       # sun mark on the drum's front: this is where the light comes from
join(drum, "sundial_drum")

F = [lathe("face", [(0, H - .004), (R - .058, H - .004), (R - .058, .02), (0, .02)], "marble_dial", 96, 30, u_rep=4, cap=False)]
top = H - .004


def band(r0, r1, h, m="iron"):
    return lathe("band", [(r0, top - .002), (r0, top + h), (r1, top + h), (r1, top - .002)], m, 128, 30, cap=False)


F += [band(R - .098, R - .050, .022), band(RI - .030, RI + .012, .022)]
hours = ["VI", "VII", "VIII", "IX", "X", "XI", "XII", "I", "II", "III", "IV", "V", "VI"]
ring_w = (R - .098) - (RI + .012)
for i, s in enumerate(hours):
    ang = -120 + 20 * i                       # degrees clockwise from north
    t = text("num", s, .5, .036, "iron", FONT)
    a, b = bounds(t)
    move(t, -(a.x + b.x) / 2, 0, -(a.z + b.z) / 2)
    w, h = b.x - a.x, b.z - a.z
    arc = math.radians(20) * (RI + ring_w * .45) * .74
    move(t, s=(min(arc / w, ring_w * 1.06 / h * 1.05), 1, ring_w * 1.04 / h))
    move(t, rx=-90)                           # lie flat, tops pointing outward
    move(t, 0, RI + .012 + ring_w / 2, top + .008)
    move(t, rz=-ang)
    F.append(t)
for i in range(12 * 4 + 1):                    # quarter-hour ticks on the inner band
    a = math.radians(-120 + 5 * i)
    F.append(move(box("tk", .006 if i % 4 else .014, .05 if i % 4 else .08, .010, "gold", 0, y=RI - .070, z=top), rz=-math.degrees(a)))
# gnomon: two square gold rods, 45 degrees, exactly the V in the picture
sq = [(-.034, -.030), (.034, -.030), (.034, .030), (-.034, .030)]
F.append(sweep("g0", [(0, -.03, top + .030), (0, 1.33, top + .030)], 0, "gold", shape=sq, smooth=30))
F.append(sweep("g1", [(0, -.03, top + .0), (0, .60, top + .60), (0, 1.33, top + 1.31)], 0, "gold", shape=sq, smooth=30, scale=lambda t: 1.05 - .5 * t))
F.append(cyl("gf", .055, .030, "gold", 24, .006, y=-.02, z=top - .002))
for s, y in (("horas non numero", -.60), ("nisi serenas", -.80)):   # "I count only the sunny hours"
    t = text("motto", s, .15, .012, "gold", ITAL, spacing=1.12)
    move(t, rx=-90); move(t, 0, y, top + .004); F.append(t)
join(F, "sundial_face")
export("sundial")
