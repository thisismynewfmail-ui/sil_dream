"""The Grandfather. 4.4 m, orange oak and gilt, scalloped window, arched dial, broken pediment.
Every moving part is its own object with its origin on its pivot."""
from sdlib import *
reset()
OAK, GILT, GOLD, BRASS, STEEL = "oak_gold", "gilt", "gold", "brass", "steel_blue"
P = []

# --- plinth and base
P.append(rect_loft("foot", .92, .60, [(.05, 0), (.05, .10), (.045, .112)] + [(.045 - a, .112 + b) for a, b in ogee(.045, .05)] + [(0, .165)], OAK))
P.append(box("base", .88, .56, .70, OAK, .006, 1, z=.16))
for sx in (-1, 1):   # two fielded panels, as in the reference
    cx = sx * .212
    fr = [(cx - .185, .215), (cx + .185, .215), (cx + .185, .815), (cx - .185, .815)]
    ho = [(cx - .135, .265), (cx + .135, .265), (cx + .135, .765), (cx - .135, .765)]
    P.append(plate("frame", [fr, ho], .035, OAK, .006, 2, y=-.285))
    P.append(rect_loft("field", .22, .45, [(0, 0), (0, .004), (-.035, .020)], OAK))
    move(P[-1], rx=90); move(P[-1], cx, -.281, .515)
P.append(rect_loft("basecap", .88, .56, [(0, 0), (.02, .012), (.04, .03), (.045, .05), (.035, .066), (.012, .078), (-.03, .10), (-.045, .115)], OAK, z=.855))

# --- trunk: a real box, because you can see into it
Z0, Z1, TW, TD, T = .96, 2.86, .80, .48, .03
P += [box("sideL", T, TD, Z1 - Z0, OAK, .004, 1, x=-TW / 2 + T / 2, z=Z0), box("sideR", T, TD, Z1 - Z0, OAK, .004, 1, x=TW / 2 - T / 2, z=Z0),
      box("back", TW - 2 * T, .02, Z1 - Z0, "velvet_dark", y=TD / 2 - .012, z=Z0), box("floor", TW - 2 * T, TD - .03, .02, "velvet_dark", z=Z0 - .005), box("backo", TW, .02, Z1 - Z0, OAK, .004, 1, y=TD / 2 + .006, z=Z0)]
for sx in (-1, 1):   # quarter columns on the trunk corners
    P.append(lathe("qc", [(.030, 0), (.036, .01), (.036, .05), (.026, .07), (.024, .10), (.022, 1.70), (.026, 1.73), (.036, 1.75), (.036, 1.79), (.030, 1.80)], GOLD, 16, 40, x=sx * (TW / 2 - .012), y=-TD / 2 + .006, z=Z0 + .05))
P.append(rect_loft("neck", TW, TD, [(0, 0), (.01, .01), (.035, .04), (.06, .055), (.065, .08), (.05, .095)], OAK, z=2.84))

# --- hood
HW, HD, HZ, HH = .94, .58, 2.93, .88
P += [box("hoodL", .045, HD, HH, OAK, .005, 1, x=-HW / 2 + .022, z=HZ), box("hoodR", .045, HD, HH, OAK, .005, 1, x=HW / 2 - .022, z=HZ), box("hoodB", HW - .08, .02, HH, OAK, y=HD / 2 - .01, z=HZ),
      box("hoodF", HW, HD, .035, OAK, .005, 1, z=HZ)]
r, cz = .315, 3.44     # arched opening
hole = [(-r, 3.05), (r, 3.05), (r, cz)] + [(r * math.cos(t), cz + r * .92 * math.sin(t)) for t in [math.pi * i / 24 for i in range(1, 24)]] + [(-r, cz)]
P.append(plate("hoodface", [[(-HW / 2 + .04, HZ + .03), (HW / 2 - .04, HZ + .03), (HW / 2 - .04, HZ + HH), (-HW / 2 + .04, HZ + HH)], hole], .035, OAK, .006, 2, y=-HD / 2 + .02))
g = [(p[0] * 1.0, p[1]) for p in hole]
P.append(sweep("bezel", [(a, -HD / 2 - .002, b) for a, b in g], .010, GOLD, 8, closed=True))
for sx in (-1, 1):   # turned hood columns with brass capitals
    x = sx * (HW / 2 - .018)
    P.append(lathe("hc", [(.026, 0), (.034, .012), (.034, .035), (.022, .05), (.021, .06), (.024, .20), (.022, .50), (.018, .70), (.022, .715), (.034, .735), (.034, .77), (.026, .78)], OAK, 18, 40, x=x, y=-HD / 2 - .012, z=HZ + .04))
    for z in (HZ + .045, HZ + .765):
        P.append(torus("ring", .030, .007, GOLD, 20, 8, x=x, y=-HD / 2 - .012, z=z))
C = [(0, 0), (.012, .015), (.018, .05), (.05, .075), (.055, .115), (.062, .125), (.095, .155), (.10, .195), (.108, .205), (.14, .235), (.145, .275), (.135, .29), (.02, .305)]
P.append(rect_loft("cornice", HW, HD, C, OAK, z=HZ + HH - .02))

# --- broken-arch pediment with a ball sitting in the bite
top = HZ + HH + .285
n, R1, R0 = 28, .44, .115
o = [(-.50, top), (.50, top), (.50, top + .035)] + [(R1 * math.cos(t) * 1.0, top + .035 + .27 * math.sin(t)) for t in [math.pi * i / n for i in range(0, 10)]]
o += [(.17, top + .285)] + [(R0 * math.cos(t), top + .285 + R0 * math.sin(t)) for t in [-.25 - (math.pi - .5) * i / 14 for i in range(15)]] + [(-.17, top + .285)]
o += [(R1 * math.cos(t), top + .035 + .27 * math.sin(t)) for t in [math.pi * i / n for i in range(19, n + 1)]] + [(-.50, top + .035)]
P.append(plate("pediment", [o], .09, OAK, .008, 2, y=-HD / 2 + .02))
for sx in (-1, 1):
    P.append(torus("rosette", .034, .010, GOLD, 20, 8, x=sx * .185, y=-HD / 2 - .03, z=top + .235, axis="Y"))
    P.append(ball("rb", .018, GOLD, 14, 8, sx * .185, -HD / 2 - .032, top + .235))
P.append(lathe("finial", [(0, 0), (.05, 0), (.052, .012), (.026, .03), (.02, .05), (.028, .06), (.030, .066), (.060, .09), (.078, .13), (.078, .16), (.060, .195), (.030, .22), (.014, .235), (.010, .27), (0, .285)], GOLD, 24, 40, y=-HD / 2 + .02, z=top + .155))
join([shade(p, 40) for p in P], "clock_case")

# --- door: gilt, scalloped window like the reference, hinged on its left edge
def scallop():
    w, zt, zb = .205, 2.60, 1.12
    a = lambda cx, cz, r, t0, t1, k=8: [(cx + r * math.cos(math.radians(t0 + (t1 - t0) * i / k)), cz + r * math.sin(math.radians(t0 + (t1 - t0) * i / k))) for i in range(k + 1)]
    right = [(w, zt - .10)] + a(w - .035, zt - .065, .035, -30, 120, 6) + a(w - .105, zt - .035, .045, -20, 175, 8) + a(0, zt + .0, .082, 10, 90, 8)
    topc = right + [(-x, z) for x, z in reversed(right[:-1])]
    rb = [(w, zb + .10)] + a(w - .035, zb + .065, .035, 30, -120, 6) + a(w - .105, zb + .035, .045, 20, -175, 8) + [(.070, zb - .02), (.035, zb - .045), (0, zb - .10)]
    bot = [(-x, z) for x, z in rb[:-1]] + list(reversed(rb))
    return [p for p in topc] + bot
win = scallop()
dw, dz0, dz1 = .355, 1.00, 2.81
D = [plate("dr", [[(-dw, dz0), (dw, dz0), (dw, dz1), (-dw, dz1)], win], .038, GILT, 0, 0, y=-TD / 2 - .012)]
D.append(sweep("trim", [(x, -TD / 2 - .034, z) for x, z in win], .006, GOLD, 6, closed=True))
rim = [(-dw + .035, dz0 + .035), (dw - .035, dz0 + .035), (dw - .035, dz1 - .035), (-dw + .035, dz1 - .035)]
D.append(sweep("bead", [(x, -TD / 2 - .032, z) for x, z in rim], .007, GOLD, 6, closed=True))
D += [cyl("lock", .016, .012, GOLD, 16, .003, axis="Y", x=dw - .055, y=-TD / 2 - .028, z=1.90)]
for z in (1.18, 1.90, 2.62):
    D.append(cyl("hinge", .010, .07, BRASS, 10, .002, x=-dw - .006, y=-TD / 2 - .022, z=z - .035))
door = join(D, "clock_door")
gl = plate("clock_door_glass", [[(-.235, 1.0 + .01), (.235, 1.01), (.235, 2.72), (-.235, 2.72)]], .004, "glass_clear", y=-TD / 2 + .004)
pivot(door, -dw - .006, -TD / 2 - .022, 0)
pivot(gl, -dw - .006, -TD / 2 - .022, 0)
gl.parent = door
gl.location = (0, 0, 0)

# --- dial: gilt arch, enamel chapter disc (UV mapped to the drawn dial), sun boss
r2 = r + .012
arc = [(-r2, 3.04), (r2, 3.04), (r2, cz)] + [(r2 * math.cos(t), cz + r2 * .93 * math.sin(t)) for t in [math.pi * i / 24 for i in range(1, 24)]] + [(-r2, cz)]
DL = [plate("dp", [arc], .012, GILT, .002, 1, y=-HD / 2 + .055)]
CZ, CR, FY = 3.36, .268, -HD / 2 + .046
bm = bmesh.new(); uv = bm.loops.layers.uv.verify()
c = bm.verts.new((0, FY - .010, CZ)); ring = [bm.verts.new((CR * math.cos(TAU * i / 64), FY - .004, CZ + CR * math.sin(TAU * i / 64))) for i in range(64)]
for i in range(64):
    f = bm.faces.new((c, ring[(i + 1) % 64], ring[i]))
    for l in f.loops:
        l[uv].uv = (.5 + l.vert.co.x / CR / 2, .5 + (l.vert.co.z - CZ) / CR / 2)
en = new("enamel", bm, "dial_grandfather", 60)
bm = bmesh.new(); bm.from_mesh(en.data)
for f in bm.faces:
    if f.normal.y > 0: f.normal_flip()
bm.to_mesh(en.data); bm.free()
DL += [en, torus("chapter", CR + .006, .012, GOLD, 64, 10, y=FY - .006, z=CZ, axis="Y")]
DL += [ball("sunb", .040, GOLD, 20, 12, 0, FY - .006, 3.685)]
for k in range(12):   # little sun-rays round the boss
    a = TAU * k / 12
    DL.append(move(cyl("ray", .009, .034, GOLD, 6, r2=.001), 0, FY - .006, 3.685, ry=90 - math.degrees(a)))
    move(DL[-1], .044 * math.cos(a), 0, .044 * math.sin(a))
for sx in (-1, 1):
    for z in (3.10, 3.60):
        DL.append(torus("sp", .026, .007, GOLD, 16, 6, x=sx * .245, y=FY - .004, z=z, axis="Y"))
        DL.append(ball("spb", .012, GOLD, 10, 6, sx * .245, FY - .006, z))
DL += [cyl("arbor", .012, .035, GOLD, 14, .002, axis="Y", x=0, y=FY - .004, z=CZ)]
join(DL, "clock_dial")
# winding square: where the key goes
wk = join([cyl("ws", .020, .012, BRASS, 18, .003, axis="Y", x=0, y=FY - .008, z=CZ - .115), box("sq", .014, .02, .014, STEEL, .001, 1, y=FY - .022, z=CZ - .115, base=False)], "clock_winder")
pivot(wk, 0, FY - .02, CZ - .115)


def hand(name, pts, y, m=STEEL):
    o = plate(name, [pts + [(-x, z) for x, z in reversed(pts) if abs(x) > 1e-6]], .004, m, .001, 1, y=y)
    move(o, 0, 0, CZ)
    return pivot(o, 0, y, CZ)


hand("hand_hour", [(0, -.045), (.012, -.03), (.007, 0), (.006, .06), (.022, .082), (.030, .105), (.020, .125), (.007, .134), (.006, .15), (0, .175)], FY - .020)
hand("hand_min", [(0, -.05), (.010, -.035), (.006, 0), (.005, .13), (.016, .150), (.018, .165), (.006, .182), (.004, .21), (0, .243)], FY - .026)
hand("hand_sec", [(0, -.06), (.008, -.055), (.008, -.035), (.002, -.02), (.0015, .10), (0, .236)], FY - .031, "red_lacquer")

# --- what the thieves took, and what they left
pz = 2.78
rod = [cyl("rod", .007, 1.34, BRASS, 10, z=pz - 1.34), box("susp", .03, .004, .06, STEEL, z=pz - .03)]
bob = lathe("bob", [(0, -.030), (.05, -.029), (.10, -.022), (.138, -.010), (.146, 0), (.138, .010), (.10, .022), (.05, .029), (0, .030)], GOLD, 48, 60, axis="Y", x=0, y=0, z=0)
move(bob, 0, 0, pz - 1.36)
pend = join(rod + [bob, torus("bobring", .095, .005, BRASS, 40, 8, y=-.026, z=pz - 1.36, axis="Y"), cyl("nut", .016, .03, BRASS, 6, z=pz - 1.55), cyl("tail", .004, .10, BRASS, 8, z=pz - 1.56)], "clock_pendulum")
pivot(pend, 0, 0, pz); pend.location = (0, .03, pz)
for sx, nm, dz in ((-1, "clock_weight_l", 0), (1, "clock_weight_r", .22)):
    w = join([cyl("w", .042, .34, BRASS, 28, .006, z=0), cyl("h", .006, .05, STEEL, 8, z=.34), torus("e", .012, .003, STEEL, 12, 6, z=.40, axis="Y"), cyl("ch", .0035, .9, STEEL, 6, z=.41)], nm)
    w.location = (sx * .12, .10, 1.55 + dz)
export("clock")
