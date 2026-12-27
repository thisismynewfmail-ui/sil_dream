"""Pickups, keys, acquisitions, primitives and throwables. Each is centred on its own origin."""
from sdlib import *
FONT = os.path.join(ROOT, "assets", "fonts", "Cinzel-Bold.ttf"); PLEX = os.path.join(ROOT, "assets", "fonts", "PlexSans-Bold.ttf")
reset()


def centre(o):
    a, b = bounds(o)
    return move(o, *(-(a + b) / 2))


# --- the pad every item stands over
P = [lathe("pad", [(0, 0), (.30, 0), (.32, .010), (.32, .028), (.300, .040), (.285, .040), (.280, .034), (.235, .034), (.230, .042), (.215, .048), (.120, .050), (.110, .044), (0, .044)], "brass", 48, 35, cap=False),
     torus("r", .257, .010, "glow_warm", 48, 8, z=.036)]
for k in range(8):
    a = TAU * k / 8
    P.append(ball("s", .010, "gold", 10, 6, .165 * math.cos(a), .165 * math.sin(a), .049))
join(P, "pk_pad")

# --- ammunition
P = []
for i, (x, y) in enumerate(((-.045, -.022), (0, -.022), (.045, -.022), (-.022, .022), (.022, .022))):
    P += [lathe("a", [(0, 0), (.018, 0), (.020, .004), (.020, .018), (.016, .022), (.016, .024)], "brass", 18, 40, x=x, y=y, z=-.07, cap=False), lathe("b", [(.016, .100), (.020, .104), (.020, .118), (.014, .124), (0, .124)], "brass", 18, 40, x=x, y=y, z=-.07, cap=False),
          cyl("g", .0145, .078, "glow_ray", 16, x=x, y=y, z=-.047)]
P += [torus("bd", .0705, .006, "walnut", 32, 8, z=z) for z in (-.030, .028)]
join(P, "pk_rays")
P = []
for i in range(7):
    a = .22 * i
    t = plate("t", [[(.085 * math.sin(TAU * k / 3 + a), .085 * math.cos(TAU * k / 3 + a)) for k in range(3)]], .012, "glow_tri" if i % 2 else "teal_metal", .002, 1)
    P.append(move(t, 0, 0, -.06 + .020 * i, rx=90))
P.append(cyl("sp", .010, .17, "chrome", 12, .002, z=-.085))
join(P, "pk_tris")
J = [(0, 0), (.058, 0), (.066, .006), (.068, .02), (.068, .085), (.064, .100), (.052, .108), (.052, .118)]
P = [lathe("jar", J, "glass_cream", 32, 40, cap=False), lathe("cream", [(0, .008), (.056, .008), (.061, .02), (.061, .080), (0, .080)], "cream_smooth", 28, 40, cap=False), lathe("lid", [(.056, .110), (.060, .112), (.060, .136), (.056, .142), (0, .144)], "chrome", 36, 40, cap=False)]
lab = lathe("lab", [(.0688, .024), (.0688, .076)], "label_antialias", 32, 60, cap=False, arc=math.radians(150)); move(lab, rz=-165); P.append(lab)
centre(join(P, "pk_antialias"))
s = copy(bpy.data.objects["pk_antialias"], "pk_antialias_small"); s.data.name = "pk_antialias_small"; move(s, s=.62)

# --- the winding key. Its shaft points at -Y so it sits in the dial.
P = [cyl("sh", .010, .150, "brass", 14, .002, axis="Y", y=.0), cyl("sk", .017, .045, "brass", 16, .003, axis="Y", y=-.115), box("sq", .013, .050, .013, "iron", base=False, y=-.140), torus("c", .016, .005, "gold", 18, 8, y=-.012, axis="Y")]
for sx in (1, -1):
    P += [torus("lobe", .036, .0095, "brass", 28, 10, x=.050 * sx, y=.012, axis="Y"), torus("in", .021, .0035, "gold", 24, 8, x=.050 * sx, y=.012, axis="Y")]
P += [box("br", .040, .016, .020, "brass", .005, 2, base=False, y=.012), ball("fn", .010, "gold", 12, 8, 0, .012, .018)]
join(P, "it_winding_key")
# --- the missing second
P = [plate("s", [[(0, -.10), (.030, -.09), (.036, -.06), (.026, -.035), (.005, -.02), (.0045, .30), (0, .36), (-.0045, .30), (-.005, -.02), (-.026, -.035), (-.036, -.06), (-.030, -.09)]], .006, "red_glow", .001, 1), torus("h", .016, .005, "gold", 20, 8, axis="Y")]
centre(join(P, "it_missing_second"))


# --- acquisitions, under glass
def dome():
    return [lathe("base", [(0, 0), (.150, 0), (.158, .008), (.158, .026), (.146, .036), (.140, .046), (.128, .050), (0, .050)], "walnut", 48, 35, cap=False), torus("tr", .136, .005, "gold", 48, 8, z=.048),
            lathe("glass", [(.124, .050), (.124, .250), (.118, .295), (.096, .340), (.060, .368), (.020, .380), (0, .381)], "glass_clear", 40, 180, cap=False), lathe("kn", [(.010, .379), (.016, .386), (.013, .398), (0, .403)], "gold", 16, 60, cap=False)]


t = text("x", "XII", .20, .030, "gold", FONT, bev=.003); a, b = bounds(t); move(t, -(a.x + b.x) / 2, 0, -(a.z + b.z) / 2 + .205)
D = dome() + [t, torus("rg", .092, .0035, "brass", 48, 6, z=.205, axis="Y"), cyl("st", .005, .10, "brass", 10, z=.050), lathe("sd", [(0, .050), (.085, .050), (.050, .066), (.015, .078), (0, .080)], "sand", 24, 60, cap=False)]
for k in range(12):
    a = TAU * k / 12
    D.append(ball("d", .0050 if k % 3 else .0080, "glow_warm", 8, 6, .092 * math.sin(a), 0, .205 + .092 * math.cos(a)))
join(D, "acq_hour")
s = copy(bpy.data.objects["it_missing_second"], "sc"); move(s, 0, 0, .205, ry=18, s=.55)
join(dome() + [s, cyl("st", .003, .055, "brass", 8, z=.050), torus("rg", .110, .0025, "gold", 48, 6, z=.205, axis="Y")], "acq_second")

# --- the five primitives, in the colours a first scene always uses
ball("prim_sphere", .13, "chrome", 40, 20)
box("prim_cube", .21, .21, .21, "prim_red", .004, 2, base=False)
o = lathe("prim_cone", [(0, -.13), (.135, -.13), (.138, -.126), (.004, .14), (0, .142)], "prim_yellow", 40, 30, cap=False)
cyl("prim_cylinder", .10, .24, "prim_blue", 40, .005, z=-.12)
torus("prim_torus", .10, .042, "prim_green", 44, 18)

# --- things to throw
gr = lambda z: .010 + .040 * (1 - (1 - min(1, abs(z) / .055)) ** 1.8)
P = [lathe("p", [(0, s * .085), (.056, s * .085), (.060, s * .080), (.060, s * .072), (.054, s * .068), (0, s * .068)], "red_lacquer", 28, 35, cap=False) for s in (1, -1)]
P += [cyl("po", .0055, .14, "red_lacquer", 8, x=.048 * math.cos(TAU * k / 3), y=.048 * math.sin(TAU * k / 3), z=-.07) for k in range(3)]
P += [lathe("sa", [(0, -.066), (.040, -.066), (.044, -.045), (.028, -.025), (0, -.012)], "sand", 18, 60, cap=False), lathe("gl", [(gr(z) if abs(z) < .055 else .050, z) for z in [.068 * i / 9 for i in range(-9, 10)]], "glass_clear", 22, 180, cap=False)]
join(P, "egg_timer")
P = [lathe("b", [(r_, -h_) for r_, h_ in [(0, -.032), (.070, -.032), (.082, -.026), (.086, -.012), (.086, .020), (.076, .040), (0, .050)]], "prim_red", 36, 35, axis="Y", cap=False), torus("bz", .076, .006, "chrome", 36, 8, y=-.030, axis="Y")]
bm = bmesh.new(); uv = bm.loops.layers.uv.verify(); c = bm.verts.new((0, -.036, 0)); rg = [bm.verts.new((.072 * math.cos(TAU * i / 36), -.034, .072 * math.sin(TAU * i / 36))) for i in range(36)]
for i in range(36):
    f = bm.faces.new((c, rg[i], rg[(i + 1) % 36]))
    for l in f.loops: l[uv].uv = (.5 + l.vert.co.x / .144, .5 + l.vert.co.z / .144)
f_ = new("f", bm, "dial_tock", 60, keep_normals=True)
if f_.data.polygons[0].normal.y > 0: f_.data.flip_normals()
P.append(f_)
for s in (1, -1):
    b = lathe("bell", [(.034, 0), (.036, .004), (.030, .020), (.014, .030), (0, .032)], "chrome", 24, 60, cap=False); P.append(move(b, .046 * s, .004, .080, ry=28 * s))
    P.append(move(cyl("ft", .007, .034, "chrome", 10, .002), .050 * s, .004, -.104, ry=-24 * s))
P += [cyl("hm", .004, .040, "chrome", 8, z=.080), ball("hh", .009, "chrome", 12, 8, 0, 0, .122), sweep("hd", [(-.040, .004, .118), (-.028, .004, .142), (.028, .004, .142), (.040, .004, .118)], .0035, "chrome", 8)]
P += [plate("hh", [[(-.003, -.008), (.003, -.008), (.002, .036), (-.002, .036)]], .002, "iron", y=-.039), move(plate("mh", [[(-.0025, -.008), (.0025, -.008), (.001, .056), (-.001, .056)]], .002, "iron", y=-.041), ry=70)]
join(P, "alarm_clock")
export("pickups")
