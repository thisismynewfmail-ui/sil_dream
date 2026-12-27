"""The staff and the guests. Mr. Lathe: one profile, one revolution. Ior: glass. Nurbs: twelve polygons, to begin with."""
from sdlib import *
import sdf
from sdf import *
import numpy as np

# ================= MR. LATHE. Origin on the floor; he faces -Y, not that you could tell.
reset()
IV, WD, GD = "lathe_ivory", "walnut", "gold"
body = [(0, 0), (.34, 0), (.36, .02), (.36, .09), (.30, .14), (.25, .17), (.235, .22)] + [(.215 - .075 * math.sin(math.pi * t) + .015 * t, .24 + .52 * t) for t in [i / 12 for i in range(1, 12)]]
body += [(.235, .78), (.25, .80), (.25, .83), (.235, .85)] + [(.17 + .075 * math.sin(math.pi * min(1, t * 1.25)) ** 1.1 * (1 - .15 * t), .86 + .50 * t) for t in [i / 14 for i in range(1, 14)]]
body += [(.135, 1.37), (.165, 1.39), (.175, 1.41), (.165, 1.43), (.10, 1.445), (.075, 1.47), (.070, 1.50), (0, 1.50)]
P = [lathe("b", body, IV, 56, 38, cap=False)] + [torus("r", r_, .011, GD, 48, 8, z=z) for z, r_ in ((.165, .262), (.815, .250), (1.41, .176))]
# the only things on him that are not round: a waistcoat stripe turned in walnut, and a bow tie he is proud of
P += [lathe("w", [(.243, .905), (.2465, .93), (.2465, .96), (.244, .985)], WD, 56, 60, cap=False)]
for s in (1, -1):
    b = lathe("bt", [(.012, 0), (.030, .035), (.040, .062), (.036, .070), (0, .068)], "prim_red", 18, 60, cap=False); move(b, s=(1, .55, 1)); P.append(move(b, 0, -.165, 1.395, ry=90 * s))
P.append(ball("bk", .018, "prim_red", 12, 8, 0, -.172, 1.395))
join(P, "lathe_body")
head = [(0, -.02), (.05, -.015), (.085, .01), (.118, .06), (.132, .12), (.128, .175), (.108, .225), (.07, .262), (0, .278)]
H = [lathe("h", head, IV, 48, 180, cap=False), lathe("cap", [(.112, .205), (.124, .212), (.126, .222), (.118, .228), (.116, .295), (.112, .302), (0, .304)], "ht_velvet_coral", 40, 35, cap=False), torus("cb", .1215, .006, GD, 40, 8, z=.222), ball("cbt", .012, GD, 12, 8, 0, 0, .310)]
h = join(H, "lathe_head"); h.location = (0, 0, 1.52)


def face(P_):      # what the mirror shows, on the side that faces the mirror
    P_ = P_ * np.array([1, -1, 1])
    x = np.abs(P_[..., 0]); Q = P_.copy(); Q[..., 0] = x
    base = ellipsoid(Q, (0, .012, .128), (.112, .112, .148))
    f = smin(base, ellipsoid(Q, (0, -.092, .172), (.072, .022, .016)), .024)
    f = smin(f, chain(Q, [(0, -.112, .165), (0, -.134, .118), (0, -.128, .106)], [.010, .016, .015], .01), .016)
    f = smin(f, sphere(Q, (.013, -.118, .104), .011), .008)
    f = smax(f, -ellipsoid(Q, (.040, -.124, .150), (.030, .030, .020)), .018)
    f = smin(f, ellipsoid(Q, (.040, -.094, .149), (.020, .015, .0115)), .004)          # closed lids
    f = smin(f, chain(Q, [(0, -.112, .072), (.026, -.106, .069)], [.0085, .005], .004), .006)
    f = smin(f, chain(Q, [(0, -.109, .062), (.022, -.104, .063)], [.0090, .005], .004), .005)
    f = smin(f, sphere(Q, (0, -.092, .036), .024), .024)
    f = smin(f, ellipsoid(Q, (.062, -.070, .108), (.026, .026, .026)), .030)
    return smax(f, P_[..., 1] + .010, .004)


fc = sdf.mesh("lathe_face", face, (-.14, -.02, -.05), (.14, .16, .30), .0042, "silicone_pale", 2, 5200)
fc.parent = h


def glove(name, s):
    def g(P_):
        Q = P_.copy(); Q[..., 0] *= s
        p = smin(sbox_(Q, (0, -.012, 0), (.042, .036, .016), .015), cone(Q, (0, .040, 0), (0, .070, 0), .028, .033), .022)
        d = None
        for i, (x, l, r) in enumerate(((-.034, .066, .0125), (-.012, .078, .0130), (.011, .072, .0128), (.032, .056, .0118))):
            a = chain(Q, [(x, -.044, 0), (x * 1.12, -.044 - l * .55, -.006), (x * 1.18, -.044 - l, -.020)], [r, r * .96, r * .84], .004)
            d = a if d is None else smin(d, a, .003)
        t = chain(Q, [(-.036, .012, -.002), (-.066, -.012, -.010), (-.074, -.040, -.018)], [.016, .0135, .0115], .006)
        return smin(smin(p, d, .012), t, .014)
    o = sdf.mesh(name, g, (-.095, -.135, -.05), (.095, .085, .035), .0040, "glove_white", 2, 2600)
    c = join([o, torus("cf", .034, .009, "glove_white", 28, 10, y=.074, axis="Y"), ball("bt", .006, GD, 8, 6, 0, .060, .030)], name)
    return c


sbox_ = sdf.box
g1 = glove("lathe_glove_l", 1); g1.location = (.34, -.20, 1.02)
g2 = glove("lathe_glove_r", -1); g2.location = (-.34, -.20, 1.02)
export("lathe")

# ================= IOR. The mannequin, sat down, cast in glass, two thirds full.
bpy.ops.wm.open_mainfile(filepath=os.path.join(BLENDS, "understudy.blend"))
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE"); skin = next(o for o in bpy.data.objects if o.type == "MESH")
activate(rig); bpy.ops.object.mode_set(mode="POSE")
from mathutils import Euler


def pose(n, x=0, y=0, z=0):
    b = rig.pose.bones[n]; b.rotation_mode = "XYZ"
    R0 = b.bone.matrix_local.to_3x3()                                    # rotate about world axes, which is how one thinks
    q = R0.inverted() @ Euler((math.radians(x), math.radians(y), math.radians(z))).to_matrix() @ R0
    b.rotation_euler = q.to_euler("XYZ")


pose("spine", 9); pose("chest", 13); pose("neck", 14); pose("head", 16, 0, 6)
for s, k in (("l", 1), ("r", -1)):
    pose("thigh_" + s, -83, 0, -9 * k); pose("shin_" + s, 88); pose("foot_" + s, -12)
pose("arm_l", -46, 0, 12); pose("fore_l", -58, 0, -26); pose("arm_r", -58, 0, 6); pose("fore_r", -84, 0, 22)
bpy.ops.object.mode_set(mode="OBJECT")
activate(skin); bpy.ops.object.modifier_apply(modifier="Armature")
skin.parent = None; bpy.data.objects.remove(rig, do_unlink=True); skin.vertex_groups.clear()
skin.name = "ior_glass"; skin.data.name = "ior_glass"; skin.data.materials.clear(); skin.data.materials.append(mat("glass_ior")); shade(skin, 180)
a, b = bounds(skin); print("[sd] ior bounds", [round(v, 2) for v in (*a, *b)])
move(skin, 0, 0, -.905 + .10)                                           # hips on the origin: put him on any stool
liq = copy(skin, "ior_liquid"); modifier(liq, "DISPLACE", strength=-.011, mid_level=0); liq.data.materials.clear(); liq.data.materials.append(mat("liquid_blue"))
export("ior", [skin, liq])

# ================= NURBS. Sat, tail curled. Five levels of detail and one of trust.
reset()


def cat(P_):
    Q = P_.copy(); Q[..., 0] = np.abs(Q[..., 0])
    b = smin(ellipsoid(Q, (0, .070, .115), (.088, .115, .118)), ellipsoid(Q, (0, -.020, .195), (.062, .068, .110)), .06)
    b = smin(b, ellipsoid(Q, (.062, .070, .060), (.040, .082, .062)), .03)
    b = smin(b, chain(Q, [(.036, -.050, .185), (.036, -.068, .090), (.036, -.074, .014)], [.030, .021, .018], .02), .022)
    b = smin(b, ellipsoid(Q, (.036, -.092, .014), (.019, .028, .014)), .012)
    return smax(smin(b, ellipsoid(Q, (.060, -.030, .016), (.022, .046, .016)), .014), -P_[..., 2], .006)


def chead(P_):
    Q = P_.copy(); Q[..., 0] = np.abs(Q[..., 0])
    h_ = smin(ellipsoid(Q, (0, 0, .045), (.060, .055, .050)), ellipsoid(Q, (0, -.042, .030), (.028, .026, .020)), .022)
    ear = cone(Q, (.032, .006, .080), (.045, .008, .122), .022, .003); ear = smax(ear, -cone(Q, (.032, -.018, .082), (.046, -.012, .118), .013, .002), .004)
    h_ = smin(h_, ear, .012)
    return smax(h_, -sphere(Q, (.027, -.052, .055), .0125), .006)


for i, (n, hn) in enumerate(((22, 14), (90, 60), (320, 190), (1400, 800), (6000, 3200))):
    st = .0062 if i > 2 else .010
    o = sdf.mesh("nurbs_body_%d" % i, cat, (-.13, -.15, -.012), (.13, .22, .33), st, "cat_%d" % min(i, 1) if i < 4 else "cat_chrome", 2, n)
    k = sdf.mesh("nurbs_head_%d" % i, chead, (-.09, -.09, -.02), (.09, .08, .14), st * .7, "cat_%d" % min(i, 1) if i < 4 else "cat_chrome", 2, hn); k.location = (0, -.050, .285)
    if i < 3: shade(o, 1); shade(k, 1)
    e = [ball("e", .0108, "cat_eye", 6 + 5 * i, 4 + 3 * i, .027 * s, -.0455, .055) for s in (1, -1)] + [ball("nose", .0052, "prim_red", 8, 6, 0, -.067, .036)]
    ej = join(e, "nurbs_eyes_%d" % i); ej.parent = k
    sg = [4, 7, 12, 20, 32][i]; sd_ = [3, 4, 6, 10, 14][i]
    tl = sweep("nurbs_tail_%d" % i, [(.02 + .16 * math.sin(2.6 * t), .165 - .16 * t + .02 * math.sin(6 * t), .024 + .03 * t * t) for t in [j / sg for j in range(sg + 1)]], .0165, "cat_%d" % min(i, 1) if i < 4 else "cat_chrome", sd_, scale=lambda t: 1 - .35 * t, smooth=1 if i < 3 else 180)
export("nurbs")
