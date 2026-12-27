extends RefCounted
## Assembles scenes/hub/hub.tscn, Hotel Radiosity. Godot axes: +X east, -Z north.

const Kit := preload("res://tools/scenes/kit.gd")
const M := 4.6

var k: RefCounted
var root3: Node3D


func run(_tree: SceneTree, _args: Array) -> int:
	seed(7)
	k = Kit.new()
	root3 = Node3D.new()
	root3.name = "Hub"
	k.root = root3
	if ResourceLoader.exists("res://scripts/hub/hub.gd"):
		root3.set_script(load("res://scripts/hub/hub.gd"))
	world()
	mirrors()
	if has_method("furnish"):
		call("furnish")
	var p := Player.new()
	p.name = "Player"
	p.position = Vector3(0, 0.02, 7.6)
	p.can_fall_out = false
	k.own(p)
	k.save("res://scenes/hub/hub.tscn")
	root3.free()
	return 0


func world() -> void:
	var bl := BakedLight.new()
	bl.name = "BakedLight"
	bl.lightmap = load("res://assets/light/hotel.exr")
	k.own(bl)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/sd_void_sky.gdshader")
	env.sky.sky_material = sm
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.45
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.name = "World"
	we.environment = env
	k.own(we)
	var b := Building.new()
	b.name = "Building"
	b.scene = load("res://assets/models/hotel.glb")
	k.own(b)
	var g := MeshInstance3D.new()
	g.name = "Outside"
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 500)
	g.mesh = pm
	g.position.y = -0.4
	var gm := ShaderMaterial.new()
	gm.shader = load("res://assets/shaders/sd_grid.gdshader")
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.own(g)
	for d: Array in [["Atrium", Vector3(0, 5.4, 0), Vector3(19.4, 11.8, 19.4)], ["Reception", Vector3(0, 1.85, -11.85), Vector3(7.6, 3.7, 4.3)], ["Lounge", Vector3(15.7, 1.65, 0), Vector3(11.6, 3.3, 11.0)],
			["Corridor", Vector3(0, M + 1.3, -19.5), Vector3(2.6, 2.6, 20.0)], ["Room1", Vector3(-4.46, M + 1.37, -13.8), Vector3(5.9, 2.75, 5.6)], ["Washroom", Vector3(14.3, 1.35, 8.2), Vector3(5.8, 2.7, 4.8)],
			["Farm", Vector3(-2.7, -3.37, -11.5), Vector3(13.0, 3.25, 8.2)], ["Office", Vector3(-6.65, 1.4, -12.75), Vector3(5.3, 2.8, 3.7)], ["Vestibule", Vector3(0, 1.7, 11.35), Vector3(5.6, 3.4, 2.9)]]:
		var r := ReflectionProbe.new()
		r.name = "Probe" + d[0]
		r.position = d[1]
		r.size = d[2] + Vector3.ONE * 0.1
		r.box_projection = true
		r.interior = true
		r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		r.max_distance = 40.0
		r.cull_mask = 0b10001
		r.intensity = 1.0
		k.own(r)


func mirrors() -> void:
	# the pool
	var w := MeshInstance3D.new()
	w.name = "Water"
	var cm := CylinderMesh.new()
	cm.top_radius = 2.87
	cm.bottom_radius = 2.87
	cm.height = 0.004
	cm.radial_segments = 72
	w.mesh = cm
	w.position.y = 0.16
	w.layers = 1 << 2
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/sd_water.gdshader")
	w.material_override = m
	k.own(w)
	mirror("PoolMirror", Vector3(0, 0.162, 0), Vector3.ZERO, Vector2(2.9, 2.9), m, 0, 26.0)
	glass("DeskMirror", Vector3(0, 2.10, -13.985), 0.0, Vector2(5.0, 1.7), 1)
	glass("WashMirror", Vector3(14.2, 1.69, 10.585), 180.0, Vector2(4.4, 1.18), 2)


func mirror(n: String, pos: Vector3, rot: Vector3, half: Vector2, m: ShaderMaterial, slot: int, dist: float) -> void:
	var p := PlanarMirror.new()
	p.name = n
	p.position = pos
	p.rotation_degrees = rot
	p.half_extents = half
	p.materials = [m] as Array[ShaderMaterial]
	p.slot = slot
	p.max_distance = dist
	p.resolution_scale = 0.6
	k.own(p)


func glass(n: String, pos: Vector3, yaw: float, size: Vector2, slot: int) -> void:
	var q := MeshInstance3D.new()
	q.name = n + "Glass"
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	q.position = pos
	q.rotation_degrees.y = yaw
	q.layers = 1 << 2
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/sd_mirror.gdshader")
	q.material_override = m
	k.own(q)
	var b := StaticBody3D.new()                   # a mirror is a thing, and rays think a great deal of it
	b.name = "Pane"
	b.set_meta("surf", "glass")
	b.set_meta("shiny", true)
	k.own(b, q)
	var c := CollisionShape3D.new()
	c.name = "Shape"
	var bx := BoxShape3D.new()
	bx.size = Vector3(size.x, size.y, 0.012)
	c.shape = bx
	c.position.z = -0.006
	k.own(c, b)
	mirror(n, pos, Vector3(90, yaw, 0), size / 2.0, m, slot, 15.0)


# ------------------------------------------------------------ furnishing
var _use: Node3D
var _props: Node3D


func decor(node: String, pos: Vector3, yaw := 0.0, parent: Node = null, file := "hotelprops", name := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = name if name != "" else node
	m.mesh = k.mesh(file, node)
	m.position = pos
	m.rotation_degrees.y = yaw
	m.layers = 1 << 1
	m.set_instance_shader_parameter("use_probes", 1.0)
	k.own(m, parent)
	if not (node.ends_with("_screen") or node.begins_with("synth_key") or node in ["rt_hand", "breaker_lever"]):
		var h := Hull.new()                       # if you can see it, you can walk into it
		h.name = "Hull"
		h.convex = not node in ["bowl", "synth", "safe_body", "breaker_plate"]
		h.surf = "glass" if node.begins_with("bottle") or node == "bowl" else ("chrome" if node == "mob_sphere" else ("wood" if node.begins_with("picture") or node in ["register", "book"] else ("metal" if node in ["bell", "chute_door", "safe_body", "safe_door", "breaker_plate", "desk_lamp"] else "plastic")))
		h.shiny = node == "mob_sphere"
		k.own(h, m)
	return m


func use(name: String, pos: Vector3, size: Vector3, prompt: String, parent: Node = null, opts := {}) -> Usable:
	var u := Usable.new()
	u.name = name
	u.prompt = prompt
	u.position = pos
	u.rotation_degrees.y = opts.get("yaw", 0.0)
	u.cursor = opts.get("cursor", "hand")
	if opts.get("handless", false):
		u.set_meta("handless", true)
	k.own(u, parent if parent else _use)
	var c := CollisionShape3D.new()
	c.name = "Shape"
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	k.own(c, u)
	return u


func loose(node: String, pos: Vector3, mass: float, surf: String, opts := {}) -> Prop:
	opts.merge({"probes": true, "name": node.capitalize().replace(" ", "")})
	return k.prop("hotelprops", node, pos, mass, surf, opts, _props)


func crt(name: String, node: String, pos: Vector3, yaw: float, parent: Node) -> Node3D:
	var g: Node3D = k.group(name, parent, pos)
	g.rotation_degrees.y = yaw
	decor(node, Vector3.ZERO, 0, g)
	var s := decor(node + "_screen", Vector3(0, 0, 0.0185 if node == "monitor" else 0.0305), 0, g)      # the tube sits proud of its surround
	s.material_override = load("res://assets/materials/crt_screen.tres")
	return g


func door(name: String, node: String, pos: Vector3, yaw: float, opts := {}) -> SwingDoor:
	var d: SwingDoor = (load(opts.get("script", "res://scripts/hub/swing_door.gd")) as GDScript).new()
	d.name = name
	d.mesh = k.mesh("hotelprops", node)
	d.position = pos
	d.rotation_degrees.y = yaw
	for q: String in opts:
		if q != "script":
			d.set(q, opts[q])
	return k.own(d, root3.get_node("Doors")) as SwingDoor


func label(t: String, pos: Vector3, yaw: float, size: float, col: Color, font: String, parent: Node = null) -> void:
	var l := Label3D.new()
	l.name = "Label"
	l.text = t
	l.font = load("res://assets/fonts/%s.ttf" % font)
	l.font_size = 48
	l.pixel_size = size / 48.0
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.position = pos
	l.rotation_degrees.y = yaw
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	k.own(l, parent)


func furnish() -> void:
	_use = k.group("Use")
	_props = k.group("Props")
	k.group("Doors")
	lobby()
	reception()
	upstairs()
	lounge()
	washroom()
	office()
	farm()
	lift()
	people()
	lights()


func lobby() -> void:
	var c: Node3D = k.group("Collection")
	var titles := ["The Colonnade of Hours", "The Crossing", "Temple of the Personal Computer", "The Hall of Faces", "The Access Machine", "The Brain"]
	var i := 0
	for a: float in [240, 180, 120, 60, 0, 300]:
		var p := Plinth.new()
		p.name = "Plinth%d" % (i + 1)
		p.number = i + 1
		p.title = titles[i] if i == 0 else titles[i] + ". Not yet rendered"
		if i == 0:
			p.accepts = PackedStringArray(["acq_hour", "acq_second"])
		var r := deg_to_rad(a)
		p.position = Vector3(4.45 * cos(r), 1.065, -4.45 * sin(r))
		p.rotation.y = atan2(-p.position.x, -p.position.z) + PI      # plate faces outward, to whoever walks up
		k.own(p, c)
		i += 1
	label("BRAIN", Vector3(0, 0.62, 0.70), 0, 0.075, Color(0.55, 0.40, 0.16), "Cinzel-Bold")
	var m: Node3D = k.group("Mobile", null, Vector3(0, 7.6, 0))
	var j := 0
	for n: String in ["mob_sphere", "mob_cube", "mob_cone", "mob_cyl", "mob_torus"]:
		var a := TAU * j / 5.0
		var d := decor(n, Vector3(cos(a) * 3.3, [0.0, 0.7, -0.35, 0.4, -0.1][j], sin(a) * 3.3), 0, m)
		d.scale = Vector3.ONE * 1.25
		j += 1
	use("Vending", Vector3(6.15, 1.1, 6.15), Vector3(1.0, 1.9, 0.6), "Refreshments", null, {"yaw": -135.0})
	label("REFRESHMENTS", Vector3(6.13, 1.88, 6.13), -135, 0.075, Color(1, 0.97, 0.9), "Michroma")
	use("Revolving", Vector3(0, 1.2, 12.6), Vector3(2.2, 2.4, 0.8), "Go outside")
	decor("phone", Vector3(-4.6, 0.735, 8.15), 30)
	decor("handset", Vector3(-4.585, 0.79, 8.10), 30)
	use("Phone", Vector3(-4.6, 0.83, 8.15), Vector3(0.34, 0.26, 0.34), "Pick up the receiver")
	loose("suitcase", Vector3(2.05, 0.01, 10.9), 14.0, "wood", {"label": "the suitcase", "rot": Vector3(0, 80, 0)})
	loose("suitcase_small", Vector3(2.05, 0.01, 11.6), 7.0, "wood", {"label": "the case", "rot": Vector3(0, 100, 0)})
	loose("suitcase", Vector3(2.169, 0.107, 11.029), 14.0, "wood", {"label": "the suitcase", "rot": Vector3(90, 88, 0)})       # fell off the pile before you got here
	loose("vase", Vector3(-8.0, 0.01, -3.7), 3.0, "glass", {"label": "the vase", "hp": 8.0})
	for q: Array in [[0, Vector3(-9.44, 2.35, -1.1), 90.0], [1, Vector3(-6.68, 2.3, -6.68), 45.0], [2, Vector3(6.68, 2.3, -6.68), -45.0]]:
		if q[0] != 0:
			decor("picture_%d" % q[0], q[1], q[2])


func reception() -> void:
	decor("bowl", Vector3(0.65, 1.115, -10.82))
	var h := decor("rt_hand", Vector3(0.63, 1.26, -10.86), 200, _props, "raytracer", "Hand")
	h.rotation_degrees = Vector3(68, 205, 0)
	use("TakeHand", Vector3(0.65, 1.24, -10.82), Vector3(0.42, 0.42, 0.42), "Take the hand", null, {"handless": true})
	decor("bell", Vector3(-0.35, 1.115, -10.74))
	use("Bell", Vector3(-0.35, 1.16, -10.74), Vector3(0.18, 0.16, 0.18), "Ring", null, {"handless": true})
	decor("register", Vector3(-1.02, 1.115, -10.95), 24)
	use("Register", Vector3(-1.02, 1.15, -10.95), Vector3(0.5, 0.12, 0.42), "Read the register", null, {"yaw": 24.0, "cursor": "text"})
	decor("desk_lamp", Vector3(1.72, 1.115, -11.38))
	decor("phone", Vector3(-1.92, 1.115, -11.55), 40)
	decor("handset", Vector3(-1.905, 1.17, -11.60), 40)
	var board := MeshInstance3D.new()               # the architecture is box-mapped; a sign wants its own corners
	board.name = "Directory"
	var bq := QuadMesh.new()
	bq.size = Vector2(0.56, 0.92)
	board.mesh = bq
	board.position = Vector3(3.10, 1.84, -13.929)
	board.material_override = load("res://assets/materials/ht_sign_floors.tres")
	board.layers = 1 << 1
	board.set_instance_shader_parameter("use_probes", 1.0)
	k.own(board)
	use("Rules", Vector3(3.10, 1.84, -13.86), Vector3(0.6, 1.0, 0.12), "Read the directory", null, {"cursor": "text"})
	door("Office", "door_office", Vector3(-3.9, 0.01, -12.21), 90, {"locked": true, "locked_text": "Locked. There is a keypad beside it, and a card: 'Forgotten the code? Ask the gentleman at the bar how bent he is.'"})
	decor("keypad", Vector3(-3.78, 1.38, -12.02), 90)
	use("OfficePad", Vector3(-3.74, 1.38, -12.02), Vector3(0.16, 0.26, 0.10), "Use the keypad", null, {"yaw": 90.0})
	var g := loose("vent_grille", Vector3(-3.775, 0.40, -11.5), 4.0, "metal", {"label": "the grille", "rot": Vector3(0, 90, 0), "script": "res://scripts/hub/grille.gd"})
	g.freeze = true


func upstairs() -> void:
	for i in 6:
		var w := i % 2 == 0
		var z: float = -[13.6, 18.8, 24.0][i / 2]
		door("Room%d" % (i + 1), "door_%d" % (i + 1), Vector3(-1.41 if w else 1.41, M + 0.01, z + (0.55 if w else -0.55)), 90 if w else -90, {"width": 1.10, "height": 2.14, "label": "Open Room %d" % (i + 1), "script": "res://scripts/hub/%s_door.gd" % ("sealed" if i > 0 else "swing")})
		if i > 0:
			use("Knock%d" % (i + 1), Vector3(-1.34 if w else 1.34, M + 1.1, z), Vector3(0.12, 2.0, 1.0), "Knock on %d" % (i + 1))
	var r: Node3D = k.group("Room1")
	crt("Monitor", "monitor", Vector3(-7.10, M + 0.756, -14.75), 90, r)
	decor("pc_case", Vector3(-6.98, M + 0.02, -15.62), 90, r)
	decor("keyboard", Vector3(-6.80, M + 0.757, -14.75), 90, r)
	k.paper("room1_postit", Vector3(-6.885, M + 1.115, -14.62), 90, r, {"size": Vector2(0.075, 0.075), "roll": 6.0})
	k.paper("room1_letter", Vector3(-6.92, M + 0.762, -14.28), 74, r, {"size": Vector2(0.15, 0.20), "tilt": -90.0, "curl": false, "color": Color(0.95, 0.92, 0.84)})
	k.paper("room1_log", Vector3(-6.70, M + 0.758, -15.10), 100, r, {"size": Vector2(0.16, 0.22), "tilt": -90.0, "curl": false, "color": Color(0.92, 0.95, 0.90)})
	loose("ashtray", Vector3(-7.18, M + 0.757, -15.18), 0.6, "glass", {"label": "the ashtray", "hp": 6.0})
	loose("teacup", Vector3(-6.98, M + 0.757, -15.24), 0.3, "enamel", {"label": "the cup", "hp": 3.0})
	use("Bed", Vector3(-3.75, M + 0.62, -15.05), Vector3(1.4, 0.5, 2.1), "Lie down and look at the monitor", null, {"yaw": -17.0})
	use("Chute", Vector3(1.24, M + 1.10, -27.3), Vector3(0.16, 0.7, 0.8), "Laundry. Climb in")
	var cd := decor("chute_door", Vector3(1.29, M + 0.77, -27.3), -90)
	cd.rotation_degrees.x = 0
	for q: Array in [[0, Vector3(-1.285, M + 1.62, -11.9), 90.0], [1, Vector3(1.285, M + 1.62, -17.4), -90.0], [2, Vector3(-1.285, M + 1.62, -22.6), 90.0]]:
		decor("picture_%d" % q[0], q[1], q[2]).scale = Vector3.ONE * 0.62


func lounge() -> void:
	var g: Node3D = k.group("Lounge")
	crt("TV", "tv", Vector3(12.0, 0.565, 5.22), 180, g)
	use("TV", Vector3(12.0, 0.88, 5.10), Vector3(0.8, 0.7, 0.5), "Change the channel")
	use("Jukebox", Vector3(10.62, 0.8, 4.55), Vector3(0.5, 1.5, 1.0), "Play something")
	var s: Node3D = k.group("Synth", g, Vector3(19.5, 0.78, 4.9))
	s.rotation_degrees.y = 180
	decor("synth", Vector3.ZERO, 0, s)
	var ks: Node3D = k.group("Keys", s)
	var x := -0.315
	for i in 25:
		var n := i % 12
		var black := n in [1, 3, 6, 8, 10]
		var m := decor("synth_key_b" if black else "synth_key_w", Vector3(x - 0.022 if black else x, 0.092 if black else 0.085, 0.135 if not black else 0.075), 0, ks, "hotelprops", "K%d" % i)
		m.position.z = 0.02 + (0.0 if black else 0.0)
		m.set_meta("y", m.position.y)
		var u := use("Key%d" % i, Vector3.ZERO, Vector3(0.024 if black else 0.040, 0.05 if black else 0.034, 0.09 if black else 0.15), "Play", _use)
		u.position = s.transform * (m.position + Vector3(0, 0.012 if black else 0.004, 0.050 if black else 0.085))
		if not black:
			x += 0.0445
	use("Menu", Vector3(14.6, 1.16, -3.12), Vector3(0.24, 0.10, 0.30), "Read the menu", null, {"cursor": "text"})
	decor("book", Vector3(14.6, 1.128, -3.12), 12)
	for i in 5:
		loose(["bottle_a", "bottle_b", "bottle_c"][i % 3], Vector3(13.0 + 0.42 * i, 1.125, -3.42), 0.9, "glass", {"label": "the bottle", "hp": 4.0})
	for i in 4:
		loose("tumbler" if i % 2 else "martini", Vector3(16.35 + 0.30 * i, 1.125, -3.22), 0.25, "glass", {"label": "the glass", "hp": 2.0})
	for r in 4:
		for i in 15:
			var n: String = ["bottle_a", "bottle_b", "bottle_c"][(i * 5 + r * 2) % 3]
			decor(n, Vector3(12.95 + 0.38 * i + randf_range(-.05, .05), [0.987, 1.457, 1.897, 2.337][r], -5.33 + randf_range(-.05, .05)), randf() * 360, g)
	loose("teapot", Vector3(16.6, 0.415, 1.6), 0.9, "enamel", {"label": "the teapot", "hp": 6.0, "rot": Vector3(0, 35, 0)})
	for q: Vector3 in [Vector3(16.32, 0.415, 1.32), Vector3(16.95, 0.415, 1.42)]:
		loose("teacup", q, 0.3, "enamel", {"label": "the cup", "hp": 3.0})
	loose("ashtray", Vector3(16.75, 0.415, 1.95), 0.6, "glass", {"label": "the ashtray", "hp": 6.0})
	loose("book", Vector3(16.35, 0.412, 1.85), 0.8, "cloth", {"label": "the book", "rot": Vector3(0, 50, 0)})
	decor("picture_0", Vector3(16.6, 1.75, 5.47), 180)
	door("Washroom", "door_plain", Vector3(14.19, 0.01, 5.65), 180, {"label": "Washroom"})
	label("WC", Vector3(13.7, 2.35, 5.46), 180, 0.13, Color(0.95, 0.80, 0.50), "Limelight")


func washroom() -> void:
	var i := 0
	for x: float in [12.9, 14.2, 15.5]:
		var u := use("Tap%d" % i, Vector3(x, 1.02, 10.40), Vector3(0.34, 0.30, 0.34), "Turn on the tap")
		var w := MeshInstance3D.new()
		w.name = "Water"
		var cm := CylinderMesh.new()
		cm.top_radius = 0.008
		cm.bottom_radius = 0.006
		cm.height = 0.22
		w.mesh = cm
		w.position = Vector3(0, -0.075, -0.06)
		w.material_override = load("res://assets/materials/glass_clear.tres")
		w.visible = false
		k.own(w, u)
		i += 1
	for t: Array in [[0, 15.35], [1, 16.56]]:
		use("Toilet%d" % t[0], Vector3(t[1], 0.62, 6.05), Vector3(0.5, 0.5, 0.45), "Flush")
	use("Dryer", Vector3(11.6, 1.25, 8.6), Vector3(0.26, 0.34, 0.4), "Dry your hand")


func office() -> void:
	var g: Node3D = k.group("Office")
	crt("PC", "monitor", Vector3(-7.72, 0.756, -12.95), 90, g)
	decor("keyboard", Vector3(-7.50, 0.757, -12.95), 90, g)
	decor("pc_case", Vector3(-7.78, 0.02, -11.72), 90, g)
	use("OfficePC", Vector3(-7.62, 0.98, -12.95), Vector3(0.36, 0.42, 0.44), "Read the screen", null, {"cursor": "text"})
	k.paper("office_postit", Vector3(-7.505, 1.10, -12.80), 90, g, {"size": Vector2(0.075, 0.075), "roll": -5.0})
	decor("desk_lamp", Vector3(-7.86, 0.756, -13.45), 20, g)
	decor("safe_body", Vector3(-8.98, 0, -11.32), 90, g)
	var sd := decor("safe_door", Vector3(-8.755, 0.03, -11.09), 90, g, "hotelprops", "SafeDoor")
	sd.position = Vector3(-8.725, 0.03, -11.09)
	use("Safe", Vector3(-8.70, 0.30, -11.32), Vector3(0.14, 0.52, 0.5), "Open the safe")
	var l: Node3D = k.group("SafeLoot", g)
	k.pickup("item", Vector3(-8.35, 0, -11.32), l, {"item": "farm_key", "mesh_node": "it_winding_key", "hidden_until": "never", "lift": 0.45, "show_pad": false, "size": 1.2})
	loose("book", Vector3(-7.62, 0.756, -12.45), 0.8, "cloth", {"label": "the book", "rot": Vector3(0, 20, 0)})


func farm() -> void:
	var g: Node3D = k.group("Farm")
	var names := ["TEXTURES", "RADIOSITY", "SMOOTHING", "GRAVITY", "GUESTS"]
	for i in 5:
		var z := -11.5 + 0.40 - 0.20 * i
		decor("breaker_plate", Vector3(-9.055, -3.62, z), 90, g)
		var l := decor("breaker_lever", Vector3(-9.045, -3.62, z), 0, g, "hotelprops", "Lever%d" % i)
		l.rotation_order = EULER_ORDER_YXZ
		l.rotation_degrees = Vector3(-32, 90, 0)
		use("Lever%d" % i, Vector3(-8.99, -3.62, z), Vector3(0.14, 0.26, 0.17), names[i])
		label(names[i], Vector3(-9.045, -3.82, z), 90, 0.026, Color(0.95, 0.92, 0.80), "PlexSans-Bold", g)
	label("REALITY", Vector3(-9.045, -3.22, -11.5), 90, 0.075, Color(0.95, 0.80, 0.45), "Michroma", g)
	var s: Node3D = k.group("SettingsBox", g, Vector3(2.2, -4.08, -15.10))
	decor("settings_box", Vector3.ZERO, 0, s)
	var sc := decor("settings_screen", Vector3(0, 0, 0.012), 0, s)
	sc.material_override = load("res://assets/materials/crt_screen.tres").duplicate()
	(sc.material_override as ShaderMaterial).set_shader_parameter("mode", 5)
	use("Settings", Vector3(2.2, -3.86, -14.95), Vector3(0.7, 0.5, 0.5), "Render Settings")
	label("RENDER SETTINGS", Vector3(2.2, -3.50, -14.90), 0, 0.055, Color(0.6, 1.0, 0.85), "Michroma", g)
	k.paper("farm_log", Vector3(1.45, -4.07, -14.98), 12, g, {"size": Vector2(0.20, 0.27), "tilt": -90.0, "curl": false, "color": Color(0.94, 0.93, 0.84)})
	k.pickup("antialias", Vector3(-2.6, -5.0, -14.9), g)
	k.pickup("rays", Vector3(0.6, -5.0, -8.0), g)
	loose("suitcase_small", Vector3(-8.5, -4.98, -14.7), 7.0, "wood", {"label": "the case"})
	# the lights on the machines: one per room somebody is thinking about
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.010, 0.010)
	mm.mesh = q
	mm.instance_count = 260
	for i in 260:
		var rk := randi() % 4
		var back := randf() < 0.5
		var p := Vector3(-5.4 + 1.55 * rk + randf_range(-0.55, 0.55), -5.0 + 0.10 + 0.50 * (randi() % 4) + randf_range(0.05, 0.40), -10.432 if back else -12.668)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI if back else 0.0), p))
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Leds"
	mi.multimesh = mm
	mi.layers = 1 << 1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lm := ShaderMaterial.new()
	lm.shader = load("res://assets/shaders/fx_leds.gdshader")
	mi.material_override = lm
	k.own(mi, g)


func lift() -> void:
	var g: Node3D = k.group("Lift")
	for f in 2:
		var y := -5.0 * f
		var fl: Node3D = k.group("Floor%d" % f, g)
		for d: Array in [["A", -11.2725], ["B", -11.8275]]:
			var b := AnimatableBody3D.new()
			b.name = d[0]
			b.sync_to_physics = false
			b.position = Vector3(3.93, y + 0.01, d[1])
			b.rotation_degrees.y = -90
			b.set_meta("z", d[1])
			b.set_meta("surf", "metal")
			k.own(b, fl)
			decor("lift_panel", Vector3.ZERO, 0, b)
			var c := CollisionShape3D.new()
			c.name = "Shape"
			var s := BoxShape3D.new()
			s.size = Vector3(0.545, 2.13, 0.04)
			c.shape = s
			c.position.y = 1.065
			k.own(c, b)
		decor("breaker_plate", Vector3(3.79, y + 1.12, -10.80), -90, g)
		use("LiftCall" if f == 0 else "LiftCallB", Vector3(3.76, y + 1.12, -10.80), Vector3(0.10, 0.24, 0.18), "Call the lift")
		var sf := "" if f == 0 else "2"
		decor("keypad", Vector3(4.52, y + 1.30, -10.745), 180, g)
		use("LiftUp" + sf, Vector3(4.52, y + 1.42, -10.78), Vector3(0.20, 0.09, 0.08), "Floors 1 to 9")
		use("LiftL" + sf, Vector3(4.52, y + 1.32, -10.78), Vector3(0.20, 0.09, 0.08), "Lobby")
		use("LiftB" + sf, Vector3(4.52, y + 1.22, -10.78), Vector3(0.20, 0.09, 0.08), "Basement. Staff only")
	label("LIFT", Vector3(3.785, 2.36, -11.55), -90, 0.12, Color(0.92, 0.74, 0.40), "Limelight")


func people() -> void:
	var g: Node3D = k.group("Guests")
	var l := MrLathe.new()
	l.name = "MrLathe"
	l.position = Vector3(0, 0, -12.15)
	k.own(l, g)
	var i := Ior.new()
	i.name = "Ior"
	i.position = Vector3(16.05, 0.795, -2.40)
	i.rotation_degrees.y = 180
	k.own(i, g)
	loose("martini", Vector3(16.02, 1.125, -3.06), 0.25, "glass", {"label": "his drink", "hp": 2.0})
	var spots: Node3D = k.group("CatSpots")
	var paths: Array[NodePath] = []
	for s: Array in [[Vector3(-2.12, 0.288, 2.14), 215.0], [Vector3(-1.62, 1.116, -11.28), 25.0], [Vector3(16.25, 0.545, 3.24), 180.0], [Vector3(0.75, M, -28.3), 0.0], [Vector3(18.35, 1.122, -3.30), 160.0], [Vector3(3.0, -4.08, -15.05), 0.0]]:
		var m := Marker3D.new()
		m.name = "Spot"
		m.position = s[0]
		m.rotation_degrees.y = s[1]
		k.own(m, spots)
		paths.append(NodePath("../../CatSpots/" + str(m.name)))
	var n := Nurbs.new()
	n.name = "Nurbs"
	n.position = Vector3(-2.12, 0.288, 2.14)
	n.rotation_degrees.y = 215
	n.spots = paths
	k.own(n, g)


## The few real lights, for highlights on things that move. The building ignores them: it has its own.
func lights() -> void:
	var g: Node3D = k.group("Lights")
	var L := func(pos: Vector3, col: Color, e: float, r: float) -> void:
		var o := OmniLight3D.new()
		o.name = "Lamp"
		o.position = pos
		o.light_color = col
		o.light_energy = e
		o.omni_range = r
		o.light_cull_mask = 0b10010
		o.shadow_enabled = false
		k.own(o, g)
	L.call(Vector3(0, 9.0, 0), Color(1.0, 0.95, 0.86), 1.6, 16.0)
	L.call(Vector3(0, 3.2, -11.2), Color(1.0, 0.92, 0.80), 0.7, 6.0)
	L.call(Vector3(15.6, 2.3, -3.0), Color(1.0, 0.82, 0.60), 0.8, 6.0)
	L.call(Vector3(18.6, 1.8, 3.8), Color(1.0, 0.80, 0.56), 0.5, 5.0)
	L.call(Vector3(-4.45, M + 2.5, -13.8), Color(1.0, 0.93, 0.80), 0.9, 6.0)
	L.call(Vector3(-2.0, -2.2, -11.5), Color(0.90, 1.0, 0.92), 0.6, 9.0)
	L.call(Vector3(14.2, 2.4, 9.6), Color(1.0, 0.97, 0.92), 0.5, 5.0)
	# the shaft of light on the empty plinth, for the eye
	var b := MeshInstance3D.new()
	b.name = "Shaft"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 1.25
	cm.height = 9.8
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 48
	b.mesh = cm
	b.position = Vector3(0, 6.2, 0)
	b.layers = 1 << 1
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/fx_shaft.gdshader")
	b.material_override = m
	k.own(b, g)
