"""Everything in the hotel that opens, turns, rings, rolls or can be thrown."""
from sdlib import *
import random
F = lambda n: os.path.join(ROOT, "assets", "fonts", n + ".ttf")
reset()
# ---------------- doors, hinged on their own left edge
def leaf(name, w, h, m, num=None, plate_m="brass", panels=True):
    P = [box("l", w, .045, h, m, .005, 2)]
    if panels:
        for z0, z1 in ((.16, .92), (1.06, h - .16)):
            for sx in (-1, 1):
                for y, r in ((-.0225, 90), (.0225, -90)):
                    p = rect_loft("pn", w * .36, z1 - z0, [(.012, 0), (.012, .006), (0, .008), (-.018, .001), (-.05, .001), (-.066, .010)], m); move(p, rx=r); P.append(move(p, sx * w * .235, y, (z0 + z1) / 2))
    for y, s in ((-.0225, -1), (.0225, 1)):
        k = lathe("rose", [(0, 0), (.030, 0), (.030, .004), (.012, .010), (.009, .030), (.012, .038), (.026, .046), (.031, .060), (.026, .074), (0, .080)], "brass", 24, 40, cap=False); move(k, rx=90 if s < 0 else -90); P.append(move(k, w / 2 - .08, y, 1.0))
    if num:
        for y, rz in ((-.0225, 0), ):
            t = text("n", num, .15, .008, "brass", F("Cinzel-Bold"), bev=.002); P.append(move(t, 0, y - .004, 1.72))
        P += [cyl("ph", .010, .012, "brass", 14, .002, axis="Y", y=-.020, z=1.54), cyl("pg", .006, .004, "glow_warm", 10, axis="Y", y=-.030, z=1.54)]
    o = join(P, name); return pivot(o, -w / 2, 0, 0)
for i in range(1, 7): leaf("door_%d" % i, 1.10, 2.14, "door_teal", str(i))
leaf("door_plain", .98, 2.13, "walnut")
leaf("door_office", .98, 2.13, "walnut")
o = join([box("p", .545, .035, 2.13, "chrome_dull", .003, 1), box("s", .02, .040, 2.13, "chrome", x=.262)] + [box("l", .30, .004, .012, "brass", y=-.019, z=.5 + .35 * i) for i in range(4)], "lift_panel")
o = join([box("g", .66, .012, .62, "ht_duct", .004, 1, base=False)] + [box("s", .60, .014, .018, "ht_duct", .003, 1, y=-.012, z=-.25 + .05 * i, base=False) for i in range(11)] + [cyl("sc", .012, .008, "chrome", 10, axis="Y", x=sx * .30, y=-.006, z=sz * .28) for sx in (-1, 1) for sz in (-1, 1)], "vent_grille")
o = join([box("d", .76, .03, .66, "ht_duct", .006, 2), box("h", .22, .03, .04, "chrome", .008, 2, y=-.028, z=.50), box("lb", .40, .004, .10, "ht_cream", y=-.017, z=.28)], "chute_door"); pivot(o, 0, 0, 0)
# ---------------- reception
join([lathe("b", [(0, 0), (.050, 0), (.052, .006), (.046, .012), (.012, .014)], "walnut", 28, 40, cap=False), lathe("d", [(.044, .014), (.046, .018), (.040, .036), (.022, .050), (0, .054)], "gold", 32, 60, cap=False), cyl("p", .006, .012, "gold", 12, .002, z=.053)], "bell")
join([lathe("p", [(0, 0), (.17, 0), (.18, .006), (.16, .012), (.09, .016), (.05, .03), (.05, .035), (.12, .055), (.165, .095), (.172, .13), (.166, .13), (.158, .096), (.11, .062), (0, .046)], "glass_clear", 40, 60, cap=False)], "bowl")
b = [box("c", .44, .32, .022, "ht_plum", .004, 2), box("pg", .42, .30, .026, "ht_paper", .003, 1, z=.004), sweep("rb", [(.02, -.15, .031), (.02, -.19, .020)], .004, "prim_red", 6)]
join(b, "register")
join([lathe("b", [(0, 0), (.075, 0), (.08, .008), (.06, .02), (.016, .034), (.012, .06), (.012, .30), (0, .30)], "brass", 28, 40, cap=False), lathe("s", [(.04, .42), (.13, .27), (.126, .27), (.036, .415)], "ht_shade_green", 32, 60, cap=False)], "desk_lamp")
P = [box("b", .19, .20, .05, "phone_cream", .018, 3), cyl("dl", .062, .010, "phone_cream", 32, .003, y=-.03, z=.050), cyl("dc", .022, .013, "ht_paper", 20, .002, y=-.03, z=.050)] + [cyl("h", .0085, .012, "iron", 12, x=.043 * math.cos(math.radians(60 + 30 * i)), y=-.03 + .043 * math.sin(math.radians(60 + 30 * i)), z=.0492) for i in range(10)] + [box("cr", .05, .05, .025, "phone_cream", .008, 2, x=sx * .055, y=.06, z=.045) for sx in (-1, 1)]
join(P, "phone")
h = [sweep("hb", bez((-.075, 0, .012), (-.05, 0, .040), (.05, 0, .040), (.075, 0, .012), 10), .014, "phone_cream", 10)] + [lathe("he", [(0, 0), (.026, 0), (.030, .006), (.026, .024), (0, .028)], "phone_cream", 20, 50, x=sx * .088, z=-.010, cap=False) for sx in (-1, 1)]
join(h, "handset")
# ---------------- machines
def crt(name, w=.40, scr="crt_screen"):
    k = w / .40
    P = [box("bz", w, .06 * k, .345 * k, "beige", .014 * k, 3, y=-.17 * k, z=.045 * k), box("bk", w * .90, .17 * k, .31 * k, "beige", .03 * k, 3, y=-.07 * k, z=.060 * k), box("b2", w * .66, .14 * k, .23 * k, "beige", .03 * k, 3, y=.07 * k, z=.085 * k), lathe("ft", [(0, 0), (.13 * k, 0), (.135 * k, .008), (.10 * k, .022), (.06 * k, .05 * k), (0, .05 * k)], "beige_dark", 28, 40, cap=False)]
    P += [box("pw", .022 * k, .008, .012 * k, "beige_dark", .002, 1, x=w * .40, y=-.202 * k, z=.062 * k), cyl("ld", .003, .004, "axis_y", 8, axis="Y", x=w * .34, y=-.200 * k, z=.068 * k)]
    P += [plate("rim", [[(-w * .43, .078 * k), (w * .43, .078 * k), (w * .43, .365 * k), (-w * .43, .365 * k)], [(-w * .385, .100 * k), (w * .385, .100 * k), (w * .385, .345 * k), (-w * .385, .345 * k)]], .014, "beige_dark", .003, 1, y=-.202 * k)]
    o = join(P, name)
    bm = bmesh.new(); uv = bm.loops.layers.uv.verify(); n = 10; g = []
    for j in range(n + 1):
        g.append([bm.verts.new((w * .395 * (2 * i / n - 1), (-.186 - .016 * (1 - ((2 * i / n - 1) ** 2 + (2 * j / n - 1) ** 2) / 2)) * k, (.2225 + .1275 * (2 * j / n - 1)) * k)) for i in range(n + 1)])
    for j in range(n):
        for i in range(n):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            for l, (a, b_) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))): l[uv].uv = (a / n, b_ / n)
    s = new(name + "_screen", bm, scr, 180, keep_normals=True); s.parent = o
    return o
crt("monitor"); crt("tv", .66, "crt_screen")
join([box("c", .40, .40, .12, "beige", .008, 2), box("f1", .15, .012, .034, "beige_dark", .003, 1, x=.08, y=-.200, z=.070), box("f2", .12, .012, .006, "iron", x=.08, y=-.204, z=.090), box("gr", .10, .010, .07, "iron", x=-.11, y=-.200, z=.025), cyl("pb", .009, .010, "ht_cream", 14, .002, axis="Y", x=.165, y=-.200, z=.03)], "pc_case")
P = [box("b", .46, .17, .022, "beige", .008, 2)] + [box("k", .0235, .0225, .014, "beige_dark" if (i in (0, 13) or j == 0 and (i < 3 or i > 9)) else "ht_cream", .003, 1, x=-.190 + .0285 * i, y=-.056 + .028 * j, z=.020) for i in range(14) for j in range(5)]
join(P, "keyboard")
P = [box("bd", 1.20, .34, .085, "iron", .012, 2), box("pn", 1.12, .12, .012, "synth_panel", .003, 1, y=.10, z=.085)] + [cyl("kn", .011, .016, "chrome", 14, .002, x=-.48 + .055 * i, y=.115, z=.095) for i in range(9)] + [box("sl", .008, .05, .014, "prim_red", .002, 1, x=.10 + .035 * i, y=.10, z=.095) for i in range(6)] + [box("sc", .16, .05, .008, "screen_green", .002, 1, x=.44, y=.11, z=.093)]
join(P, "synth")
box("synth_key_w", .0425, .155, .020, "ht_cream", .003, 2, y=0, base=True); move(bpy.data.objects["synth_key_w"], 0, -.0775, 0)
box("synth_key_b", .024, .095, .030, "iron", .003, 2, y=0, base=True); move(bpy.data.objects["synth_key_b"], 0, -.0475, 0)
join([box("p", .10, .014, .16, "chrome_dull", .004, 1, base=False), box("s", .030, .010, .055, "iron", y=-.006, base=False)], "breaker_plate")
o = join([box("l", .024, .070, .024, "prim_red", .005, 2, y=-.035, base=False), cyl("ax", .010, .034, "chrome", 12, axis="X", x=-.017)], "breaker_lever")
join([box("b", .13, .035, .20, "chrome_dull", .006, 2, base=False), box("sc", .10, .006, .030, "screen_green", .001, 1, y=-.018, z=.070, base=False)] + [box("k", .026, .010, .026, "ht_cream", .003, 1, x=-.034 + .034 * (i % 3), y=-.021, z=.034 - .034 * (i // 3), base=False) for i in range(12)], "keypad")
S = [box("b", .52, .46, .56, "gunmetal", .010, 2), box("in", .42, .02, .46, "iron", y=-.222, z=.05)]
join(S, "safe_body")
d = join([box("d", .46, .05, .50, "gunmetal", .012, 3), cyl("dl", .055, .024, "chrome", 32, .004, axis="Y", x=.02, y=-.025, z=.29), torus("rg", .062, .004, "gold", 32, 6, x=.02, y=-.028, z=.29, axis="Y")] + [cyl("sp", .006, .12, "chrome", 8, axis="X", x=-.02 + .0, y=-.040, z=.14), cyl("sp2", .006, .12, "chrome", 8, x=.04, y=-.040, z=.08)], "safe_door"); pivot(d, -.23, .025, 0)
# the upgrade bench: a beige tower with ambitions
P = [box("b", .62, .46, .30, "beige", .012, 3), box("t", .54, .38, .10, "beige_dark", .012, 2, z=.30), plate("r", [[(-.25, .05), (.25, .05), (.25, .26), (-.25, .26)], [(-.22, .075), (.22, .075), (.22, .24), (-.22, .24)]], .02, "chrome", .004, 1, y=-.232)] + [cyl("k", .020, .02, ["axis_x", "axis_y", "axis_z", "prim_yellow"][i], 18, .004, axis="Y", x=-.15 + .10 * i, y=-.232, z=.355) for i in range(4)] + [lathe("v", [(0, 0), (.018, 0), (.020, .02), (.020, .07), (.008, .09), (0, .092)], "glass_lens", 14, 60, x=-.16 + .08 * i, y=.06, z=.40, cap=False) for i in range(5)]
join(P, "settings_box")
bm = bmesh.new(); uv = bm.loops.layers.uv.verify(); q = [bm.verts.new(v) for v in ((-.22, -.226, .075), (.22, -.226, .075), (.22, -.226, .24), (-.22, -.226, .24))]; f = bm.faces.new(q)
for l, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uv].uv = c
s = new("settings_screen", bm, "crt_screen", None, keep_normals=True); s.parent = bpy.data.objects["settings_box"]
# ---------------- loose things
B = [("bottle_a", [(0, 0), (.036, 0), (.038, .006), (.038, .17), (.030, .20), (.013, .225), (.012, .285), (.015, .288), (.015, .300), (0, .300)], "glass_teal"), ("bottle_b", [(0, 0), (.045, 0), (.048, .008), (.050, .10), (.040, .135), (.014, .155), (.013, .215), (.017, .218), (.017, .230), (0, .230)], "glass_amber"),
     ("bottle_c", [(0, 0), (.030, 0), (.032, .006), (.030, .10), (.036, .19), (.030, .215), (.012, .235), (.011, .310), (.014, .313), (.014, .325), (0, .325)], "glass_rose")]
for n, p, m in B: join([lathe("b", p, m, 24, 45, cap=False), cyl("lb", .0395 if n[-1] == "a" else (.0505 if n[-1] == "b" else .034), .05, "ht_paper", 24, z=.05), cyl("ck", .013, .022, "walnut", 12, .002, z=p[-1][1] - .004)], n)
lathe("tumbler", [(0, 0), (.032, 0), (.034, .004), (.038, .095), (.0355, .095), (.032, .010), (0, .009)], "glass_clear", 24, 50, cap=False)
lathe("martini", [(0, 0), (.034, 0), (.035, .003), (.006, .010), (.0035, .02), (.0035, .085), (.010, .095), (.052, .145), (.050, .146), (.008, .100), (0, .098)], "glass_clear", 28, 50, cap=False)
T = [(0, 0), (.055, 0), (.060, .006), (.082, .035), (.090, .068), (.082, .102), (.062, .122), (.058, .126), (.060, .130), (.044, .142), (.016, .152), (.008, .156), (.016, .166), (.013, .178), (0, .183)]
join([lathe("t", T, "ht_porcelain", 40, 45, cap=False), sweep("sp", bez((.080, 0, .050), (.130, 0, .050), (.112, 0, .108), (.148, 0, .122), 12), .016, "ht_porcelain", 12, scale=lambda t: 1.15 - .55 * t), sweep("h", bez((-.078, 0, .104), (-.142, 0, .110), (-.142, 0, .040), (-.080, 0, .042), 14), .0085, "ht_porcelain", 10)], "teapot")
join([lathe("c", [(0, 0), (.022, 0), (.024, .004), (.036, .030), (.041, .056), (.039, .056), (.033, .030), (0, .008)], "ht_porcelain", 28, 50, cap=False), torus("h", .016, .0035, "ht_porcelain", 20, 8, x=.046, z=.032, axis="Y")], "teacup")
join([box("b", .58, .20, .42, "ht_leather", .03, 4), box("bd", .59, .205, .02, "brass", .004, 1, z=.20)] + [box("s", .04, .212, .43, "walnut", .006, 1, x=sx * .18) for sx in (-1, 1)] + [sweep("h", bez((-.07, 0, .42), (-.07, 0, .48), (.07, 0, .48), (.07, 0, .42), 10), .010, "walnut", 8)], "suitcase")
join([box("b", .40, .16, .30, "ht_coral", .025, 4), sweep("h", bez((-.05, 0, .30), (-.05, 0, .345), (.05, 0, .345), (.05, 0, .30), 10), .009, "walnut", 8)] + [box("c", .03, .165, .05, "brass", .004, 1, x=sx * .12, z=.13) for sx in (-1, 1)], "suitcase_small")
lathe("vase", [(0, 0), (.055, 0), (.060, .01), (.045, .03), (.085, .13), (.098, .20), (.080, .275), (.045, .32), (.042, .345), (.062, .375), (.058, .375), (.036, .345), (.036, .32), (0, .30)], "ht_coral", 36, 50, cap=False)
join([lathe("a", [(0, 0), (.06, 0), (.066, .008), (.066, .022), (.050, .022), (.044, .010), (0, .008)], "glass_amber", 28, 45, cap=False)], "ashtray")
join([box("c", .16, .23, .032, "ht_teal", .003, 1), box("p", .152, .222, .026, "ht_paper", y=.002, z=.003, x=.004)], "book")
for i in range(3):
    f_ = [plate("fr", [[(-.43, -.33), (.43, -.33), (.43, .33), (-.43, .33)], [(-.36, -.27), (.36, -.27), (.36, .27), (-.36, .27)]], .035, "gold", .010, 2)]
    bm = bmesh.new(); uv = bm.loops.layers.uv.verify(); q = [bm.verts.new(v) for v in ((-.37, -.004, -.28), (.37, -.004, -.28), (.37, -.004, .28), (-.37, -.004, .28))]; ff = bm.faces.new(q)
    for l, c in zip(ff.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uv].uv = c
    join(f_ + [new("p", bm, "ht_picture_%d" % i, None, keep_normals=True)], "picture_%d" % i)
# mobile of primitives that hangs in the dome
ball("mob_sphere", .30, "chrome", 40, 20); torus("mob_torus", .28, .10, "prim_green", 44, 16); cyl("mob_cyl", .18, .46, "prim_blue", 36, .006, z=-.23); box("mob_cube", .40, .40, .40, "prim_red", .008, 2, base=False); lathe("mob_cone", [(0, -.24), (.26, -.24), (.265, -.235), (.005, .27), (0, .272)], "prim_yellow", 36, 30, cap=False)
plate("number_plate", [[(-.075, -.045), (.075, -.045), (.075, .045), (-.075, .045)]], .008, "brass", .003, 1)
export("hotelprops")
