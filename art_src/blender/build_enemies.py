"""Tock and Fugit."""
from sdlib import *
import math
FONT = os.path.join(ROOT, "assets", "fonts", "Cinzel-Bold.ttf")

# ================= TOCK: origin on the floor, hub at 1.30 m, front -Y
reset()
HZ, R = 1.30, .47
P = [lathe("rim", [(r_, -h_) for r_, h_ in [(R - .035, -.075), (R - .010, -.080), (R + .012, -.070), (R + .022, -.048), (R + .022, -.030), (R + .008, -.018), (R + .016, 0), (R + .008, .020), (R - .02, .050), (R - .10, .085), (0, .100)]], "gold", 56, 35, axis="Y", cap=False)]
bm = bmesh.new(); uv = bm.loops.layers.uv.verify()
c = bm.verts.new((0, -.082, 0)); rg = [bm.verts.new((.437 * math.cos(TAU * i / 56), -.074, .437 * math.sin(TAU * i / 56))) for i in range(56)]
for i in range(56):
    f = bm.faces.new((c, rg[i], rg[(i + 1) % 56]))
    for l in f.loops:
        l[uv].uv = (.5 + l.vert.co.x / .437 / 2, .5 + l.vert.co.z / .437 / 2)
P.append(new("face", bm, "dial_tock", 60, keep_normals=True))
P[-1].data.update()
if P[-1].data.polygons[0].normal.y > 0:
    P[-1].data.flip_normals()
P += [cyl("arb", .034, .035, "gold", 20, .006, axis="Y", y=-.075), torus("hole", .044, .007, "iron", 24, 8, y=-.084, axis="Y")]
P.append(sweep("bow", [(.075 * math.cos(math.radians(a)), 0, R + .055 + .075 * math.sin(math.radians(a))) for a in range(-50, 231, 20)], .012, "gold", 8))   # pocket-watch bow
P += [cyl("crown", .030, .05, "gold", 14, .006, z=R + .005)]
# movement on the back: you can see it thinking
for r_, x, z, t in ((.17, -.10, .07, 22), (.12, .14, -.05, 16), (.085, .02, -.19, 12), (.06, .20, .16, 10)):
    g = [cyl("g", r_, .012, "brass", 28, axis="Y")]
    for k in range(t):
        a = TAU * k / t
        g.append(move(box("t", .020, .012, .028, "brass", base=False), r_ * math.cos(a), -.006, r_ * math.sin(a), ry=90 - math.degrees(a)))
    g += [cyl("ax", .012, .05, "steel_blue", 10, axis="Y", y=.01), torus("w", r_ * .62, .006, "gold", 24, 6, y=-.016, axis="Y")]
    P.append(move(join(g, "g"), x, .135 + .01 * (t % 3), z))
P.append(cyl("bk", .055, .16, "brass", 20, .01, axis="Y", y=.16))
d = join(P, "tock_dial"); d.location = (0, 0, HZ)


def hand(name, pts, y, th=.026, m="steel_blue"):
    o = plate(name, [pts + [(-x, z) for x, z in reversed(pts) if abs(x) > 1e-6]], th, m, .006, 2, y=y)
    move(o, 0, 0, 0, ry=180)                       # tip points down: they are legs now
    o.location = (0, 0, HZ)
    return o


# spade hour hand, sword minute hand, thin second hand with its counterweight up
hand("tock_leg_hour", [(0, -.16), (.050, -.13), (.050, -.07), (.026, -.03), (.024, .50), (.050, .60), (.115, .72), (.130, .83), (.085, .93), (.034, .99), (.028, 1.06), (0, 1.38)], -.105)
hand("tock_leg_min", [(0, -.18), (.045, -.15), (.045, -.08), (.022, -.03), (.018, .30), (.052, .62), (.044, .95), (0, 1.40)], .115)
s = join([hand("s", [(0, -.24), (.060, -.22), (.075, -.17), (.060, -.12), (.012, -.09), (.011, 1.45), (0, 1.60)], .150, .018, "red_lacquer")], "tock_leg_sec")
s.location = (0, 0, HZ)
export("tock")

# ================= FUGIT: a winged hourglass, origin at its waist
reset()
P = []
for s in (1, -1):
    P.append(lathe("pl", [(0, .345 * s), (.150, .345 * s), (.172, .335 * s), (.180, .318 * s), (.172, .300 * s), (.150, .292 * s), (0, .292 * s)], "gold", 32, 35, cap=False))
    P.append(lathe("fin", [(0, .345 * s), (.040, .345 * s), (.030, .365 * s), (.018, .375 * s), (.034, .40 * s), (.018, .43 * s), (0, .455 * s)], "gold", 18, 40, cap=False))
for k in range(3):
    a = TAU * k / 3 + math.pi / 2
    P.append(lathe("post", [(.014, -.295), (.020, -.27), (.010, -.24), (.012, 0), (.010, .24), (.020, .27), (.014, .295)], "gold", 10, 40, x=.142 * math.cos(a), y=.142 * math.sin(a), cap=False))
P += [torus("col", .040, .012, "gold", 24, 8), torus("eye", .062, .010, "steel_blue", 24, 8, y=-.060, axis="Y"), ball("lens", .044, "eye_red", 18, 10, 0, -.062, 0)]
join(P, "fugit_frame")
gr = lambda z: .028 + .100 * (1 - (1 - min(1, abs(z) / .22)) ** 1.7) if abs(z) < .22 else .128 - .02 * ((abs(z) - .22) / .07) ** 2
lathe("fugit_glass", [(gr(z), z) for z in [.29 * i / 14 for i in range(-14, 15)]], "glass_hourglass", 28, 180, cap=False)
join([lathe("s1", [(0, -.285), (.108, -.285), (.124, -.24), (.118, -.17), (.060, -.13), (0, -.115)], "sand", 20, 60, cap=False), lathe("s2", [(.020, .02), (.075, .10), (.098, .15), (.04, .13), (0, .12)], "sand", 20, 60, cap=False)], "fugit_sand")


def feather(L_, w, a, x, z, y=0.0):
    pts = [(0, -w * .30), (L_ * .15, -w * .5), (L_ * .55, -w * .52), (L_ * .88, -w * .30), (L_, 0), (L_ * .86, w * .28), (L_ * .5, w * .42), (L_ * .12, w * .36), (0, w * .24)]
    o = plate("f", [pts], .008, "gold", .002, 1)
    sp = sweep("sp", [(0, -.006, 0), (L_ * .96, -.006, 0)], .0045, "brass", 5, scale=lambda t: 1 - .7 * t)
    return move(join([o, sp], "f"), x, y, z, ry=-a)


for side, nm in ((1, "l"), (-1, "r")):
    W = [feather(.30 - .02 * i, .085, 14 - 15 * i, .02 + .055 * i, .015 - .012 * i, .006 * i) for i in range(5)]
    W.append(sweep("arm", [(0, 0, 0), (.16, 0, .045), (.30, 0, .035)], .015, "gold", 8, scale=lambda t: 1 - .35 * t))
    w = join(W, "fugit_wing_" + nm)
    T = [feather(.36 - .035 * i, .080, 8 - 17 * i, .01 + .035 * i, .005 - .010 * i, .006 * i) for i in range(6)]
    T.append(sweep("arm", [(0, 0, 0), (.12, 0, .010), (.22, 0, -.005)], .011, "gold", 8, scale=lambda t: 1 - .5 * t))
    t = join(T, "fugit_tip_" + nm)
    if side < 0:
        move(w, s=(-1, 1, 1)); move(t, s=(-1, 1, 1))
    w.location = (.10 * side, .05, .10)
    t.parent = w
    t.location = (.30 * side, 0, .035)
export("fugit")
