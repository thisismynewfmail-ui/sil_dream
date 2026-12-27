"""Hotel Radiosity. Architecture and built-in furniture, grouped by lightmap: everything here is baked.
Blender axes: +X east, +Y north, Z up. Atrium centre is the origin."""
from sdlib import *
from shell import *
import sdlib
reset()
A = 9.5
HS = A * math.tan(math.pi / 8)            # half a side of the octagon
G, M = 4.2, 4.6                           # ground ceiling, gallery floor
GROUPS = {0: [], 1: [], 2: [], 3: []}
CO, TE, CR, WH, PN = "ht_coral", "ht_teal", "ht_cream", "ht_white", "walnut"


def add(g, *objs):
    GROUPS[g] += [o for o in objs if o]
    return objs[0]


def side(k):
    a = math.radians(45 * k)
    c = Vector((A * math.cos(a), A * math.sin(a)))
    t = Vector((-math.sin(a), math.cos(a)))
    return c, t


def octo(ap=A):
    r = ap / math.cos(math.pi / 8)
    return [(r * math.cos(math.radians(22.5 + 45 * k)), r * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]


def wall_r(deg):
    d = (deg + 22.5) % 45 - 22.5
    return A / math.cos(math.radians(d))


# =============================================================== 0  ATRIUM
S = Shell("atrium")
HOLES_G = {0: [(HS - 2.2, HS + 2.2, 0, 3.3, .4)], 2: [(HS - 3.4, HS + 3.4, 0, 3.7, .2)], 6: [(HS - 2.6, HS + 2.6, 0, 3.4, .4)]}
HOLES_U = {2: [(HS - 1.3, HS + 1.3, M, 7.2, 0)]}
for k in (0, 7, 6, 5):
    HOLES_U[k] = [(HS - 1.0, HS + 1.0, M + .10, 7.3, 1.05, TE)]
for k in range(8):                         # counter-clockwise, so the room is on the left
    c, t = side(k)
    a, b = c - t * HS, c + t * HS
    S.wall(a, b, 0, G, CO, HOLES_G.get(k, []), CR, bands=[(0, 1.05, PN), (1.05, G, CO)])
    S.wall(a, b, G, 8.6, CR, HOLES_U.get(k, []), TE)
    if k in (0, 7, 6, 5):                  # back of each alcove
        n = Vector((c.x, c.y)).normalized()
        q = [c + n * 1.05 + t * s for s in (-1.0, 1.0)]
        S.face([(*q[0], M + .10), (*q[0], 7.3), (*q[1], 7.3), (*q[1], M + .10)], TE)
oc = octo()
gap_g = [((k - 1) % 8, h[0], h[1]) for k, hs in HOLES_G.items() for h in hs]
gap_u = [((k - 1) % 8, h[0], h[1]) for k, hs in HOLES_U.items() for h in hs]
S.trim(oc, BASEBOARD, PN, True, gap_g)
S.trim(oc, shift(RAIL, 1.05), PN, True, gap_g)
S.trim(oc, shift(BASEBOARD, M), PN, True, gap_u)
S.trim(oc, shift([(0, -.30), (.02, -.30), (.05, -.22), (.16, -.14), (.18, -.06), (.30, -.02), (.32, .06), (0, .06)], 8.55), CR, True)
# floor: terrazzo, a teal ring between brass strips, and the pool
ring = lambda r, n=72, a0=0: [(r * math.cos(TAU * i / n + a0), r * math.sin(TAU * i / n + a0)) for i in range(n)]
S.poly(oc, 0, "ht_terrazzo", True, [ring(6.12)])
S.poly(ring(6.12), 0, "brass_floor", True, [ring(6.08)])
S.poly(ring(6.08), 0, "ht_terrazzo_teal", True, [ring(5.62)])
S.poly(ring(5.62), 0, "brass_floor", True, [ring(5.58)])
S.poly(ring(5.58), 0, "ht_terrazzo", True, [ring(3.20)])
# dome: eight ribbed panels to a glazed drum
RD, ZD = 3.55, 10.7
top = [(RD / math.cos(math.pi / 8) * math.cos(math.radians(22.5 + 45 * k)), RD / math.cos(math.pi / 8) * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
inner = [(x * (1 - .32 / A), y * (1 - .32 / A)) for x, y in oc]
S.poly(oc, 8.61, CR, False, [inner])
for k in range(8):
    k2 = (k + 1) % 8
    S.face([(*inner[k], 8.61), (*top[k], ZD), (*top[k2], ZD), (*inner[k2], 8.61)], WH)
    S.face([(*top[k], ZD), (*top[k], ZD + .9), (*top[k2], ZD + .9), (*top[k2], ZD)], CR)
atr = add(0, S.build())
ribs = []
for k in range(8):
    p, q = Vector((*inner[k], 8.60)), Vector((*top[k], ZD))
    ribs.append(sweep("rib", [p, q, q + Vector((0, 0, .9))], 0, "brass", shape=[(-.045, -.05), (.045, -.05), (.045, .05), (-.045, .05)], smooth=30))
    a, b = Vector((*top[k], ZD)), Vector((*top[(k + 1) % 8], ZD))
    ribs.append(sweep("rr", [a, b], .05, "brass", 8))
    for f_ in (.34, .67):
        a = Vector((*inner[k], 8.61)).lerp(Vector((*top[k], ZD)), f_); b = Vector((*inner[(k + 1) % 8], 8.61)).lerp(Vector((*top[(k + 1) % 8], ZD)), f_)
        ribs.append(sweep("rh", [a, b], .022, "brass", 6))
for i in range(-3, 4):                     # skylight bars
    L_ = math.sqrt(max(.1, (RD * 1.04) ** 2 - (i * 1.0) ** 2))
    ribs += [sweep("sb", [(i * 1.0, -L_, ZD + .86), (i * 1.0, L_, ZD + .86)], .022, "iron", 6), sweep("sb", [(-L_, i * 1.0, ZD + .86), (L_, i * 1.0, ZD + .86)], .022, "iron", 6)]
add(0, join(ribs, "atrium_ribs"))
sky = Shell("skylight"); sky.poly(top, ZD + .9, "ht_skylight", False); add(0, sky.build())

# gallery ring, cut away where the stair comes up
RI, T0, T1 = 6.6, -147.0, 150.0
E = Shell("gallery")
n = 66
ang = [T0 + (T1 - T0) * i / n for i in range(n + 1)]
corners = sorted(set([round(a, 4) for a in ang] + [22.5 + 45 * k for k in range(-4, 4) if T0 < 22.5 + 45 * k < T1]))
pt = lambda r, a, z: (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z)
for a, b in zip(corners[:-1], corners[1:]):
    E.face([pt(RI, a, M), pt(wall_r(a), a, M), pt(wall_r(b), b, M), pt(RI, b, M)], "ht_carpet")
    E.face([pt(RI, b, G), pt(wall_r(b), b, G), pt(wall_r(a), a, G), pt(RI, a, G)], WH)
    E.face([pt(RI, a, M), pt(RI, b, M), pt(RI, b, G), pt(RI, a, G)], TE, True)
for a, fl in ((T0, 0), (T1, 1)):
    q = [pt(RI, a, M), pt(wall_r(a), a, M), pt(wall_r(a), a, G), pt(RI, a, G)]
    E.face(q if fl else q[::-1], TE)
add(0, E.build())
P = []
for z, r_ in ((M + .02, .035), (G + .03, .030)):
    P.append(sweep("lip", [pt(RI - .005, a, z) for a in ang], r_, "brass", 8))
P.append(sweep("rail", [pt(RI + .06, a, M + 1.02) for a in ang], .032, "brass", 10))
P.append(sweep("rail2", [pt(RI + .06, a, M + .16) for a in ang], .014, "brass", 6))
for i in range(0, n + 1, 3):
    P += [cyl("post", .018, 1.0, "brass", 10, x=pt(RI + .06, ang[i], 0)[0], y=pt(RI + .06, ang[i], 0)[1], z=M), ball("kn", .034, "brass", 12, 8, *pt(RI + .06, ang[i], M + 1.06))]
add(0, join(P, "gallery_rail"))
gl = Shell("gallery_glass")
for i in range(n):
    gl.face([pt(RI + .06, ang[i], M + .20), pt(RI + .06, ang[i + 1], M + .20), pt(RI + .06, ang[i + 1], M + .96), pt(RI + .06, ang[i], M + .96)], "glass_clear", True)
glass_rail = gl.build()

# columns: smooth, slightly swollen, three gold rings
for a in (22.5, 67.5, 112.5, 247.5, 292.5, 337.5):
    x, y, _ = pt(RI + .36, a, 0)
    pr = [(0, 0), (.40, 0), (.42, .02), (.42, .10), (.36, .14), (.30, .17)] + [(.27 + .035 * math.sin(math.pi * i / 14) - .03 * i / 14, .20 + 3.55 * i / 14) for i in range(15)] + [(.28, 3.80), (.40, 3.98), (.46, 4.06), (.46, G)]
    o = [lathe("c", pr, TE, 36, 40, x=x, y=y, cap=False)] + [torus("r", rr, .022, "gold", 32, 8, x=x, y=y, z=z) for z, rr in ((.21, .285), (3.70, .262), (3.62, .262))]
    add(0, join(o, "gallery_column"))

# the stair: 26 risers sweeping up the west wall, solid underneath
N_, A0, A1 = 26, 213.0, 150.0
st = Shell("stair")
for i in range(N_):
    a, b = A0 + (A1 - A0) * i / N_, A0 + (A1 - A0) * (i + 1) / N_
    z0, z1 = M * i / N_, M * (i + 1) / N_
    mids = [a] + [c_ for c_ in (202.5, 157.5) if b < c_ < a] + [b]
    st.face(([pt(RI, b, z1), pt(RI, a, z1)] + [pt(wall_r(q), q, z1) for q in mids])[::-1], "ht_carpet")
    st.face([pt(RI, a, z0), pt(wall_r(a), a, z0), pt(wall_r(a), a, z1), pt(RI, a, z1)][::-1], CR)
    st.face([pt(RI, a, 0), pt(RI, b, 0), pt(RI, b, z1), pt(RI, a, z1)], CO, True)
st.face([pt(RI, A1, 0), pt(wall_r(A1), A1, 0), pt(wall_r(A1), A1, G), pt(RI, A1, G)], CO)
add(0, st.build())
P = []
for i in range(N_ + 1):
    a = A0 + (A1 - A0) * min(i, N_) / N_
    z = M * i / N_
    if i % 2 == 0 and i < N_ + 1:
        x, y, _ = pt(RI + .06, a, 0)
        P += [cyl("p", .016, 1.0, "brass", 10, x=x, y=y, z=z)]
hr = [pt(RI + .06, A0 + (A1 - A0) * i / N_, M * i / N_ + 1.0) for i in range(N_ + 1)]
P += [sweep("hr", [Vector(hr[0]) + Vector((.10, -.22, -.10)), Vector(hr[0]) + Vector((.05, -.10, .0))] + hr + [pt(RI + .06, A1, M + 1.02)], .032, "brass", 10), ball("nk", .06, "brass", 16, 10, *(Vector(hr[0]) + Vector((.10, -.24, -.10))))]
P += [sweep("nz", [pt(RI + .01, A0 + (A1 - A0) * i / N_, M * (i + 1) / N_ + .004), pt(wall_r(A0 + (A1 - A0) * i / N_) - .03, A0 + (A1 - A0) * i / N_, M * (i + 1) / N_ + .004)], .009, "brass", 4) for i in range(N_)]
add(0, join(P, "stair_rail"))

# mirror pool and the plinth the hotel was built around
po = [lathe("curb", [(2.86, -.02), (2.86, .24), (2.88, .27), (2.92, .285), (3.12, .285), (3.17, .27), (3.20, .24), (3.20, .06), (3.26, .03), (3.28, 0)], "ht_terrazzo_teal", 96, 35, cap=False), torus("cb", 3.02, .010, "brass", 96, 6, z=.288),
      lathe("basin", [(2.86, .10), (2.86, -.30), (0, -.30)], "ht_pool", 72, 35, cap=False)]
for q in po:
    if q.name.startswith("basin"):
        q.data.flip_normals()
add(0, *po)
pl = [lathe("pl", [(.95, -.30), (.95, .10), (.92, .14), (.80, .16), (.78, .22), (.70, .26), (.66, .34), (.64, .92), (.66, 1.00), (.74, 1.05), (.80, 1.07), (.82, 1.10), (.82, 1.20), (.80, 1.22), (0, 1.22)], CR, 64, 32, cap=False),
      torus("g1", .70, .018, "gold", 64, 8, z=.30), torus("g2", .70, .016, "gold", 64, 8, z=1.00), torus("g3", .52, .008, "brass", 64, 6, z=1.222), torus("g4", .30, .006, "brass", 48, 6, z=1.222)]
for i in range(24):
    a = TAU * i / 24
    pl.append(cyl("fl", .030, .50, CR, 8, x=.645 * math.cos(a), y=.645 * math.sin(a), z=.38))
add(0, join(pl, "plinth"))
PED = [0, 60, 120, 180, 240, 300]
for i, a in enumerate((240, 180, 120, 60, 0, 300)):   # One is nearest the door you came in by
    x, y = 4.45 * math.cos(math.radians(a)), 4.45 * math.sin(math.radians(a))
    o = [lathe("p", [(0, 0), (.36, 0), (.37, .015), (.37, .07), (.33, .10), (.28, .12), (.25, .17), (.235, .24), (.225, .86), (.24, .92), (.29, .96), (.31, .98), (.31, 1.05), (.30, 1.06), (0, 1.06)], CO if i % 2 == 0 else TE, 44, 32, x=x, y=y, cap=False), torus("g", .255, .010, "gold", 40, 8, x=x, y=y, z=.165), torus("g", .245, .009, "gold", 40, 8, x=x, y=y, z=.915), torus("g", .22, .006, "brass", 40, 6, x=x, y=y, z=1.062)]
    add(0, join(o, "pedestal_%d" % (i + 1)))
for k in (0, 7, 6, 5):                     # sheeted plinths in the gallery: later levels
    c, t = side(k)
    nn = Vector((c.x, c.y)).normalized()
    p = c + nn * .52
    add(0, lathe("sheeted_%d" % k, [(0, 0), (.30, 0), (.30, .06), (.24, .10), (.22, .95), (.28, 1.0), (.28, 1.06), (0, 1.06)], CR, 28, 32, x=p.x, y=p.y, z=M + .10, cap=False))

# =============================================================== 2  RECEPTION, OFFICE, LIFT, VESTIBULE, BASEMENT
R = Shell("reception")
bd = [(0, 1.05, PN)]
R.room(-3.8, 9.7, 3.8, 14.0, 0, 3.7, "ht_terrazzo", {"N": CO, "E": CR, "W": CR, "S": CR}, WH,
       {"S": [(-3.4, 3.4, 0, 3.7, 0)], "W": [(12.2, 13.2, 0, 2.15, .2, PN), (11.15, 11.85, .06, .74, .2, "ht_duct")], "E": [(11.0, 12.1, 0, 2.15, .25, "chrome_dull")], "N": [(-2.5, 2.5, 1.25, 2.95, .03, "brass")]}, bands=bd)
rp = [(-3.8, 9.7), (3.8, 9.7), (3.8, 14.0), (-3.8, 14.0)]
R.trim(rp, BASEBOARD, PN, True, [(0, .4, 7.2), (1, 1.3, 2.4), (3, .8, 1.8), (3, 2.15, 2.85)])
R.trim(rp, shift(CROWN, 3.7), CR, True, [(0, .4, 7.2)])
R.trim(rp, shift(RAIL, 1.05), PN, True, [(0, .4, 7.2), (1, 1.3, 2.4), (3, .8, 1.8)])
add(2, R.build())
# desk: a bow of walnut and coral with a brass kick
cx, cy, r0, a0, a1 = 0, 13.35, 2.75, 212, 328
da = [math.radians(a0 + (a1 - a0) * i / 40) for i in range(41)]
arcp = lambda r: [(cx + r * math.cos(a), cy + r * math.sin(a)) for a in da]


def arc_slab(name, r_in, r_out, z0, z1, m):
    s_ = Shell(name); I, O = arcp(r_in), arcp(r_out)
    for i in range(40):
        s_.face([(*I[i], z1), (*O[i], z1), (*O[i + 1], z1), (*I[i + 1], z1)], m)
        s_.face([(*O[i], z0), (*O[i + 1], z0), (*O[i + 1], z1), (*O[i], z1)], m, True)
        s_.face([(*I[i + 1], z0), (*I[i], z0), (*I[i], z1), (*I[i + 1], z1)], m, True)
        s_.face([(*I[i + 1], z0), (*O[i + 1], z0), (*O[i], z0), (*I[i], z0)], m)
    for i, fl in ((0, 0), (40, 1)):
        q = [(*I[i], z0), (*O[i], z0), (*O[i], z1), (*I[i], z1)]
        s_.face(q[::-1] if fl else q, m)
    return s_.build(35)


D = [arc_slab("d1", 2.42, 2.72, 0, 1.06, CO), arc_slab("d2", 2.36, 2.90, 1.06, 1.115, PN), arc_slab("d3", 2.05, 2.42, .70, .74, PN), arc_slab("d4", 2.70, 2.745, 0, .12, "brass"), arc_slab("d5", 2.71, 2.74, .96, 1.00, "gold")]
for i in range(1, 40, 1):
    a = da[i]; D.append(cyl("fl", .032, .80, CO, 8, x=cx + 2.715 * math.cos(a), y=cy + 2.715 * math.sin(a), z=.14))
add(2, join(D, "reception_desk"))
# key rack: thirty-six pigeonholes, six keys
K = [box("kr", .07, 1.5, 1.35, PN, .006, 1, x=3.76, y=13.1, z=1.45)]
for i in range(6):
    for j in range(6):
        K.append(box("h", .03, .19, .17, "velvet_dark", 0, x=3.722, y=12.50 + .24 * i, z=1.53 + .21 * j))
        if (i * 7 + j * 3) % 11 < 4:
            K += [cyl("tag", .024, .006, "brass", 14, axis="X", x=3.700, y=12.50 + .24 * i, z=1.59 + .21 * j)]
add(2, join(K, "key_rack"))
F = Shell("office")
F.room(-9.3, 10.9, -4.0, 14.6, 0, 2.8, "ht_carpet_plain", CR, "ht_ceiltile", {"E": [(12.2, 13.2, 0, 2.15, .0), (11.15, 11.85, .06, .74, .0)]})
fp = [(-9.3, 10.9), (-4.0, 10.9), (-4.0, 14.6), (-9.3, 14.6)]
F.trim(fp, BASEBOARD, PN, True, [(1, .25, .95), (1, 1.3, 2.3)])
add(2, F.build())
CAPS = Shell("chute_caps")               # chutes go somewhere, but light does not come back up them
CAPS.face([(1.8, 26.9, M + .75), (1.8, 27.7, M + .75), (1.8, 27.7, M + 1.45), (1.8, 26.9, M + 1.45)][::-1], "velvet_dark")
CAPS.face([(-7.6, 16.1, -3.55), (-6.8, 16.1, -3.55), (-6.8, 16.1, -2.75), (-7.6, 16.1, -2.75)], "velvet_dark")
add(2, CAPS.build())
# lift: the same car exists twice, on two floors
for z, nm in ((0, "lift_lobby"), (-5.0, "lift_base")):
    C = Shell(nm)
    C.room(4.05, 10.72, 5.70, 12.38, z, z + 2.45, "ht_terrazzo_teal", {"N": PN, "S": PN, "E": PN, "W": "chrome_dull"}, "ht_lightpanel", {"W": [(11.0, 12.1, z, z + 2.15, 0)]})
    C.trim([(4.05, 10.72), (5.70, 10.72), (5.70, 12.38), (4.05, 12.38)], shift(RAIL, z + .95), "brass", False)
    add(2, C.build())
Q = Shell("vestibule")
Q.room(-2.8, -12.8, 2.8, -9.9, 0, 3.4, "ht_terrazzo_teal", CR, WH, {"N": [(-2.6, 2.6, 0, 3.4, 0)], "S": [(-2.5, -1.35, .25, 2.9, .15, "brass"), (1.35, 2.5, .25, 2.9, .15, "brass"), (-1.15, 1.15, 0, 2.6, .2, "brass")]})
add(2, Q.build())
rv = [lathe("drum", [(1.12, 2.52), (1.16, 2.52), (1.16, 2.66), (1.12, 2.66)], "brass", 48, 30, y=-13.05, cap=False), cyl("ps", .035, 2.55, "brass", 14, y=-13.05), cyl("lid", 1.16, .03, "brass", 48, y=-13.05, z=2.66)]
for k in range(4):
    a = math.radians(45 + 90 * k); x, y = 1.06 * math.cos(a), 1.06 * math.sin(a)
    for z in (.06, 1.05, 2.44):
        rv.append(sweep("b", [(0, -13.05, z), (x, y - 13.05, z)], .022, "brass", 6))
    rv.append(sweep("b", [(x, y - 13.05, .04), (x, y - 13.05, 2.46)], .024, "brass", 6))
add(2, join(rv, "revolving_door"))
B = Shell("farm")
B.room(-9.2, 7.4, 3.8, 15.6, -5.0, -1.75, "ht_concrete", "ht_concrete", "ht_concrete", {"E": [(11.0, 12.1, -5.0, -2.85, .25, "chrome_dull")], "N": [(-7.6, -6.8, -3.55, -2.75, .5, "ht_duct")]}, bands=[(-5.0, -3.85, "ht_machine_green"), (-3.85, -3.80, "iron")])
add(2, B.build())
pp = []
for x, r_, m in ((-8.7, .09, "copper"), (-8.42, .06, "ht_machine_green"), (-8.2, .05, "ht_pipe_red")):
    pp.append(sweep("pipe", [(x, 15.5, -2.1), (x, 8.2, -2.1), (x + .35, 7.75, -2.1), (3.6, 7.75 + (x + 8.7), -2.1)], r_, m, 12))
    pp += [torus("fl", r_ + .015, .016, m, 16, 6, x=x, y=y, z=-2.1, axis="Y") for y in (9.5, 11.5, 13.5)]
for x in (-6, -2, 2):
    pp += [box("bm", .16, 8.2, .22, "iron", .01, 1, x=x, y=11.5, z=-1.99)]
add(2, join(pp, "farm_pipes"))

# =============================================================== 1  GUEST FLOOR AND ROOM ONE
U = Shell("corridor")
DW, DZ = .56, M + 2.16
doorsW = [(y - DW, y + DW, M, DZ, .22, PN) for y in (13.6, 18.8, 24.0)]
U.room(-1.3, 9.5, 1.3, 29.5, M, 7.2, "ht_carpet", "ht_wallpaper", WH, {"S": [(-1.3, 1.3, M, 7.2, 0)], "W": doorsW, "E": doorsW + [(26.9, 27.7, M + .75, M + 1.45, .5, "ht_duct")], "N": [(-.75, .75, M + .75, M + 2.2, .2, PN)]}, bands=[(M, M + .95, PN)])
cp = [(-1.3, 9.5), (1.3, 9.5), (1.3, 29.5), (-1.3, 29.5)]
ge = [(1, y - DW - 9.5, y + DW - 9.5) for y in (13.6, 18.8, 24.0)]
gw = [(3, 29.5 - y - DW, 29.5 - y + DW) for y in (13.6, 18.8, 24.0)]
U.trim(cp, shift(BASEBOARD, M), PN, True, [(0, 0, 2.6)] + ge + gw)
U.trim(cp, shift(RAIL, M + .95), PN, True, [(0, 0, 2.6)] + ge + gw)
U.trim(cp, shift(CROWN, 7.2), CR, True, [(0, 0, 2.6)])
add(1, U.build())
cs = []
for x, y in [(sx * 1.3, y) for sx in (-1, 1) for y in (13.6, 18.8, 24.0)]:
    s_ = 1 if x < 0 else -1
    for yy in (y - DW - .05, y + DW + .05):
        cs.append(box("jc", .035, .10, 2.26, PN, .006, 2, x=x + s_ * .015, y=yy, z=M))
    cs.append(box("jh", .045, 2 * DW + .30, .12, PN, .006, 2, x=x + s_ * .02, y=y, z=DZ + .05))
add(1, join(cs, "corridor_casings"))
RM = Shell("room1")                        # a box with one red wall, one green wall and a square light
X0, X1, Y0, Y1, ZT = -7.4, -1.52, 11.0, 16.6, 7.35
RM.room(X0, Y0, X1, Y1, M, ZT, "ht_boxwhite", {"S": "ht_red", "N": "ht_green", "E": "ht_boxwhite", "W": "ht_boxwhite"}, "ht_boxwhite", {"E": [(13.6 - DW, 13.6 + DW, M, DZ, 0)], "ceil": [[(-5.1, 13.15), (-3.8, 13.15), (-3.8, 14.45), (-5.1, 14.45)]]})
RM.poly([(-5.1, 13.15), (-3.8, 13.15), (-3.8, 14.45), (-5.1, 14.45)], ZT + .02, "ht_boxlight", False)
add(1, RM.build())
tb = box("room1_wardrobe", 1.35, 1.30, 2.10, "ht_boxwhite", .012, 2); move(tb, rz=17); move(tb, -5.95, 12.55, M); add(1, tb)
sb = box("room1_bed", 1.45, 2.15, .52, "ht_boxwhite", .015, 2); move(sb, rz=-17); move(sb, -3.75, 15.05, M); add(1, sb)

# =============================================================== 3  LOUNGE AND WASHROOM
W = Shell("lounge")
W.room(9.9, -5.5, 21.5, 5.5, 0, 3.3, "ht_carpet_lounge", {"N": TE, "S": "ht_plum", "E": "ht_plum", "W": CO}, WH,
       {"W": [(-2.2, 2.2, 0, 3.3, 0)], "E": [(-4.6, -1.9, .45, 2.8, .25, PN), (-1.35, 1.35, .45, 2.8, .25, PN), (1.9, 4.6, .45, 2.8, .25, PN)], "S": [(13.2, 14.2, 0, 2.15, .3, PN)]})
lp = [(9.9, -5.5), (21.5, -5.5), (21.5, 5.5), (9.9, 5.5)]
W.trim(lp, BASEBOARD, PN, True, [(0, 3.3, 4.3), (3, 3.3, 7.7)])
W.trim(lp, shift([(0, -.34), (.02, -.34), (.02, -.20), (.24, -.16), (.26, -.12), (.26, -.10), (.02, -.10), (0, -.10)], 3.3), CR, True, [(3, 3.3, 7.7)])
add(3, W.build())
b_ = [box("bar", 6.4, .55, 1.06, PN, .01, 2, x=15.6, y=3.35), box("bt", 6.7, .74, .06, "marble_bar", .012, 2, x=15.6, y=3.32, z=1.06), box("bk", 6.4, .04, .10, "brass", .006, 1, x=15.6, y=3.05, z=.02), sweep("fr", [(12.6, 2.92, .22), (18.6, 2.92, .22)], .022, "brass", 10)]
for i in range(9):
    b_.append(rect_loft("pn", .56, .62, [(.012, 0), (.012, .008), (0, .010), (-.02, .002), (-.05, .002), (-.07, .012)], PN)); move(b_[-1], rx=90); move(b_[-1], 12.9 + .675 * i, 3.075, .60)
b_ += [box("sh", 6.0, .30, .035, PN, .004, 1, x=15.6, y=5.33, z=z) for z in (.95, 1.42, 1.86, 2.30)] + [box("sc", 6.1, .36, .95, PN, .008, 1, x=15.6, y=5.30)] + [box("su", .05, .32, 2.4, PN, .004, 1, x=15.6 + s_ * 3.02, y=5.33) for s_ in (-1, 1)]
b_ += [box("neon", 5.9, .02, .03, "ht_neon_pink", x=15.6, y=5.47, z=z) for z in (1.39, 1.83, 2.27)]
add(3, join(b_, "bar"))


def sofa(name, w, x, y, rz, m):
    o = [box("s", w, .86, .24, m, .06, 4, z=.16), box("b", w, .24, .62, m, .09, 4, y=.34, z=.24)] + [box("a", .20, .86, .46, m, .08, 4, x=s_ * (w / 2 - .06), z=.16) for s_ in (-1, 1)]
    k = 2 if w > 1.4 else 1
    o += [box("c", (w - .34) / k, .62, .16, m, .06, 4, x=(i - (k - 1) / 2) * (w - .34) / k, y=-.08, z=.38) for i in range(k)] + [cyl("f", .025, .16, "brass", 10, x=sx * (w / 2 - .14), y=sy * .34) for sx in (-1, 1) for sy in (-1, 1)]
    return move(join(o, name), x, y, 0, rz=rz)


add(3, sofa("sofa_a", 2.1, 16.6, -3.3, 180, "ht_velvet_mustard"), sofa("sofa_b", 1.05, 14.5, -1.7, 90, "ht_velvet_coral"), sofa("sofa_c", 1.05, 18.7, -1.7, -90, "ht_velvet_coral"))
tb_ = [lathe("t", [(0, .36), (.62, .36), (.64, .375), (.64, .395), (.62, .41), (0, .41)], "marble_bar", 48, 35, x=16.6, y=-1.6, cap=False), lathe("st", [(.34, 0), (.34, .02), (.10, .05), (.06, .12), (.06, .30), (.14, .36)], "brass", 32, 40, x=16.6, y=-1.6, cap=False)]
add(3, join(tb_, "coffee_table"))
Z = Shell("washroom")
Z.room(11.4, -10.6, 17.2, -5.8, 0, 2.7, "ht_tilefloor", "ht_tile", WH, {"N": [(13.2, 14.2, 0, 2.15, 0)], "S": [(12.0, 16.4, 1.10, 2.28, .02, "brass")]})
add(3, Z.build())
wc = [box("cn", 4.6, .56, .14, "marble_bar", .012, 2, x=14.2, y=-10.32, z=.76), box("cb", 4.4, .46, .64, PN, .008, 1, x=14.2, y=-10.36, z=.12)]
for x in (12.9, 14.2, 15.5):
    wc += [lathe("bs", [(.17, .012), (.20, .016), (.21, .008), (.205, 0)], "ht_porcelain", 32, 60, x=x, y=-10.28, z=.90, cap=False), lathe("bi", [(.172, .012), (.15, -.04), (.09, -.085), (.02, -.095), (0, -.095)], "ht_porcelain", 32, 60, x=x, y=-10.28, z=.905, cap=False)]
    wc += [sweep("tp", bez((x, -10.52, .90), (x, -10.52, 1.14), (x, -10.38, 1.16), (x, -10.34, 1.06), 10), .012, "chrome", 10)] + [cyl("k", .018, .035, "chrome", 12, .004, x=x + s_ * .09, y=-10.52, z=.90) for s_ in (-1, 1)]
add(3, join(wc, "washstand"))
st_ = [box("pt", .035, 1.5, 1.9, "ht_coral", .004, 1, x=x, y=-6.6, z=.15) for x in (14.75, 15.95)] + [box("pf", .22, .035, 1.9, "ht_coral", .004, 1, x=x, y=-7.36, z=.15) for x in (14.85, 15.95, 17.05)]
add(3, join(st_, "stalls"))
for i, x in enumerate((15.35, 16.56)):
    t = [lathe("bw", [(.10, 0), (.13, .02), (.12, .10), (.13, .20), (.19, .33), (.21, .39), (.17, .40), (.15, .34), (.08, .22), (0, .20)], "ht_porcelain", 28, 60, cap=False)]
    move(t[0], s=(1, 1.25, 1))
    t += [torus("se", .175, .022, "ht_porcelain", 32, 8, z=.41), box("tk", .42, .19, .36, "ht_porcelain", .03, 3, y=.33, z=.40), box("tl", .45, .21, .035, "ht_porcelain", .012, 2, y=.33, z=.76)]
    move(t[1], s=(1, 1.25, 1))
    add(3, move(join(t, "toilet_%d" % i), x, -6.22, 0))

import hotel_furniture
hotel_furniture.build(add)

# =============================================================== materials for the bake: average colours of the real textures
import numpy as np


def srgb(r, g, b):
    return [((c / 255) / 12.92 if c / 255 <= .04045 else ((c / 255 + .055) / 1.055) ** 2.4) for c in (r, g, b)]


AVG = {"ht_coral": (224, 128, 106), "ht_teal": (44, 122, 122), "ht_cream": (238, 224, 198), "ht_white": (242, 238, 230), "walnut": (98, 58, 36), "ht_terrazzo": (216, 200, 178), "ht_terrazzo_teal": (52, 104, 104), "brass_floor": (180, 140, 80),
       "ht_carpet": (62, 52, 88), "ht_wallpaper": (222, 194, 154), "ht_carpet_plain": (92, 96, 104), "ht_ceiltile": (226, 224, 216), "ht_duct": (130, 134, 138), "chrome_dull": (150, 152, 158), "ht_concrete": (124, 122, 118), "ht_machine_green": (112, 146, 128),
       "ht_pipe_red": (170, 50, 40), "ht_boxwhite": (232, 228, 214), "ht_red": (196, 30, 24), "ht_green": (44, 158, 52), "ht_plum": (88, 48, 92), "ht_carpet_lounge": (70, 44, 74), "marble_bar": (200, 190, 184), "ht_velvet_mustard": (208, 152, 44), "ht_velvet_coral": (214, 98, 84),
       "ht_tile": (190, 226, 218), "ht_tilefloor": (170, 190, 186), "ht_porcelain": (240, 240, 236), "ht_pool": (24, 70, 78), "gold": (220, 180, 80), "brass": (180, 130, 70), "iron": (40, 40, 44), "copper": (190, 110, 76), "velvet_dark": (30, 20, 24), "chrome": (200, 204, 210)}
AVG.update({"ht_leaf": (58, 120, 64), "ht_soil": (54, 40, 32), "beige": (214, 205, 180), "beige_dark": (170, 160, 138), "rubber": (30, 30, 34), "ht_cork": (176, 128, 84), "ht_crt_off": (30, 36, 40), "prim_red": (208, 44, 38), "prim_yellow": (240, 196, 44), "prim_blue": (44, 88, 210), "glow_tri": (60, 200, 170), "screen_green": (20, 60, 36), "ht_sign_vend": (240, 200, 180), "ht_sign_floors": (40, 36, 40)})
EMIT = {"ht_shade": ((1.0, .82, .58), 3.2), "ht_neon_teal": ((.20, .95, .90), 7.0), "ht_neon_amber": ((1.0, .62, .18), 6.0), "ht_skylight": ((1.0, .955, .87), 9.0), "ht_boxlight": ((1.0, .86, .62), 13.0), "ht_lightpanel": ((1.0, .95, .86), 2.2), "ht_neon_pink": ((1.0, .22, .55), 9.0)}
for m in bpy.data.materials:
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Specular IOR Level"].default_value = 0
    b.inputs["Roughness"].default_value = 1
    if m.name in EMIT:
        b.inputs["Base Color"].default_value = (.8, .8, .8, 1)
        b.inputs["Emission Color"].default_value = (*EMIT[m.name][0], 1); b.inputs["Emission Strength"].default_value = EMIT[m.name][1]
    elif m.name in AVG:
        c = (*srgb(*AVG[m.name]), 1)
        b.inputs["Base Color"].default_value = c; m.diffuse_color = c

# =============================================================== weld each group into one mesh with a second UV set for light
for g, objs in GROUPS.items():
    o = join(objs, "hotel_%d" % g)
    me = o.data
    uv2 = me.uv_layers.new(name="Light")
    me.uv_layers.active = uv2
    activate(o)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.0016, area_weight=0, correct_aspect=False, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0016, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    me.uv_layers.active = me.uv_layers["UVMap"]
    a3 = sum(p.area for p in me.polygons)
    ld = me.uv_layers["Light"].data
    au = 0
    for p in me.polygons:
        q = [ld[i].uv for i in p.loop_indices]
        au += abs(sum(q[i].x * q[(i + 1) % len(q)].y - q[(i + 1) % len(q)].x * q[i].y for i in range(len(q)))) / 2
    print("[sd] group %d: %.0f m2, atlas use %.0f%%, %.0f texels/m at 2048" % (g, a3, au * 100, math.sqrt(au * 2048 * 2048 / a3)))
glass_rail.name = "hotel_glass"
real = [bpy.data.objects["hotel_%d" % g] for g in GROUPS] + [glass_rail]
# closed doors, only so the bake does not see daylight through them
BL = Shell("block")
for x in (-1.42, 1.42):
    for y in (13.6, 18.8, 24.0):
        BL.face([(x, y - DW, M), (x, y + DW, M), (x, y + DW, DZ), (x, y - DW, DZ)], PN)
for q in ([(3.95, 11.0, 0), (3.95, 12.1, 0), (3.95, 12.1, 2.15), (3.95, 11.0, 2.15)], [(3.95, 11.0, -5), (3.95, 12.1, -5), (3.95, 12.1, -2.85), (3.95, 11.0, -2.85)], [(-3.9, 12.2, 0), (-3.9, 13.2, 0), (-3.9, 13.2, 2.15), (-3.9, 12.2, 2.15)], [(-3.9, 11.15, .06), (-3.9, 11.85, .06), (-3.9, 11.85, .74), (-3.9, 11.15, .74)]):
    BL.face(q, "chrome_dull")
BL.face([(13.2, -5.65, 0), (14.2, -5.65, 0), (14.2, -5.65, 2.15), (13.2, -5.65, 2.15)], PN)
for q in ([(-2.5, 14.02, 1.25), (2.5, 14.02, 1.25), (2.5, 14.02, 2.95), (-2.5, 14.02, 2.95)], [(12.0, -10.62, 1.10), (16.4, -10.62, 1.10), (16.4, -10.62, 2.28), (12.0, -10.62, 2.28)]):
    BL.face(q, "ht_white")
bl = BL.build()
glass_rail.hide_render = True
export("hotel", real)
