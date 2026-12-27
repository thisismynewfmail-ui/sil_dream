extends SceneTree
## Look-dev: reference image 1, rebuilt from the recovered camera.
const V := preload("res://scripts/world/planar_mirror.gd")
const SlabT := preload("res://scripts/world/slab.gd")
var n := 0
var world: Node3D
func kit(g: String, o: String) -> Mesh:
	var s: Node = load("res://assets/models/%s.glb" % g).instantiate()
	var m: Mesh = (s.find_child(o, true, false) as MeshInstance3D).mesh
	s.free()
	return m
func put(m: Mesh, p: Vector3, ry := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.position = p; i.rotation_degrees.y = ry; world.add_child(i); return i
func _initialize() -> void:
	world = Node3D.new(); root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://assets/shaders/sd_sky.gdshader"); env.sky.sky_material = sm
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.62, 0.70, 1.0); env.ambient_light_energy = 0.055
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 5.0; env.tonemap_exposure = 0.95
	env.ssao_enabled = true; env.ssao_radius = 0.6; env.ssao_intensity = 1.6
	var we := WorldEnvironment.new(); we.environment = env; world.add_child(we)
	var sun := DirectionalLight3D.new(); world.add_child(sun)
	var el := deg_to_rad(11.5); var az := deg_to_rad(19.0)
	var dir := Vector3(cos(az) * cos(el), -sin(el), -sin(az) * cos(el))
	sun.look_at_from_position(Vector3.ZERO, dir); sun.light_color = Color(1.0, 0.93, 0.82); sun.light_energy = 2.4
	sun.shadow_enabled = true; sun.directional_shadow_max_distance = 160; sun.directional_shadow_split_1 = 0.08; sun.directional_shadow_split_2 = 0.2; sun.directional_shadow_split_3 = 0.45; sun.shadow_blur = 0.6; sun.light_angular_distance = 0.0
	RenderingServer.global_shader_parameter_set("sd_sun_dir", dir)
	RenderingServer.global_shader_parameter_set("sd_ambient", Color(0.62, 0.70, 1.0) * 0.055)
	var fm: ShaderMaterial = load("res://assets/materials/checker.tres"); var sf: ShaderMaterial = load("res://assets/materials/shadowfloor.tres")
	var c: Array[Vector2i] = []
	c.append_array(SlabT.rect(0, -10, 10, 0)); c.append_array(SlabT.rect(0, -19, 10, -10)); c.append_array(SlabT.rect(0, 0, 10, 7)); c.append_array(SlabT.rect(-26, -10, 0, 0)); c.append_array(SlabT.rect(10, -10, 330, 0))
	var sl := SlabT.new(); sl.material = fm; sl.cells = c; world.add_child(sl)
	var pl := MeshInstance3D.new(); pl.mesh = PlaneMesh.new(); pl.mesh.size = Vector2(500, 500); pl.position.y = -0.012; pl.material_override = sf; pl.layers = 1 << 2; pl.cast_shadow = 0; world.add_child(pl)
	var col := kit("arcade", "hoop_column"); var arch := kit("arcade", "hoop_arch")
	for p: Vector2 in [Vector2(.5, -.5), Vector2(9.5, -.5), Vector2(.5, -9.5), Vector2(9.5, -9.5), Vector2(.5, -18.5), Vector2(9.5, -18.5), Vector2(-8.5, -.5), Vector2(-8.5, -9.5)]: put(col, Vector3(p.x, 0, p.y), randf() * 360)
	put(arch, Vector3(5, 0, -.5)); put(arch, Vector3(5, 0, -9.5)); put(arch, Vector3(.5, 0, -5), 90); put(arch, Vector3(9.5, 0, -5), 90); put(arch, Vector3(5, 0, -18.5)); put(arch, Vector3(-8.5, 0, -5), 90)
	for k in range(1, 36):
		put(col, Vector3(9.5 + 9 * k, 0, -.5), k * 77); put(col, Vector3(9.5 + 9 * k, 0, -9.5), k * 131); put(arch, Vector3(9.5 + 9 * k, 0, -5), 90)
	var ck: Node3D = load("res://assets/models/clock.glb").instantiate(); ck.position = Vector3(4.75, 0, -5.05); ck.rotation_degrees.y = -45; world.add_child(ck)
	ck.get_node("hand_hour").rotation_degrees.z = -2; ck.get_node("hand_min").rotation_degrees.z = -10; ck.get_node("clock_pendulum").rotation_degrees.z = 4
	var hg: Node3D = load("res://assets/models/hourglass.glb").instantiate(); hg.position = Vector3(5, 0, -14.4); hg.rotation_degrees.y = 12; world.add_child(hg)
	var sand: MeshInstance3D = hg.get_node("hourglass_sand"); sand.position.y = 1.91; sand.set_instance_shader_parameter("level", 1.0)
	hg.get_node("hourglass_stream").visible = false
	var sd: Node3D = load("res://assets/models/sundial.glb").instantiate(); sd.position = Vector3(4.5, 0, 4.25); world.add_child(sd)
	sd.get_node("sundial_drum").rotation_degrees.y = 20
	var ed := Vector3(sin(deg_to_rad(30.8)) * cos(deg_to_rad(12.8)), -sin(deg_to_rad(12.8)), -cos(deg_to_rad(30.8)) * cos(deg_to_rad(12.8))) * 4000.0
	var e := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1414; s.height = 2828; s.radial_segments = 160; s.rings = 80; e.mesh = s; e.material_override = load("res://assets/materials/earth.tres"); e.position = ed; e.rotation_degrees = Vector3(38, float(OS.get_environment("EARTH_Y")) if OS.has_environment("EARTH_Y") else 150.0, 14); e.cast_shadow = 0; world.add_child(e)
	var a := MeshInstance3D.new(); var s2 := SphereMesh.new(); s2.radius = 1500; s2.height = 3000; s2.radial_segments = 96; s2.rings = 48; a.mesh = s2; a.material_override = load("res://assets/materials/atmosphere.tres"); a.position = ed; a.cast_shadow = 0; world.add_child(a)
	var cam := Camera3D.new(); world.add_child(cam); cam.fov = 52.6; cam.position = Vector3(-4.31, 4.02, 7.71); cam.rotation_degrees = Vector3(-8.62, -45.03, 0); cam.far = 8000; cam.near = 0.05; cam.cull_mask = 0b110111
	var mir := V.new(); mir.resolution_scale = 1.0; mir.visible_layers = 0b100011; mir.materials = [fm, sf] as Array[ShaderMaterial]; world.add_child(mir)
	root.msaa_3d = Viewport.MSAA_4X; sf.set_shader_parameter("presence", 0.0)
func _process(_d: float) -> bool:
	n += 1
	if n == 3:
		var o := OS.get_environment("SHOT"); root.get_texture().get_image().save_png(o if o != "" else "res://ref1.png"); quit()
	return false
