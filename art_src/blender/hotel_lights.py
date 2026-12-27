"""Every light in the hotel, once: used by the preview, the bake, and exported for the game's moving objects."""
import json, math, os
import bpy
from mathutils import Vector
M = 4.6
WARM, NEU, COOL = (1.0, .80, .56), (1.0, .94, .86), (.82, .93, 1.0)
L = []      # (kind, pos, colour, watts, size, aim/extra)


def P(x, y, z, c=WARM, w=25, r=.06): L.append(("POINT", (x, y, z), c, w, r, None))
def S(x, y, z, tx, ty, tz, c=WARM, w=60, deg=40, r=.05): L.append(("SPOT", (x, y, z), c, w, r, ((tx, ty, tz), deg)))
def A(x, y, z, sx, sy, c=NEU, w=60, up=False): L.append(("AREA", (x, y, z), c, w, 0, (sx, sy, up)))


S(0, 0, 11.3, 0, 0, 0, (1.0, .93, .80), 5200, 13, .25)                          # the shaft of light on nothing
for a in (22.5, 67.5, 112.5, 247.5, 292.5, 337.5):                                # under the gallery
    P(8.3 * math.cos(math.radians(a)), 8.3 * math.sin(math.radians(a)), 4.0, WARM, 34)
for a in (0, 60, 120, 180, 240, 300):                                             # a spot for each plinth
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    S(2.2 * c, 2.2 * s, 9.6, 4.45 * c, 4.45 * s, 1.0, NEU, 420, 14)
for a in (0, -45, -90, -135):                                                     # sheeted alcoves
    P(9.9 * math.cos(math.radians(a)), 9.9 * math.sin(math.radians(a)), 7.0, WARM, 16, .04)
A(-1.7, 11.6, 3.68, 1.3, .6, NEU, 46); A(1.7, 11.6, 3.68, 1.3, .6, NEU, 46); A(0, 13.7, 3.3, 4.6, .12, WARM, 40)
P(1.75, 11.35, 1.42, (1.0, .74, .42), 9, .05)                                     # desk lamp
A(-6.6, 12.7, 2.78, 1.2, .30, COOL, 48); P(-8.2, 13.9, 1.25, (1.0, .74, .42), 7, .04)
A(0, -11.3, 3.38, 1.2, .5, WARM, 26)
for x in (-7.6, -3.1, 1.6): A(x, 11.5, -1.86, .20, 6.0, (.90, 1.0, .90), 120)
P(3.3, 10.6, -2.4, (1.0, .10, .06), 16, .05); P(-7.2, 15.2, -2.5, (1.0, .7, .4), 6, .05)
for y in (11.2, 16.2, 21.4, 26.6):                                                # corridor sconces
    for x in (-1.12, 1.12): P(x, y, M + 1.95, WARM, 12, .05)
for i in range(5): P(13.2 + 1.2 * i, 3.1, 1.86, WARM, 12, .05)                     # bar pendants
A(15.7, 5.18, 3.06, 11.0, .10, (.25, .95, .95), 60, True); A(15.7, -5.18, 3.06, 11.0, .10, (1.0, .25, .55), 60, True); A(21.18, 0, 3.06, .10, 9.6, (.95, .55, .25), 44, True)
P(18.95, -4.45, 1.80, WARM, 20, .08); A(11.9, -5.2, 1.3, .7, .5, (.45, .60, 1.0), 6)
A(14.2, -10.38, 2.48, 4.2, .10, NEU, 52); A(14.6, -8.2, 2.68, .8, .8, COOL, 26)


def add(scale=1.0):
    w = bpy.data.worlds.new("void"); bpy.context.scene.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.46, .50, .66, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.6
    for i, (k, p, c, e, r, x) in enumerate(L):
        d = bpy.data.lights.new("L%d" % i, k); d.color, d.energy = c, e * scale
        o = bpy.data.objects.new("L%d" % i, d); o.location = p; bpy.context.scene.collection.objects.link(o)
        if k == "AREA":
            d.shape, d.size, d.size_y = "RECTANGLE", x[0], x[1]
            if x[2]: o.rotation_euler = (math.pi, 0, 0)
        elif k == "SPOT":
            d.shadow_soft_size, d.spot_size, d.spot_blend = r, math.radians(x[1]), .55
            o.rotation_euler = (Vector(x[0]) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
        else:
            d.shadow_soft_size = r


def dump(path):
    """Godot coordinates: (x, z, -y)."""
    json.dump([{"kind": k, "pos": [p[0], p[2], -p[1]], "color": c, "watts": e, "aim": [x[0][0], x[0][2], -x[0][1]] if k == "SPOT" else None, "deg": x[1] if k == "SPOT" else 0} for k, p, c, e, r, x in L], open(path, "w"), indent=0)
