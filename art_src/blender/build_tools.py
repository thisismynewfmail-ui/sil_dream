"""First-person tools. Muzzle points to +Y in Blender (Godot -Z). Each is held by a hand that is not yours."""
from sdlib import *
import sdf
from sdf import cone, chain, smin, smax, box as sbox, ellipsoid, sphere
import numpy as np


def held_hand(name, grip=.021, trig=True, gz=0.0):
    """A right hand closed round a grip that runs down and back from the origin."""
    def f(P):
        P = P - np.array([0, 0, gz])
        palm = smin(sbox(P, (.024, -.050, -.045), (.013, .034, .038), .013), cone(P, (.018, -.066, -.030), (.014, -.060, -.080), .020, .017), .018)
        wrist = cone(P, (.026, -.090, -.060), (.044, -.172, -.095), .0265, .0290)
        d = smin(palm, wrist, .030)
        fg = None
        rows = [(-.004, .0100), (-.027, .0104), (-.049, .0100), (-.069, .0088)]
        for i, (z, r) in enumerate(rows):
            if i == 0 and trig:
                p = [(.031, -.026, z), (.034, .016, z + .003), (.024, .046, z + .001), (.007, .052, z - .004)]
            else:
                y = -.004 * i
                p = [(.031, -.030 + y, z), (.031, .010 + y, z), (.010, .027 + y, z), (-.014, .020 + y, z), (-.021, .004 + y, z)][: 5 if i < 3 else 4]
            rr = [r * 1.16, r * 1.04, r * .96, r * .88, r * .80][:len(p)]
            c = chain(P, p, rr, .005)
            fg = c if fg is None else smin(fg, c, .0022)
        th = chain(P, [(.012, -.062, -.018), (-.016, -.040, .006), (-.023, -.004, .010), (-.021, .020, .009)], [.0165, .0132, .0112, .0092], .006)
        nail = ellipsoid(P, (-.030, .012, .013), (.006, .009, .006))
        return smin(smin(d, fg, .012), th, .013)
    h = sdf.mesh(name + "_skin", f, (-.045, -.185, -.13 + gz), (.085, .075, .05 + gz), .0034, "silicone_hand", 2, 5200)
    cuff = lathe("cuff", [(.0285, 0), (.0335, .002), (.0345, .008), (.0325, .012), (.0345, .016), (.0345, .026), (.0325, .030), (.0335, .034), (.0300, .037), (.020, .034), (0, .030)], "chrome", 28, 40, cap=False)
    move(cuff, rx=118, rz=-12); move(cuff, .0425, -.160, -.090 + gz)
    return join([h, cuff], name)


# ================= RAYTRACER
reset()
P = []
grip = [(-.013, -.020), (.013, -.020), (.017, -.010), (.017, .012), (.012, .021), (-.012, .021), (-.017, .012), (-.017, -.010)]
P.append(sweep("grip", [(0, .008, -.004), (0, -.012, -.045), (0, -.030, -.092), (0, -.034, -.102)], 0, "walnut", shape=[(b, a) for a, b in grip], smooth=50, scale=lambda t: 1.0 + .10 * math.sin(t * 3.1)))
P.append(cyl("butt", .021, .008, "brass", 20, .003, y=-.0355, z=-.110)); move(P[-1], rx=0)
P += [box("frame", .026, .150, .026, "brass", .006, 3, y=.030, z=.000), box("spine", .016, .170, .010, "chrome", .004, 2, y=.030, z=.025)]
P.append(sweep("guard", bez((0, .052, .002), (0, .078, -.050), (0, .030, -.056), (0, .008, -.030), 12), .0030, "brass", 8))
P.append(sweep("trig", bez((0, .036, .002), (0, .030, -.010), (0, .036, -.022), (0, .044, -.030), 6), .0030, "chrome", 8))
B = [(.0165, .085), (.0205, .088), (.0205, .098), (.0160, .101), (.0145, .128), (.0190, .131), (.0190, .139), (.0145, .142), (.0135, .166), (.0180, .169), (.0180, .177), (.0135, .180), (.0130, .205), (.0165, .214), (.0215, .236), (.0235, .243), (.0215, .247), (.0165, .240), (.012, .225), (0, .223)]
P.append(lathe("barrel", [(r, -h) for r, h in B], "chrome", 36, 40, axis="Y", z=.012, cap=False))
P += [torus("mz", .0195, .0024, "gold", 32, 8, y=.244, z=.012, axis="Y")]
for s in (1, -1):    # prism cradle
    P.append(plate("ck", [[(-.004, 0), (.022, 0), (.018, .034), (.012, .040), (.006, .040), (0, .034)]], .004, "brass", .001, 1))
    move(P[-1], 0, 0, 0, rz=90); move(P[-1], .0, .036 if s > 0 else .104, .028); move(P[-1], 0, 0, 0)
P += [cyl("sightb", .0022, .012, "iron", 8, z=.034, y=-.040, x=.006), cyl("sightb", .0022, .012, "iron", 8, z=.034, y=-.040, x=-.006), cyl("sightf", .0020, .012, "gold", 8, z=.030, y=.176)]
P.append(lathe("gauge", [(0, 0), (.0125, 0), (.0135, .002), (.0135, .007), (.012, .009), (0, .009)], "brass", 24, 40, axis="X", x=-.0215, y=.010, z=.014, cap=False))
P.append(sweep("tube", bez((.012, .070, .022), (.034, .080, .040), (.034, .130, .040), (.0150, .150, .020), 12), .0022, "copper", 8))
join(P, "rt_body")
join([cyl("lens", .0150, .003, "glass_lens", 28, axis="Y", y=.236, z=.012)], "rt_lens")
pr = plate("rt_prism_g", [[(.0165 * math.sin(TAU * k / 3), .0165 * math.cos(TAU * k / 3)) for k in range(3)]], .050, "glass_prism", .0010, 1)
ax = cyl("ax", .0020, .066, "chrome", 8, axis="Y", y=.033)
pris = empty("rt_prism", (0, .070, .056))
for o in (pr, ax):
    o.parent = pris
cell = empty("rt_cell", (0, -.060, .010))
c1 = join([lathe("c", [(0, 0), (.0120, 0), (.0130, .003), (.0130, .010), (.0105, .012)], "brass", 22, 40, axis="Y", cap=False), lathe("c", [(.0105, -.030), (.0130, -.028), (.0130, -.020), (.0105, -.018)], "brass", 22, 40, axis="Y", cap=False)], "rt_cell_cap")
c2 = lathe("rt_cell_glow", [(0, .010), (.0090, .010), (.0090, -.020), (0, -.020)], "glow_ray", 18, 40, axis="Y", cap=False)
c3 = lathe("rt_cell_glass", [(.0103, .011), (.0103, -.020)], "glass_clear", 22, 60, axis="Y", cap=False)
for o in (c1, c2, c3):
    o.parent = cell
for k in range(5):
    l = ball("rt_lamp_%d" % k, .0034, "lamp", 10, 6, 0, 0, 0)
    l.location = (.0140, .022 + .0125 * k, .014)
held_hand("rt_hand")
export("raytracer")

# ================= GIZMO
reset()
P = [sweep("grip", [(0, .010, .002), (0, -.012, -.045), (0, -.030, -.100)], 0, "rubber", shape=[(b * 1.02, a * 1.04) for a, b in grip], smooth=50)]
for i in range(6):
    P.append(move(torus("rb", .0185, .0022, "rubber", 18, 6), 0, -.004 - .0050 * i, -.018 - .0135 * i, rx=22, s=(.95, 1.12, 1)))
P += [box("hd", .034, .070, .034, "beige", .010, 3, y=.018, z=.000), box("hd2", .040, .030, .040, "beige_dark", .008, 2, y=-.018, z=-.003), cyl("nk", .012, .030, "chrome", 20, .003, axis="Y", y=.080, z=.017)]
yoke = [(.056 * math.sin(math.radians(a)), .142 - .064 * math.cos(math.radians(a)), .017) for a in range(-108, 109, 12)]
P.append(sweep("yoke", yoke, .0060, "chrome", 12, scale=lambda t: .75 + .5 * math.sin(math.pi * t)))
for s in (1, -1):
    e = yoke[-1] if s > 0 else yoke[0]
    P += [ball("tip", .0085, "chrome", 16, 10, *e), torus("tr", .0085, .0018, "gold", 18, 6, *e, axis="X")]
for k, m in enumerate(("axis_x", "axis_y", "axis_z")):
    P.append(cyl("btn", .0040, .004, m, 14, .001, x=-.010 + .010 * k, y=.024, z=.033))
P.append(box("scr", .022, .003, .014, "screen_green", 0, y=-.0345, z=.000))
P.append(sweep("trig", bez((0, .038, -.004), (0, .034, -.014), (0, .040, -.024), (0, .046, -.030), 6), .0034, "axis_x", 8))
join(P, "gz_body")
A = empty("gz_arrows", (0, .142, .017)); Rr = empty("gz_rings", (0, .142, .017))
for m, d in (("axis_x", (1, 0, 0)), ("axis_y", (0, 0, 1)), ("axis_z", (0, -1, 0))):
    v = Vector(d); o = [cyl("s", .0017, .030, m, 10, z=.007), cyl("h", .0060, .014, m, 16, r2=.0002, z=.036)]
    a = join(o, "gz_" + m); a.data.transform(v.to_track_quat("Z", "Y").to_matrix().to_4x4()); a.parent = A
    r = torus("gzr_" + m, .040, .0016, m, 48, 6, axis={"axis_x": "X", "axis_y": "Z", "axis_z": "Y"}[m]); r.parent = Rr
cb = box("gz_cube", .011, .011, .011, "axis_w", .0012, 1, base=False); cb.parent = A
cs = ball("gz_ball", .0065, "axis_w", 16, 10); cs.parent = Rr
held_hand("gz_hand")
export("gizmo")

# ================= TESSELLATOR: everything about it is a triangle
reset()
T = lambda r, a=0: [(r * math.sin(TAU * k / 3 + a), r * math.cos(TAU * k / 3 + a)) for k in range(3)]


def prism(n, r, y0, y1, m, x=0, z=0, a=0, bev=.0015, hole=None):
    o = plate(n, [T(r, a)] + ([T(hole, a)] if hole else []), y1 - y0, m, bev, 1)
    return move(o, x, (y0 + y1) / 2, z)


P = [sweep("grip", [(0, .008, -.004), (0, -.014, -.045), (0, -.034, -.100)], 0, "rubber", shape=[(b * 1.05, a * 1.05) for a, b in grip], smooth=40)]
def tess_body(Q):   # something smooth...
    d = sdf.smin(ellipsoid(Q, (0, .018, .014), (.040, .082, .040)), ellipsoid(Q, (0, -.070, .006), (.027, .060, .028)), .035)
    d = sdf.smin(d, cone(Q, (0, .02, .016), (0, .135, .012), .034, .030), .03)
    return sdf.smin(d, ellipsoid(Q, (0, .030, .046), (.018, .034, .016)), .020)


rb = sdf.mesh("rcv", tess_body, (-.06, -.15, -.05), (.06, .18, .08), .0045, "teal_metal", 1, 190)   # ...made many
shade(rb, 1)
uv_box(rb)
P += [rb, prism("rc3", .044, .112, .122, "chrome", z=.012)]
for (x, z) in T(.0205):
    P.append(prism("brl", .0165, .100, .345, "gunmetal", x=x, z=z + .010, bev=.0012, hole=.0115))
P += [prism("cl1", .044, .150, .162, "chrome", z=.010, bev=.002), prism("cl2", .046, .322, .345, "chrome", z=.010, bev=.003, hole=.036)]
P.append(sweep("guard", bez((0, .056, -.008), (0, .078, -.052), (0, .030, -.058), (0, .008, -.032), 12), .0032, "chrome", 8))
P.append(sweep("trig", bez((0, .038, -.006), (0, .032, -.014), (0, .038, -.024), (0, .046, -.032), 6), .0032, "chrome", 8))
P += [cyl("sf", .0020, .010, "glow_tri", 8, z=.052, y=.330)]
join(P, "ts_body")
pu = [prism("p", .040, -.040, .040, "chrome", z=0, a=math.pi, bev=.004)] + [prism("pr", .0425, -.034 + .016 * i, -.028 + .016 * i, "teal_metal", a=math.pi, bev=.001) for i in range(5)]
pm = join(pu, "ts_pump"); pm.location = (0, .232, -.022)
co = empty("ts_core", (0, .012, .070))
g = prism("ts_core_g", .0120, -.009, .009, "glow_tri", bev=.001); g.parent = co
held_hand("ts_hand")
export("tessellator")
