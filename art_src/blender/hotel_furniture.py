"""Furniture that never moves, so it can be baked with the building. Each function returns finished objects."""
from sdlib import *
import random
M = 4.6
FONT = lambda n: os.path.join(ROOT, "assets", "fonts", n + ".ttf")


def at(o, x, y, z=0, rz=0): return move(o, x, y, z, rz=rz)


def sconce(x, y, z, rz):
    p = [lathe("bp", [(0, 0), (.05, 0), (.055, .006), (.045, .014), (0, .016)], "brass", 24, 40, axis="Y", cap=False), sweep("ar", bez((0, 0, 0), (0, -.06, -.02), (0, -.09, 0), (0, -.09, .03), 8), .008, "brass", 8),
         lathe("sh", [(.028, .03), (.045, .04), (.060, .09), (.085, .19), (.082, .19), (.056, .092), (.040, .045), (0, .04)], "ht_shade", 28, 60, y=-.09, cap=False)]
    return at(join(p, "sconce"), x, y, z, rz)


def pendant(x, y, z, top):
    return at(join([cyl("st", .006, top - z - .12, "brass", 8, z=.12), lathe("cp", [(0, .10), (.03, .10), (.035, .12), (.012, .15), (0, .15)], "brass", 20, 40, cap=False), ball("gl", .105, "ht_shade", 28, 16)], "pendant"), x, y, z)


def topiary(kind, x, y, h=1.0):
    p = [rect_loft("bx", .56, .56, [(0, 0), (0, .02), (.015, .03), (.015, .50), (.03, .52), (.03, .56), (0, .57), (-.03, .57), (-.03, .50)], "ht_teal", cap=(True, False)), box("so", .50, .50, .02, "ht_soil", z=.49), cyl("tk", .022, .5, "walnut", 10, z=.5)]
    G = "ht_leaf"
    if kind == "sphere": p += [ball("s", .30 * h, G, 28, 18, z=1.05 + .20 * h)]
    elif kind == "cone": p += [lathe("c", [(0, .62), (.30, .62), (.31, .64), (.01, .62 + 1.15 * h), (0, .63 + 1.15 * h)], G, 32, 30, cap=False)]
    elif kind == "torus": p += [torus("t", .24, .095, G, 32, 14, z=1.26, axis="Y")]
    elif kind == "cube": p += [box("c", .46, .46, .46, G, .02, 2, z=.86)]
    return at(join(p, "topiary"), x, y, 0, 20)


def stool(x, y):
    return at(join([lathe("b", [(0, 0), (.20, 0), (.21, .012), (.20, .026), (.06, .045), (.030, .06), (.026, .62), (.05, .66), (0, .66)], "chrome", 28, 40, cap=False), torus("f", .16, .012, "chrome", 32, 8, z=.26), lathe("s", [(0, .66), (.17, .66), (.195, .68), (.20, .71), (.185, .745), (.12, .76), (0, .762)], "ht_velvet_coral", 32, 60, cap=False)], "stool"), x, y)


def vending():
    p = [box("bd", .98, .80, 1.92, "ht_teal", .03, 3, z=.04), box("ft", .90, .72, .05, "iron"), box("wn", .56, .02, 1.12, "velvet_dark", y=-.395, x=-.13, z=.62), box("sg", .86, .015, .20, "ht_sign_vend", .004, 1, y=-.402, z=1.74), box("sl", .58, .02, .20, "iron", .004, 1, y=-.40, x=-.13, z=.22), box("pn", .20, .015, .52, "chrome_dull", .004, 1, y=-.404, x=.32, z=1.02), cyl("cs", .022, .012, "brass", 16, axis="Y", y=-.408, x=.32, z=1.46), box("sc", .15, .008, .07, "screen_green", 0, y=-.408, x=.32, z=1.62)]
    for i in range(3):
        for j in range(4):
            p.append(cyl("bt", .018, .010, ["prim_red", "prim_yellow", "prim_blue"][i], 14, .003, axis="Y", x=.265 + .055 * i, y=-.412, z=1.10 + .085 * j))
    for j in range(4):
        p.append(box("sh", .54, .30, .012, "chrome_dull", y=-.24, x=-.13, z=.66 + .27 * j))
        for i in range(4):
            k = (i + j) % 3
            q = (-.33 + .135 * i, -.30, .672 + .27 * j)
            p.append(cyl("a", .032, .11, ["ht_cream", "brass", "glow_tri"][k], 14, .006, x=q[0], y=q[1], z=q[2]) if k else box("a", .065, .05, .12, "ht_coral", .008, 1, x=q[0], y=q[1], z=q[2]))
    return join(p, "vending")


def jukebox():
    out = [(-.46, 0), (.46, 0), (.46, .92)] + [(.46 * math.cos(math.radians(a)), .92 + .56 * math.sin(math.radians(a))) for a in range(10, 180, 10)] + [(-.46, .92)]
    p = [plate("b", [out], .56, "walnut", .02, 3)]
    for r, m in ((.40, "ht_neon_pink"), (.345, "ht_neon_teal"), (.29, "ht_neon_amber")):
        p.append(sweep("n", [(-r, -.300, .10), (-r, -.300, .92)] + [(r * math.cos(math.radians(a)), -.300, .92 + r * 1.2 * math.sin(math.radians(a))) for a in range(170, 0, -10)] + [(r, -.300, .92), (r, -.300, .10)], .017, m, 8))
    p += [box("gr", .44, .02, .52, "brass", .01, 2, y=-.29, z=.12), box("ds", .46, .03, .20, "velvet_dark", .004, 1, y=-.288, z=.98)] + [box("sl", .43, .012, .012, "iron", y=-.302, z=.16 + .055 * i) for i in range(9)]
    p += [box("kb", .50, .14, .05, "chrome", .012, 2, y=-.33, z=.78)] + [box("k", .030, .030, .018, "ht_cream", .004, 1, x=-.18 + .072 * i, y=-.36 + .05 * j, z=.828) for i in range(6) for j in range(2)]
    p += [torus("rc", .13, .003, "chrome", 40, 6, y=-.306, z=1.18, axis="Y"), cyl("rd", .128, .004, "iron", 40, axis="Y", y=-.300, z=1.18), cyl("lb", .045, .003, "prim_red", 24, axis="Y", y=-.304, z=1.18)]
    return join(p, "jukebox")


def desk(w=1.5, d=.70):
    p = [box("t", w, d, .035, "walnut", .006, 2, z=.72)] + [box("pd", .40, d - .08, .70, "walnut", .006, 1, x=s * (w / 2 - .23), z=.02) for s in (-1, 1)] + [box("md", w - .9, .02, .40, "walnut", y=d / 2 - .08, z=.30)]
    for s in (-1, 1):
        for i in range(3): p += [box("dr", .36, .016, .20, "walnut", .005, 1, x=s * (w / 2 - .23), y=-d / 2 + .032, z=.05 + .222 * i), box("h", .09, .018, .010, "brass", .003, 1, x=s * (w / 2 - .23), y=-d / 2 + .018, z=.145 + .222 * i)]
    return join(p, "desk")


def cabinet(n=4):
    p = [box("c", .46, .60, .34 * n + .04, "ht_machine_green", .008, 2)]
    for i in range(n): p += [box("d", .42, .012, .31, "ht_machine_green", .006, 1, y=-.303, z=.03 + .34 * i), box("h", .12, .02, .018, "chrome", .004, 1, y=-.318, z=.20 + .34 * i), box("l", .08, .006, .04, "ht_cream", y=-.312, z=.25 + .34 * i)]
    return join(p, "cabinet")


def rack(seed, w=1.30):
    """A shelf of beige machines, each drawing some part of the hotel."""
    r = random.Random(seed); p = [box("p", .04, .62, 2.1, "iron", x=sx * w / 2, y=0) for sx in (-1, 1)]
    for j in range(4):
        z = .10 + .50 * j
        p.append(box("s", w, .62, .025, "iron", x=0, z=z))
        x = -w / 2 + .05
        while x < w / 2 - .22:
            ww = r.choice([.19, .19, .42]); h = .40 if ww < .3 else .15
            if x + ww > w / 2 - .03: break
            c = x + ww / 2; dx = r.uniform(-.004, .004)
            p.append(box("pc", ww, .44, h, r.choice(["beige", "beige", "beige_dark"]), .008, 2, x=c, y=dx, z=z + .025))
            if ww < .3:
                p += [box("dv", ww - .05, .010, .038, "beige_dark", .003, 1, x=c, y=-.222, z=z + .33 - .05 * i) for i in range(2)] + [box("gr", ww - .06, .008, .10, "iron", x=c, y=-.221, z=z + .06), cyl("bn", .008, .008, "ht_cream", 10, axis="Y", x=c + .05, y=-.224, z=z + .20)]
            else:
                p += [box("dv", .15, .010, .035, "beige_dark", .003, 1, x=c + .10, y=-.222, z=z + .09), box("gr", .12, .008, .06, "iron", x=c - .12, y=-.221, z=z + .07)]
                if j < 3 and r.random() < .6: p += [box("mo", .34, .32, .27, "beige", .020, 2, x=c, y=.02, z=z + .18), box("ms", .27, .012, .20, "ht_crt_off", .012, 2, x=c, y=-.146, z=z + .215)]
            x += ww + r.uniform(.015, .05)
    for i in range(7):
        x0, x1 = r.uniform(-w / 2, w / 2), r.uniform(-w / 2, w / 2); z0 = r.uniform(.4, 2.0)
        p.append(sweep("cb", bez((x0, .24, z0), (x0, .36, z0 - .3), (x1, .36, z0 - .5), (x1, .26, max(.05, z0 - r.uniform(.2, .9))), 9), .007, r.choice(["rubber", "beige_dark", "prim_blue", "ht_coral"]), 5))
    return join(p, "rack")


def sign(txt, font, size, m, depth=.03, spacing=1.0):
    return text("sign", txt, size, depth, m, FONT(font), bev=.004, spacing=spacing)


def build(add):
    """Everything, by lightmap group."""
    for y in (11.2, 16.2, 21.4, 26.6):
        for sx in (-1, 1): add(1, sconce(sx * 1.29, y, M + 1.62, -90 if sx > 0 else 90))
    for i in range(5): add(3, pendant(13.2 + 1.2 * i, 3.1, 2.05, 3.3))
    for a in (22.5, 67.5, 112.5, 247.5, 292.5, 337.5):
        x, y = 8.3 * math.cos(math.radians(a)), 8.3 * math.sin(math.radians(a))
        add(0, join([torus("r", .13, .016, "brass", 32, 8, x=x, y=y, z=4.19), cyl("g", .125, .01, "ht_shade", 28, x=x, y=y, z=4.185)], "can"))
    for k, x, y in (("sphere", -3.35, -8.75), ("cone", 3.35, -8.75), ("torus", 8.35, 3.05), ("cube", 8.35, -3.05), ("cone", 4.35, 8.05), ("sphere", -4.35, 8.05)): add(0, topiary(k, x, y))
    add(0, at(vending(), 6.42, -6.42, 0, 225))
    # telephone table by the foot of the stair, and the floor directory
    add(0, at(join([lathe("t", [(0, 0), (.17, 0), (.17, .02), (.04, .06), (.025, .12), (.025, .66), (.06, .70), (0, .70)], "brass", 24, 40, cap=False), cyl("tt", .24, .03, "walnut", 32, .006, z=.70)], "phone_table"), -4.6, -8.15))
    add(2, join([box("bd", .62, .03, .98, "brass", .008, 2, x=3.1, y=13.96, z=1.35), box("fc", .56, .01, .92, "ht_sign_floors", x=3.1, y=13.938, z=1.38)], "directory"))
    n1 = sign("HOTEL", "Limelight", .34, "ht_neon_teal", .02, 1.25); move(n1, 0, 6.50, 4.01)                 # hangs just over the big one, so they never cross from the door
    n2 = sign("RADIOSITY", "Monoton", .80, "ht_neon_pink", .02, 1.02); move(n2, 0, 9.10, 5.05); n2.name = "neon_big"
    add(0, n1)
    a, b = bounds(n2); w = b.x - a.x; move(n2, 0, -9.10, -5.05); move(n2, 0, -6.50, 3.52 + .0)      # hung from the gallery edge, facing the door
    move(n2, 0, 13.02 - .02, 0)
    move(n2, 0, 6.52 - 6.50, 0); move(n2, 0, -.02, 0)
    add(0, n2)
    for x in (-w / 2 + .3, w / 2 - .3): add(0, sweep("ch", [(x, 6.52, 3.85), (x, 6.62, 4.22)], .008, "brass", 6))
    # lounge
    for i in range(6): add(3, stool(12.9 + 1.05 * i, 2.45))
    add(3, at(jukebox(), 10.42, -4.55, 0, 90))
    add(3, join([box("t", 1.35, .42, .04, "iron", .006, 1, x=19.5, y=-4.9, z=.74)] + [sweep("l", [(19.5 + sx * .60, -4.75, 0), (19.5 - sx * .60, -5.05, .74)], .018, "chrome", 8) for sx in (-1, 1)] + [sweep("l", [(19.5 + sx * .60, -5.05, 0), (19.5 - sx * .60, -4.75, .74)], .018, "chrome", 8) for sx in (-1, 1)], "synth_stand"))
    add(3, join([box("c", 1.10, .46, .50, "walnut", .01, 2, x=12.0, y=-5.20, z=.06), box("f", 1.02, .40, .06, "iron", x=12.0, y=-5.20)], "tv_stand"))
    add(3, at(join([lathe("b", [(0, 0), (.16, 0), (.16, .02), (.02, .04), (.014, .06), (.014, 1.42), (0, 1.42)], "brass", 24, 40, cap=False), lathe("sh", [(.10, 1.72), (.20, 1.40), (.195, 1.40), (.095, 1.715)], "ht_shade", 32, 60, cap=False)], "floor_lamp"), 18.95, -4.45))
    # office
    add(2, at(desk(), -7.75, 12.9, 0, -90))
    add(2, at(cabinet(), -4.45, 14.25, 0, 0)); add(2, at(cabinet(3), -4.95, 14.25, 0, 0))
    add(2, join([box("b", 1.3, .02, .85, "ht_cork", .004, 1, x=-6.7, y=14.57, z=1.25), box("fr", 1.36, .025, .91, "walnut", .006, 1, x=-6.7, y=14.582, z=1.22)], "corkboard"))
    add(2, join([box("bs", 1.0, .26, 1.7, "walnut", .006, 1, x=-6.6, y=11.05)] + [box("bv", .94, .02, .30, "velvet_dark", x=-6.6, y=11.185, z=.08 + .40 * i) for i in range(4)] + [box("bk", random.Random(i).uniform(.025, .05), .15, random.Random(i + 50).uniform(.19, .27), random.Random(i + 9).choice(["ht_coral", "ht_teal", "ht_cream", "prim_blue", "ht_plum"]), .003, 1, x=-7.04 + .045 * (i % 19), y=11.21, z=.09 + .40 * (i // 19)) for i in range(70)], "bookcase"))
    # render farm: two aisles of racks, a bench, a boiler
    for i in range(4): add(2, at(rack(i), -5.4 + 1.55 * i, 10.2, -5.0, 180)); add(2, at(rack(i + 9), -5.4 + 1.55 * i, 12.9, -5.0, 0))
    add(2, join([box("t", 2.0, .70, .06, "walnut", .006, 1, x=2.2, y=15.15, z=-4.14), box("sh", 1.9, .6, .03, "walnut", x=2.2, y=15.15, z=-4.75)] + [box("l", .07, .07, .86, "iron", x=2.2 + sx * .92, y=15.15 + sy * .28, z=-5.0) for sx in (-1, 1) for sy in (-1, 1)], "bench"))
    add(2, join([lathe("bl", [(0, 0), (.42, 0), (.44, .03), (.44, 1.55), (.36, 1.70), (.12, 1.76), (.12, 2.3), (0, 2.3)], "copper", 36, 40, x=-8.45, y=8.3, z=-5.0, cap=False)] + [torus("bb", .445, .012, "brass", 36, 8, x=-8.45, y=8.3, z=z) for z in (-4.7, -4.1, -3.55)] + [cyl("gg", .07, .03, "ht_cream", 24, .004, axis="Y", x=-8.45, y=7.86, z=-3.9)], "boiler"))
    add(2, join([box("pb", 1.10, .10, 1.30, "ht_machine_green", .012, 2), box("pi", 1.0, .02, 1.18, "iron", .006, 1, y=-.05, z=.06)], "breaker_box"))
    bb = add(2, box("dummy_", .001, .001, .001, "iron", z=-4.9, x=-3, y=9)); move(bpy.data.objects["breaker_box"], rz=90); move(bpy.data.objects["breaker_box"], -9.14, 11.5, -4.35)
    # laundry cart under the chute
    add(2, join([box("w", 1.1, .75, .04, "iron", x=-7.2, y=14.95, z=-4.88)] + [box("s", 1.1, .03, .62, "ht_cream", .006, 1, x=-7.2, y=14.95 + s * .36, z=-4.85) for s in (-1, 1)] + [box("s", .03, .75, .62, "ht_cream", .006, 1, x=-7.2 + s * .535, y=14.95, z=-4.85) for s in (-1, 1)] + [ball("l", .30, "ht_white", 14, 8, x=-7.45 + .28 * i, y=14.95 + (.08 if i % 2 else -.08), z=-4.60, sz=.55) for i in range(3)] + [cyl("ca", .05, .03, "rubber", 14, axis="Y", x=-7.2 + sx * .45, y=14.95 + sy * .30, z=-4.95) for sx in (-1, 1) for sy in (-1, 1)], "laundry"))
    # room one: a desk that faces the bed
    d1 = desk(1.15, .55); add(1, at(d1, -7.05, 14.75, M, 90))
    # washroom
    add(3, join([box("hd", .30, .16, .26, "ht_porcelain", .03, 3, x=11.52, y=-8.6, z=1.15), cyl("nz", .035, .06, "chrome", 14, x=11.56, y=-8.6, z=1.10)], "dryer"))
