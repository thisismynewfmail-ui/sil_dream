"""blender -b ../blend/hotel.blend -P preview_hotel.py -- out.png 'x,y,z,tx,ty,tz,fov;...' [spp] [w]"""
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import hotel_lights
a = sys.argv[sys.argv.index("--") + 1:]
sc = bpy.context.scene; hotel_lights.add()
sc.render.engine = "CYCLES"; sc.cycles.samples = int(a[2]) if len(a) > 2 else 48; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 7; sc.cycles.sample_clamp_indirect = 6
w = int(a[3]) if len(a) > 3 else 640; sc.render.resolution_x, sc.render.resolution_y = w, w * 9 // 16
sc.view_settings.view_transform = "Filmic"; sc.view_settings.look = "Medium High Contrast"; sc.view_settings.exposure = .15
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
for i, v in enumerate(a[1].split(";")):
    x = [float(q) for q in v.split(",")]
    cam.location = x[:3]; cam.rotation_euler = (Vector(x[3:6]) - Vector(x[:3])).to_track_quat("-Z", "Y").to_euler(); cam.data.angle = math.radians(x[6] if len(x) > 6 else 85)
    sc.render.filepath = a[0].replace(".png", "%d.png" % i); bpy.ops.render.render(write_still=True)
