"""The Understudy: a silicone mannequin, 1.82 m, no face. One smooth body, rigged for code-driven animation."""
from sdlib import *
import sdf
from sdf import *
reset()
S = {  # joints, metres, left side is +X; front is -Y
 "hip": (.095, 0, .93), "knee": (.105, -.012, .50), "ankle": (.105, .022, .085), "toe": (.118, -.150, .028),
 "sho": (.185, .012, 1.455), "elb": (.245, .030, 1.165), "wri": (.262, -.030, .915)}
M = lambda p: (-p[0], p[1], p[2])


def body(P):
    P = P.copy()
    x = P[..., 0].copy()
    P[..., 0] = np.abs(x)                                # sculpt half, mirror the field
    pel = ellipsoid(P, (0, .008, .965), (.158, .108, .125))
    waist = ellipsoid(P, (0, .002, 1.12), (.122, .088, .150))
    rib = ellipsoid(P, (0, .008, 1.335), (.158, .112, .185))
    pec = ellipsoid(P, (.070, -.066, 1.375), (.085, .045, .066))
    glu = sphere(P, (.066, .070, .915), .078)
    t = smin(smin(pel, waist, .10), rib, .10)
    t = smin(smin(t, pec, .055), glu, .06)
    sh = cone(P, (.03, .015, 1.485), (.178, .012, 1.462), .050, .058)
    t = smin(t, sh, .06)
    neck = cone(P, (0, .012, 1.46), (0, -.004, 1.62), .058, .050)
    t = smin(t, neck, .045)
    head = smin(ellipsoid(P, (0, .004, 1.735), (.076, .094, .100)), ellipsoid(P, (0, -.022, 1.672), (.056, .068, .075)), .045)
    # the suggestion of a face, worn smooth
    brow = ellipsoid(P, (0, -.074, 1.745), (.060, .020, .012))
    nose = cone(P, (0, -.086, 1.735), (0, -.099, 1.695), .008, .013)
    sock = ellipsoid(P, (.031, -.100, 1.722), (.024, .024, .016))
    head = smin(smin(head, brow, .022), nose, .020)
    head = smax(head, -sock, .024)
    t = smin(t, head, .030)
    thigh = chain(P, [S["hip"], (.108, -.012, .72), S["knee"]], [.086, .074, .052], .06)
    calf = chain(P, [S["knee"], (.108, .022, .37), S["ankle"]], [.050, .055, .036], .05)
    foot = smin(cone(P, (.106, .035, .045), S["toe"], .040, .026), cone(P, (.112, -.06, .034), (.128, -.165, .024), .034, .022), .02)
    leg = smin(smin(thigh, calf, .05), foot, .030)
    t = smin(t, leg, .045)
    arm = chain(P, [S["sho"], (.214, .020, 1.31), S["elb"]], [.054, .046, .037], .04)
    fore = chain(P, [S["elb"], (.252, .008, 1.08), S["wri"]], [.037, .037, .026], .04)
    a = smin(smin(arm, fore, .035), sphere(P, S["sho"], .058), .03)
    palm = smin(cone(P, S["wri"], (.264, -.052, .835), .026, .032), box(P, (.264, -.052, .845), (.017, .040, .040), .016), .020)
    fing = None
    for i, (dy, ln, r) in enumerate(((-.036, .080, .0098), (-.013, .092, .0102), (.010, .086, .0100), (.031, .068, .0088))):
        b = (.264, -.054 + dy, .806)
        m_ = (.262, -.060 + dy * 1.1, .806 - ln * .52)
        e = (.252, -.068 + dy * 1.12, .806 - ln)
        f = chain(P, [b, m_, e], [r * 1.12, r, r * .82], .004)
        fing = f if fing is None else smin(fing, f, .003)
    thumb = chain(P, [(.258, -.075, .865), (.246, -.108, .826), (.240, -.118, .790)], [.015, .0118, .0095], .006)
    hand = smin(smin(palm, fing, .014), thumb, .016)
    a = smin(a, hand, .020)
    return smin(t, a, .030)


o = sdf.mesh("understudy_body", body, (-.34, -.23, -.02), (.34, .20, 1.87), .0092, "silicone_pale", 2, 15000)
print("[sd] verts", len(o.data.vertices))

arm = bpy.data.armatures.new("rig")
rig = link(bpy.data.objects.new("understudy_rig", arm))
activate(rig)
bpy.ops.object.mode_set(mode="EDIT")
E = {}


def bone(n, h, t, p=None):
    b = arm.edit_bones.new(n)
    b.head, b.tail, b.roll = h, t, 0
    if p:
        b.parent = E[p]
    E[n] = b


bone("hips", (0, 0, .96), (0, 0, 1.06))
bone("spine", (0, 0, 1.06), (0, 0, 1.24), "hips")
bone("chest", (0, 0, 1.24), (0, 0, 1.47), "spine")
bone("neck", (0, .01, 1.47), (0, 0, 1.61), "chest")
bone("head", (0, 0, 1.61), (0, 0, 1.83), "neck")
for s, f in (("l", lambda p: p), ("r", M)):
    bone("thigh_" + s, f(S["hip"]), f(S["knee"]), "hips")
    bone("shin_" + s, f(S["knee"]), f(S["ankle"]), "thigh_" + s)
    bone("foot_" + s, f(S["ankle"]), f(S["toe"]), "shin_" + s)
    bone("arm_" + s, f(S["sho"]), f(S["elb"]), "chest")
    bone("fore_" + s, f(S["elb"]), f(S["wri"]), "arm_" + s)
    bone("hand_" + s, f(S["wri"]), f((.254, -.065, .74)), "fore_" + s)
# align rolls so that +X on every limb bone is the same swing axis
for b in arm.edit_bones:
    b.align_roll(Vector((0, -1, 0)))
bpy.ops.object.mode_set(mode="OBJECT")

# weights by distance to bone segments, sharpened: clean enough for a mannequin and never fails
segs = {b.name: (np.array(b.head_local), np.array(b.tail_local)) for b in arm.bones}
Vv = np.array([v.co for v in o.data.vertices])
names, W = list(segs), []
for n in names:
    a, b = segs[n]
    ba = b - a
    t = np.clip((Vv - a) @ ba / (ba @ ba), 0, 1)
    d = np.linalg.norm(Vv - a - t[:, None] * ba, axis=1)
    rad = {"hips": .13, "spine": .11, "chest": .14, "head": .09, "neck": .055}.get(n, .055 if "thigh" in n or "arm" in n else .045)
    d = np.maximum(d - rad * .55, .002)
    if n.endswith("_l"):
        d = np.where(Vv[:, 0] < 0, d + 1, d)
    if n.endswith("_r"):
        d = np.where(Vv[:, 0] > 0, d + 1, d)
    if n.startswith(("arm", "fore", "hand")):            # arms do not pull on the ribs or hips
        d = np.where(np.abs(Vv[:, 0]) < np.where(Vv[:, 2] < 1.02, .214, .148), d + .30, d)
    elif not n.startswith(("chest", "neck", "head")):   # and hips do not pull on the hands
        d = np.where((np.abs(Vv[:, 0]) > .214) & (Vv[:, 2] > .70), d + .30, d)
    W.append(1 / d ** 4)
W = np.array(W).T
W /= W.sum(1, keepdims=True)
W[W < .04] = 0
W /= W.sum(1, keepdims=True)
for j, n in enumerate(names):
    g = o.vertex_groups.new(name=n)
    for i in np.nonzero(W[:, j])[0]:
        g.add([int(i)], float(W[i, j]), "REPLACE")
o.parent = rig
m = o.modifiers.new("Armature", "ARMATURE")
m.object = rig
export("understudy", [rig, o])
