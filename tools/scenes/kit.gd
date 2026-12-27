extends RefCounted
## Helpers for the scene builders.

var root: Node3D
var _mesh := {}


const LIB := "res://assets/models/lib/"


## Meshes are saved once under assets/models/lib and shared by every scene that uses them.
func mesh(file: String, node: String) -> Mesh:
	var k := file + "/" + node
	if not _mesh.has(k):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LIB))
		var s: Node = load("res://assets/models/%s.glb" % file).instantiate()
		var all := s.find_children("*", "MeshInstance3D", true, false)
		if s is MeshInstance3D:
			all.append(s)
		for m: MeshInstance3D in all:
			var path := LIB + file + "__" + m.name + ".res"
			ResourceSaver.save(m.mesh, path, ResourceSaver.FLAG_COMPRESS)
			_mesh[file + "/" + m.name] = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
		s.free()
	if not _mesh.has(k):
		push_error("no mesh " + k)
	return _mesh.get(k)


func own(n: Node, parent: Node = null) -> Node:
	(parent if parent else root).add_child(n, true)
	n.owner = root
	return n


func group(name: String, parent: Node = null, pos := Vector3.ZERO) -> Node3D:
	var g := Node3D.new()
	g.name = name
	g.position = pos
	return own(g, parent) as Node3D


func solid(file: String, node: String, pos: Vector3, yaw := 0.0, parent: Node = null, surf := "marble", name := "") -> Solid:
	var s := Solid.new()
	s.name = name if name != "" else node
	s.mesh = mesh(file, node)
	s.surf = surf
	s.position = pos
	s.rotation_degrees.y = yaw
	return own(s, parent) as Solid


func slab(cells: Array[Vector2i], parent: Node = null, name := "Slab", pos := Vector3.ZERO) -> Slab:
	var s := Slab.new()
	s.name = name
	s.position = pos
	s.cells = cells
	s.material = load("res://assets/materials/checker.tres")
	return own(s, parent) as Slab


func pickup(kind: String, pos: Vector3, parent: Node = null, opts := {}) -> Pickup:
	var p := Pickup.new()
	p.name = opts.get("name", "Pickup_" + (opts.get("item", kind) as String))
	p.kind = kind
	p.position = pos
	for k: String in opts:
		if k != "name":
			p.set(k, opts[k])
	return own(p, parent) as Pickup


func paper(id: String, pos: Vector3, yaw: float, parent: Node = null, opts := {}) -> Paper:
	var p := Paper.new()
	p.name = "Note_" + id
	p.note = id
	p.position = pos
	p.rotation_degrees = Vector3(opts.get("tilt", 0.0), yaw, opts.get("roll", 0.0))
	if opts.has("size"):
		p.size = opts.size
	if opts.has("color"):
		p.color = opts.color
	if opts.has("curl"):
		p.curl = opts.curl
	return own(p, parent) as Paper


## A loose object with a collision hull made from its own mesh.
func prop(file: String, node: String, pos: Vector3, mass: float, surf: String, opts := {}, parent: Node = null) -> Prop:
	var p := Prop.new() if not opts.has("script") else (load(opts.script).new() as Prop)
	p.name = opts.get("name", node)
	p.mass = mass
	p.surf = surf
	p.label = opts.get("label", "")
	p.hp = opts.get("hp", 0.0)
	p.position = pos
	p.rotation_degrees = opts.get("rot", Vector3.ZERO)
	own(p, parent)
	var m := MeshInstance3D.new()
	m.name = "Mesh"
	m.mesh = mesh(file, node)
	m.layers = opts.get("layers", 1 << 1)
	if opts.has("material"):
		m.material_override = load("res://assets/materials/%s.tres" % opts.material)
	own(m, p)
	if opts.get("probes", false):
		m.set_instance_shader_parameter("use_probes", 1.0)
	var c := CollisionShape3D.new()
	c.name = "Shape"
	if opts.has("shape"):
		c.shape = opts.shape
		c.position = opts.get("shape_pos", Vector3.ZERO)
	else:
		c.shape = m.mesh.create_convex_shape(true, true)
	own(c, p)
	return p


## Vacuum, one hard sun, and the Earth. `turn` is the (lat, lon, roll) that faces the camera.
func space(earth: Vector3, turn := Vector3(-6.0, 62.0, -24.0)) -> DirectionalLight3D:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/sd_sky.gdshader")
	env.sky.sky_material = sm
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.72, 1.0)
	env.ambient_light_energy = 0.062
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.tonemap_exposure = 1.02
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.5
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.name = "World"
	we.environment = env
	own(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.position = Vector3(0, 30, 0)
	sun.light_color = Color(1.0, 0.965, 0.905)
	sun.light_energy = 2.5
	sun.light_angular_distance = 0.0
	sun.light_specular = 0.55
	sun.shadow_enabled = true
	sun.shadow_blur = 0.55
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_split_1 = 0.07
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.42
	sun.directional_shadow_blend_splits = true
	own(sun)
	var es := DirectionalLight3D.new()       # light off the Earth: faint, blue, from below the horizon
	es.name = "Earthshine"
	es.light_color = Color(0.45, 0.62, 1.0)
	es.light_energy = 0.10
	es.light_specular = 0.4
	es.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	es.light_cull_mask = 0xFFFFF & ~(1 << 2)
	es.transform = Transform3D(Basis.looking_at(-earth), Vector3(0, 20, 0))
	own(es)
	for d: Array in [["Earth", 1414.0, "earth", 160, 80], ["Atmosphere", 1500.0, "atmosphere", 96, 48]]:
		var m := MeshInstance3D.new()
		m.name = d[0]
		var s := SphereMesh.new()
		s.radius = d[1]
		s.height = d[1] * 2
		s.radial_segments = d[3]
		s.rings = d[4]
		m.mesh = s
		m.material_override = load("res://assets/materials/%s.tres" % d[2])
		m.position = earth * 4000.0
		m.layers = 1 << 5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if d[0] == "Earth":
			m.basis = globe(earth, turn.x, turn.y, turn.z)
		own(m)
	return sun


## Turn the globe so (lat, lon) faces the picture's camera, land upper left, open ocean to the right.
func globe(earth: Vector3, lat: float, lon: float, roll: float) -> Basis:
	var la := deg_to_rad(lat)
	var lo := deg_to_rad(lon)
	var d0 := Vector3(-sin(lo) * cos(la), sin(la), -cos(lo) * cos(la))
	var n0 := (Vector3.UP - d0 * d0.y).normalized()
	var e0 := n0.cross(d0)
	var D := -earth
	var N := (Vector3.UP - D * D.y).normalized().rotated(D, deg_to_rad(roll))
	var E := N.cross(D)
	return Basis(E, N, D) * Basis(e0, n0, d0).transposed()


func save(path: String) -> void:
	var ps := PackedScene.new()
	var e := ps.pack(root)
	if e == OK:
		e = ResourceSaver.save(ps, path)
	print("saved " if e == OK else "ERROR saving ", path, "  ", root.find_children("*", "", true, false).size(), " nodes")
