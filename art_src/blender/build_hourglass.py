"""3.8 m hourglass: oak plates, four plain posts, conical glass, sand that is driven by a shader."""
from sdlib import *
reset()
H, OAK = 3.82, "oak_gold"
pl = [(0, 0), (.83, 0), (.86, .012), (.875, .035), (.86, .058), (.835, .066), (.83, .078), (.80, .092), (.70, .10), (0, .10)]
P = [lathe("bot", pl, OAK, 56, 35, u_rep=5, cap=False), move(lathe("top", pl, OAK, 56, 35, u_rep=5, cap=False), 0, 0, H, rx=180)]
for k in range(4):
    a = math.radians(45 + 90 * k)
    x, y = .745 * math.cos(a), .745 * math.sin(a)
    prof = [(.050, 0), (.062, .012), (.062, .05), (.045, .075), (.040, .10), (.043, .9), (.045, 1.4), (.050, 1.70), (.062, 1.725), (.066, 1.76), (.066, 1.80), (.062, 1.835)]
    full = prof + [(r, 3.62 - z) for r, z in reversed(prof)]
    P.append(lathe("post", full, OAK, 18, 35, u_rep=1, x=x, y=y, z=.095, cap=False))
    P += [torus("bz", .055, .009, "brass", 18, 8, x=x, y=y, z=z) for z in (.115, H - .115)]
P += [torus("collar", .118, .020, "brass", 32, 10, z=H / 2), torus("c2", .128, .010, "brass", 32, 8, z=H / 2 + .04), torus("c3", .128, .010, "brass", 32, 8, z=H / 2 - .04)]
P += [torus("seat", .575, .018, "brass", 56, 8, z=z) for z in (.118, H - .118)]
frame = join(P, "hourglass_frame")
pivot(frame, 0, 0, H / 2)


def R(z):   # inside radius at height z above the neck; the shader uses the same curve
    t = min(1, abs(z) / 1.79)
    return .062 + (.600 - .062) * (1 - (1 - min(1, t / .80)) ** 1.55) if t < .80 else .600 - .03 * ((t - .80) / .20) ** 2


g = lathe("hourglass_glass", [(R(z) + .012, z) for z in [1.79 * (i / 40) for i in range(-40, 41)]], "glass_hourglass", 56, 180, cap=False)
g.location = (0, 0, H / 2)


def sand(name):
    """Unit sand body: V is height 0..1 up the glass wall, then the cap runs inward with V=2."""
    bm = bmesh.new(); uv = bm.loops.layers.uv.verify(); n, rows, caps = 48, 22, 12
    rings, tags = [], []
    for i in range(rows + 1):
        rings.append([bm.verts.new((math.cos(TAU * k / n), math.sin(TAU * k / n), i / rows)) for k in range(n)]); tags.append((1.0, i / rows))
    for j in range(1, caps + 1):
        q = 1 - j / caps
        rings.append([bm.verts.new((q * math.cos(TAU * k / n), q * math.sin(TAU * k / n), 1.0 + j * 1e-4)) for k in range(n)] if j < caps else [bm.verts.new((0, 0, 1.01))] * n); tags.append((q, 2.0))
    for i in range(len(rings) - 1):
        for k in range(n):
            vs = [rings[i][k], rings[i][(k + 1) % n], rings[i + 1][(k + 1) % n], rings[i + 1][k]]
            tg = [tags[i], tags[i], tags[i + 1], tags[i + 1]]
            if vs[2] is vs[3]: vs, tg = vs[:3], tg[:3]
            f = bm.faces.new(vs)
            for l, t in zip(f.loops, tg): l[uv].uv = t
    return new(name, bm, "sand_flow", 180)


sand("hourglass_sand")
st = lathe("hourglass_stream", [(.024, 0), (.018, .3), (.016, .7), (.020, 1.0)], "sand_stream", 10, 180, cap=False)
export("hourglass")
