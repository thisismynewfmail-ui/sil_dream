"""The western court: the great Hand, the islands' numerals, the hotel door at the end of the arcade."""
from sdlib import *
FONT = os.path.join(ROOT, "assets", "fonts", "Cinzel-Bold.ttf")
reset()
# --- The Hand: 7.2 m, a clock hand turned on a lathe so its shadow is the same from every side
pr = [(0, 0), (1.35, 0), (1.42, .04), (1.44, .12), (1.40, .20), (1.22, .28), (1.18, .34), (1.24, .40), (1.26, .50), (1.20, .58), (.98, .66), (.80, .78), (.72, .95), (.66, 1.3), (.62, 2.2), (.60, 3.0), (.60, 3.25), (.70, 3.32), (.72, 3.40), (.66, 3.48)]
pr += [(.62 + .56 * math.sin(math.pi * t) ** .9, 3.55 + 2.15 * t) for t in [i / 16 for i in range(1, 16)]]
pr += [(.52, 5.74), (.60, 5.80), (.60, 5.88), (.46, 5.96)] + [(.44 * (1 - t) ** .82, 6.0 + 1.2 * t) for t in [i / 7 for i in range(0, 7)]] + [(0, 7.2)]
h = lathe("great_hand", pr, "gold_old", 64, 32, u_rep=4, cap=False)
ring = [torus("r", 1.19, .035, "iron", 64, 8, z=4.62), torus("r", .69, .035, "iron", 48, 8, z=2.6)]
join([h] + ring, "great_hand")

for s in ("III", "VI", "IX", "XII"):     # numerals that stand on the islands, 2.4 m
    t = text("n", s, 3.2, .42, "gold_old", FONT, bev=.03)
    a, b = bounds(t); move(t, -(a.x + b.x) / 2, 0, -a.z)
    w = b.x - a.x
    pl = rect_loft("pl", w + .3, .62, [(.06, 0), (.06, .10), (.02, .14), (.02, .22), (0, .24)], "granite_cream")
    move(t, 0, 0, .23)
    join([t, pl], "isle_" + s)

# --- broken end of the west walk: a heap of what used to be floor
import random
random.seed(4)
P = []
for i in range(14):
    b = box("c", random.uniform(.35, 1.0), random.uniform(.35, .9), random.uniform(.25, .5), "block_grey" if i % 2 else "block_rust", .012, 1, base=False)
    P.append(move(b, random.gauss(0, .9), random.gauss(0, .7), .16 + .20 * (i % 4), random.uniform(-25, 25), random.uniform(-25, 25), random.uniform(0, 90)))
join(P, "rubble")

# --- hotel door, standing by itself. Origin at the threshold; it opens on its left edge.
W, H, D = 1.02, 2.14, .16
P = [box("jl", .11, D, H + .11, "door_cream", .008, 2, x=-W / 2 - .055), box("jr", .11, D, H + .11, "door_cream", .008, 2, x=W / 2 + .055), box("jt", W, D, .11, "door_cream", .008, 2, z=H)]
P.append(rect_loft("crown", W + .22, D, [(0, 0), (.015, .012), (.02, .05), (.05, .075), (.055, .10), (.03, .115)], "door_cream", z=H + .11))
for y in (-D / 2, D / 2):
    P.append(sweep("arch", [(-W / 2 - .11, y, 0), (-W / 2 - .11, y, H + .11), (W / 2 + .11, y, H + .11), (W / 2 + .11, y, 0)], 0, "brass", shape=[(-.008, -.008), (.008, -.008), (.008, .008), (-.008, .008)], smooth=30))
P.append(box("th", W + .24, .30, .02, "brass", .004, 1))
P += [box("sb", .52, .10, .17, "sign_box", .012, 2, z=H + .30), box("st", .04, .04, .10, "brass", z=H + .21)]
for y, rz in ((-.054, 0), (.054, 180)):
    e = text("e", "EXIT", .135, .012, "sign_red", os.path.join(ROOT, "assets", "fonts", "PlexSans-Bold.ttf")); move(e, 0, 0, H + .385); move(e, 0, y if rz == 0 else 0, 0)
    if rz: move(e, rz=180); move(e, 0, .054, 0)
    P.append(e)
join(P, "door_frame")
L_ = [box("leaf", W - .010, .050, H - .024, "door_teal", .006, 2, z=.020)]
for z0, z1 in ((.16, .92), (1.06, 2.0)):
    for sx in (-1, 1):
        for y, r in ((-.025, 90), (.025, -90)):
            p = rect_loft("pn", .36, z1 - z0, [(.012, 0), (.012, .006), (0, .008), (-.018, .001), (-.05, .001), (-.066, .010)], "door_teal")
            move(p, rx=r); L_.append(move(p, sx * .235, y, (z0 + z1) / 2))
for y, s in ((-.025, -1), (.025, 1)):
    L_ += [lathe("rose", [(0, 0), (.030, 0), (.030, .004), (.012, .010), (.009, .030), (.012, .038), (.026, .046), (.031, .060), (.026, .074), (0, .080)], "brass", 24, 40, cap=False)]
    move(L_[-1], rx=90 if s < 0 else -90); move(L_[-1], .425, y, 1.0)
    n = text("num", "1", .16, .008, "brass", FONT, bev=.002)
    if s > 0: move(n, rz=180)
    L_.append(move(n, 0, y + .004 * s, 1.72)); L_.append(ball("ph", .009, "brass", 10, 6, 0, y, 1.56))
leaf = join(L_, "door_leaf")
pivot(leaf, -W / 2 + .005, 0, 0)
export("hours")
