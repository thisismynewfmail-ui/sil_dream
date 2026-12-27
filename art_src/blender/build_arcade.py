from sdlib import *

FONT = os.path.join(ROOT, "assets", "fonts", "Cinzel-Bold.ttf")
reset()

# --- column: 4 m shaft, 0.55 m thick, low torus base, measured from the reference
BASE = [(0, 0), (.305, 0), (.322, .018), (.330, .05), (.322, .085), (.300, .108), (.292, .125), (.302, .137), (.306, .155), (.300, .175), (.284, .190)]
SHAFT = [(.284 - .020 * (i / 10) ** 1.6, .19 + (4.0 - .19) * i / 10) for i in range(1, 11)]
lathe("hoop_column", BASE + SHAFT + [(0, 4.0)], "granite_cream", 40, 38, u_rep=1, cap=False, v_scale=1 / 1.75)

# --- hoop: square section, butt-jointed to the shafts
R, W, D, C = 4.5, .45, .525, .014
sec = [(-W / 2 + C, -D / 2), (W / 2 - C, -D / 2), (W / 2, -D / 2 + C), (W / 2, D / 2 - C), (W / 2 - C, D / 2), (-W / 2 + C, D / 2), (-W / 2, D / 2 - C), (-W / 2, -D / 2 + C)]


def arch(name, a0, a1, n):
    pts = [(R * math.cos(math.radians(a0 + (a1 - a0) * i / n)), 0, 4 + R * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    o = sweep(name, pts, 0, "granite_rose", shape=sec, smooth=30)
    for l in o.data.uv_layers[0].data:
        l.uv = (l.uv[0] / 1.6, l.uv[1] / 1.6)
    return o


arch("hoop_arch", 0, 180, 56)


# --- ruins. Fracture faces are cut with noisy planes so breaks look like breaks.
def fracture(o, z, tilt, seed, amp=.10, keep_below=True, size=3.0, m="granite_cream"):
    import random
    from mathutils import noise
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=22, y_segments=22, size=size / 2)
    for v in bm.verts:
        p = v.co * 5 + Vector((seed * 7.3, seed * 1.7, 0))
        v.co.z = z + v.co.x * tilt + amp * (noise.noise(p) + .5 * noise.noise(p * 2.3)) + random.Random(seed).uniform(-.02, .02)
    r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    for v in [g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)]:
        v.co.z = z + (6 if keep_below else -6)
    c = new("cut", bm, m + "_raw", smooth=25)
    uv_box(c)
    return shade(boolean(o, c), 32)


src = bpy.data.objects["hoop_column"]
for nm, z, t, sd in (("column_stump_a", 1.15, .5, 1), ("column_stump_b", .62, -.35, 2), ("column_stump_c", 2.55, .28, 3)):
    fracture(copy(src, nm), z, t, sd)
for nm, z0, z1, sd in (("column_drum_a", 1.0, 2.2, 4), ("column_drum_b", 2.3, 3.15, 5)):
    o = fracture(copy(src, nm), z1, .22, sd)
    fracture(o, z0, -.18, sd + 9, keep_below=False)
    move(o, 0, 0, -(z0 + z1) / 2)
for nm, a0, a1, sd in (("arch_piece_a", 0, 46, 6), ("arch_piece_b", 46, 96, 7), ("arch_piece_c", 96, 140, 8), ("arch_piece_d", 140, 180, 9)):
    arch(nm, a0, a1, 16)

# --- a tile that got away: one solid cube of floor
box("floor_cube_grey", 1, 1, .5, "block_grey", .008, 1, base=False)
box("floor_cube_rust", 1, 1, .5, "block_rust", .008, 1, base=False)

# --- pillar the original camera was standing on
P = [(0, 0), (.92, 0), (.95, .03), (.96, .09), (.94, .15), (.86, .20), (.84, .23), (.87, .26), (.88, .31), (.85, .35), (.80, .38)]
P += [(.80 - .05 * (i / 8) ** 1.5, .38 + 7.6 * i / 8) for i in range(1, 9)]
P += [(.77, 8.02), (.80, 8.05), (.80, 8.10), (.77, 8.13), (.79, 8.17), (.90, 8.26), (1.0, 8.31), (1.05, 8.33), (1.05, 8.47), (1.03, 8.50), (0, 8.50)]
o = lathe("spawn_pillar", P, "granite_cream", 56, 35, u_rep=3, cap=False, v_scale=1 / 1.75)
move(o, 0, 0, -8.5)

# --- loose brass numerals, 0.9 m
for ch in ("I", "V", "X"):
    t = text("numeral_" + ch, ch, 1.22, .16, "brass", FONT, bev=.012)
    a, b = bounds(t)
    move(t, -(a.x + b.x) / 2, -(a.y + b.y) / 2, -(a.z + b.z) / 2)

# --- the tripod the camera is missing from
parts = []
for k in range(3):
    a = math.radians(90 + 120 * k)
    top, foot = Vector((.07 * math.cos(a), .07 * math.sin(a), 1.42)), Vector((.52 * math.cos(a), .52 * math.sin(a), .02))
    side = Vector((-math.sin(a), math.cos(a), 0)) * .022
    mid = top.lerp(foot, .56)
    parts += [sweep("l", [top + side, mid + side], .012, "walnut", 6), sweep("l", [top - side, mid - side], .012, "walnut", 6)]
    parts += [sweep("l", [top.lerp(foot, .50), foot], .011, "walnut", 6), ball("b", .02, "brass", 12, 8, *top.lerp(foot, .55)), cyl("f", .016, .03, "iron", 10, x=foot.x, y=foot.y, z=0)]
    parts.append(sweep("s", [top.lerp(foot, .62), Vector((0, 0, .72))], .006, "brass", 6))
parts += [cyl("h", .085, .05, "brass", 24, .008, z=1.40), cyl("p", .02, .75, "brass", 14, z=.70), cyl("n", .03, .06, "brass", 14, .004, z=.69),
          cyl("t", .055, .022, "iron", 24, .004, z=1.47), cyl("s", .012, .03, "chrome", 10, z=1.49), sweep("hd", [(0, .05, 1.46), (.02, .34, 1.40)], .009, "iron", 8), ball("k", .018, "walnut", 12, 8, .02, .35, 1.398)]
join(parts, "tripod")

export("arcade")
