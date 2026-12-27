extends RefCounted
## Assembles scenes/level1/area1.tscn.   godot --headless --path . -s tools/run.gd -- res://tools/scenes/build_area1.gd
## Metres; +X east, -Z north. Measurements of the central cross come from reference image 1.

const Kit := preload("res://tools/scenes/kit.gd")
const HAND := Vector3(-34, 0, -5)
const EARTH_DIR := Vector3(0.4993, -0.2215, -0.8376)

var k: RefCounted
var root3: Node3D


func run(_tree: SceneTree, _args: Array) -> int:
	seed(1993)
	k = Kit.new()
	root3 = Node3D.new()
	root3.name = "Area1"
	k.root = root3
	root3.set_script(load("res://scripts/world/area1.gd"))
	sky()
	cross()
	west()
	beyond()
	north()
	arcade()
	devices()
	enemies()
	props()
	arrival()
	k.save("res://scenes/level1/area1.tscn")
	root3.free()
	return 0


func isle(cx: float, cz: float, r: float, rough := 0.9) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for z in range(int(cz - r) - 2, int(cz + r) + 3):
		for x in range(int(cx - r) - 2, int(cx + r) + 3):
			var d := Vector2(x + 0.5 - cx, z + 0.5 - cz)
			var a := maxf(absf(d.x), absf(d.y)) * 0.62 + d.length() * 0.38
			if a < r - rough + randf() * rough:
				out.append(Vector2i(x, z))
	return out


func hoop(x: float, z0: float, z1: float, parent: Node, along_x := false) -> void:
	var p0 := Vector3(x, 0, z0) if not along_x else Vector3(z0, 0, x)
	var p1 := Vector3(x, 0, z1) if not along_x else Vector3(z1, 0, x)
	column(p0, parent)
	column(p1, parent)
	k.solid("arcade", "hoop_arch", (p0 + p1) / 2, 90 if not along_x else 0, parent, "granite", "Arch")


func column(p: Vector3, parent: Node) -> void:
	k.solid("arcade", "hoop_column", p, randf() * 360, parent, "granite", "Column")


# ------------------------------------------------------------
func sky() -> void:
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
	k.own(we)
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
	k.own(sun)
	var es := DirectionalLight3D.new()       # light off the Earth: faint, blue, from below the horizon
	es.name = "Earthshine"
	es.light_color = Color(0.45, 0.62, 1.0)
	es.light_energy = 0.10
	es.light_specular = 0.4
	es.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	es.light_cull_mask = 0xFFFFF & ~(1 << 2)
	es.transform = Transform3D(Basis.looking_at(-EARTH_DIR), Vector3(0, 20, 0))
	k.own(es)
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
		m.position = EARTH_DIR * 4000.0
		m.layers = 1 << 5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if d[0] == "Earth":
			m.basis = globe(-6.0, 62.0, -24.0)
		k.own(m)


## Turn the globe so (lat, lon) faces the picture's camera, land upper left, open ocean to the right.
func globe(lat: float, lon: float, roll: float) -> Basis:
	var la := deg_to_rad(lat)
	var lo := deg_to_rad(lon)
	var d0 := Vector3(-sin(lo) * cos(la), sin(la), -cos(lo) * cos(la))
	var n0 := (Vector3.UP - d0 * d0.y).normalized()
	var e0 := n0.cross(d0)
	var D := -EARTH_DIR
	var N := (Vector3.UP - D * D.y).normalized().rotated(D, deg_to_rad(roll))
	var E := N.cross(D)
	return Basis(E, N, D) * Basis(e0, n0, d0).transposed()


func cross() -> void:
	var g: Node3D = k.group("Cross")
	var c: Array[Vector2i] = []
	c.append_array(Slab.rect(0, -10, 10, 0))
	c.append_array(Slab.rect(0, -19, 10, -10))
	c.append_array(Slab.rect(0, 0, 10, 7))
	c.append_array(Slab.rect(-27, -10, 0, 0))
	c.append_array(Slab.rect(10, -10, 104, 0))
	k.slab(c, g, "Floor")
	for p: Vector2 in [Vector2(.5, -.5), Vector2(9.5, -.5), Vector2(.5, -9.5), Vector2(9.5, -9.5)]:
		column(Vector3(p.x, 0, p.y), g)
	for a: Array in [[Vector3(5, 0, -.5), 0], [Vector3(5, 0, -9.5), 0], [Vector3(.5, 0, -5), 90], [Vector3(9.5, 0, -5), 90]]:
		k.solid("arcade", "hoop_arch", a[0], a[1], g, "granite", "Arch")
	hoop(-18.5, .5, 9.5, g, true)
	var f := MeshInstance3D.new()
	f.name = "ShadowFloor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 420)
	f.mesh = pm
	f.position = Vector3(20, -0.012, -20)
	f.material_override = load("res://assets/materials/shadowfloor.tres")
	f.layers = 1 << 2
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.own(f)
	var m := PlanarMirror.new()
	m.name = "Mirror"
	m.materials = [load("res://assets/materials/checker.tres"), load("res://assets/materials/shadowfloor.tres")] as Array[ShaderMaterial]
	k.own(m)
	var gr := Grid.new()
	gr.name = "Grid"
	gr.add_to_group("grid", true)
	k.own(gr)


## The west walk and its court: a clock face eighteen metres across, with one enormous hand.
func west() -> void:
	var g: Node3D = k.group("West")
	hoop(-8.5, -.5, -9.5, g)
	hoop(-17.5, -.5, -9.5, g)
	column(Vector3(-26.5, 0, -.5), g)
	k.solid("arcade", "column_stump_c", Vector3(-26.5, 0, -9.5), 40, g, "granite", "Stump")
	var a: Solid = k.solid("arcade", "arch_piece_a", Vector3(-26.5, 0, -5), -90, g, "granite", "ArchStub")
	a.position = Vector3(-26.5, 0, -5)
	var c: Array[Vector2i] = []
	for z in range(-14, 5):
		for x in range(-43, -25):
			var d := Vector2(x + 0.5 - HAND.x, z + 0.5 - HAND.z).length()
			if d < 8.1 + randf() * 0.75 and x < -27:
				c.append(Vector2i(x, z))
	k.slab(c, g, "Court")
	k.solid("hours", "great_hand", HAND, 0, g, "metal", "GreatHand")
	k.solid("hours", "rubble", Vector3(-38.6, -0.05, -10.4), 30, g, "marble", "Rubble")
	k.solid("arcade", "column_stump_a", Vector3(-39.5, 0, -0.5), 70, g, "granite", "Stump")
	k.solid("arcade", "column_stump_b", Vector3(-29.0, 0, 1.2), 160, g, "granite", "Stump")
	k.solid("arcade", "column_drum_a", Vector3(-36.4, 0.265, 1.6), 25, g, "granite", "Drum").rotation_degrees = Vector3(90, 25, 0)


## Everything past the edge of the original frame. It is not there until the light first moves.
func beyond() -> void:
	var g: Node3D = k.group("Beyond")
	g.visible = false
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var L := 29.0
	for d: Array in [["IX", -60.0, 5.0, "IX"], ["XII", 0.0, 5.2, "XII"], ["VI_morning", -120.0, 4.8, "VI"], ["III", 60.0, 4.2, "III"], ["VI_evening", 120.0, 3.6, "VI"]]:
		var a := deg_to_rad(d[1])
		var p := HAND + Vector3(sin(a), 0, -cos(a)) * (L if d[0] != "VI_evening" else 30.5)
		var i: Node3D = k.group(d[0], g)
		k.slab(isle(p.x, p.z, d[2]), i, "Floor")
		# each numeral stands at the back of its island, facing the Hand
		var back := (p - HAND).normalized()
		k.solid("hours", "isle_" + d[3], p + back * (d[2] - 1.5), rad_to_deg(atan2(-back.x, -back.z)), i, "metal", "Numeral")
	var ledge: Node3D = k.group("Ledge", g)
	var lc: Array[Vector2i] = Slab.rect(0, -66, 10, -55)
	lc = lc.filter(func(c: Vector2i) -> bool: return not (c.y < -64 and randf() < 0.55) and not (c.y == -55 and randf() < 0.3))
	k.slab(lc, ledge, "Floor")
	hoop(-59.5, .5, 9.5, ledge, true)
	k.solid("arcade", "column_stump_b", Vector3(1.6, 0, -63.4), 20, ledge, "granite", "Stump")


## The north arcade: 36 m of walkway cut into irregular pieces, hung where they were when the picture stopped.
func north() -> void:
	var u := Unfall.new()
	u.name = "Unfall"
	k.own(u)
	var seeds: Array[Vector2] = []
	for row in 9:
		for col in 2:
			seeds.append(Vector2(2.5 + 5.0 * col + randf_range(-1.1, 1.1), -21.0 - row * 4.0 + randf_range(-0.9, 0.9)))
	var bins := {}
	for c in Slab.rect(0, -55, 10, -19):
		var best := 0
		var bd := INF
		for i in seeds.size():
			var d := seeds[i].distance_to(Vector2(c.x + 0.5, c.y + 0.5))
			if d < bd:
				bd = d
				best = i
		if not bins.has(best):
			bins[best] = [] as Array[Vector2i]
		bins[best].append(c)
	for i: int in bins:
		var cells: Array[Vector2i] = bins[i]
		var o := Vector2i(roundi(seeds[i].x), roundi(seeds[i].y))
		var rel: Array[Vector2i] = []
		for c in cells:
			rel.append(c - o)
		var p := SlabPiece.new()
		p.name = "Piece%02d" % i
		p.cells = rel
		p.origin = Vector3(o.x, 0, o.y)
		p.material = load("res://assets/materials/checker.tres")
		p.position = Vector3(o.x, 0, o.y)
		p.set_meta("order", i)
		p.set_meta("away", fallen(p.position, i))
		k.own(p, u)
	var ord := 2
	for z: float in [-27.5, -36.5, -45.5]:
		for x: float in [0.5, 9.5]:
			stone(u, "hoop_column", Vector3(x, 0, z), 0.0, ord + 2)
		for q: Array in [["arch_piece_a", 4], ["arch_piece_d", 4], ["arch_piece_b", 5], ["arch_piece_c", 5]]:
			stone(u, q[0], Vector3(5, 0, z), 0.0, ord + q[1])
		ord += 5


func stone(u: Node, m: String, pos: Vector3, yaw: float, order: int) -> void:
	var b := AnimatableBody3D.new()
	b.name = m
	b.position = pos
	b.rotation_degrees.y = yaw
	b.set_meta("order", order)
	b.set_meta("surf", "granite")
	b.set_meta("away", fallen(pos, order))
	k.own(b, u)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = k.mesh("arcade", m)
	k.own(mi, b)
	var c := CollisionShape3D.new()
	c.name = "Shape"
	c.shape = mi.mesh.create_trimesh_shape()
	k.own(c, b)


func fallen(p: Vector3, i: int) -> Transform3D:
	var r := Vector3(randf_range(-0.9, 0.9), randf_range(-1.4, 1.4), randf_range(-0.9, 0.9))
	return Transform3D(Basis.from_euler(r), p + Vector3(randf_range(-7, 7), -7.0 - i * 0.9 - randf() * 9.0, randf_range(-6, 5)))


func arcade() -> void:
	var g: Node3D = k.group("Arcade")
	for i in range(1, 11):
		hoop(9.5 + 9.0 * i, -.5, -9.5, g)
	var cap: Node3D = k.group("EndCap")
	k.slab(Slab.rect(104, -10, 330, 0), cap, "Floor")
	var n := 25
	for d: Array in [["Columns", "hoop_column", n * 2], ["Arches", "hoop_arch", n]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = k.mesh("arcade", d[1])
		mm.instance_count = d[2]
		for i in n:
			var x := 9.5 + 9.0 * (11 + i)
			if d[0] == "Columns":
				mm.set_instance_transform(i * 2, Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(x, 0, -.5)))
				mm.set_instance_transform(i * 2 + 1, Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(x, 0, -9.5)))
			else:
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, -5)))
		var mi := MultiMeshInstance3D.new()
		mi.name = d[0]
		mi.multimesh = mm
		k.own(mi, cap)
	var l := LoopArcade.new()
	l.name = "LoopArcade"
	k.own(l)
	var odd: Node3D = k.group("LoopOdd")
	var l5: Node3D = k.group("Lap5", odd)
	k.solid("arcade", "column_drum_b", Vector3(88.2, 0.265, -3.4), 0, l5, "granite", "Drum").rotation_degrees = Vector3(90, 60, 0)
	var l8: Node3D = k.group("Lap8", odd)
	k.paper("c_loop", Vector3(90.18, 1.5, -.5), -90, l8, {"size": Vector2(0.16, 0.16)})
	var l12: Node3D = k.group("Lap12", odd)
	k.paper("c_loop12", Vector3(90.18, 1.5, -9.5), -90, l12, {"size": Vector2(0.16, 0.16)})
	k.pickup("item", Vector3(88.0, 0, -5), l12, {"item": "prim_torus", "mesh_node": "prim_torus", "hidden_until": "never", "size": 1.3})
	for q: Node3D in [l5, l8, l12]:
		q.visible = false
	l12.process_mode = Node.PROCESS_MODE_DISABLED
	# the way out: a hotel door with nothing behind it
	var ex: Node3D = k.group("Exit", null, Vector3(100, 0, -5))
	ex.rotation_degrees.y = -90
	ex.visible = false
	ex.process_mode = Node.PROCESS_MODE_DISABLED
	k.solid("hours", "door_frame", Vector3.ZERO, 0, ex, "wood", "Frame")
	k.solid("hours", "door_leaf", Vector3(-0.505, 0, 0), 0, ex, "wood", "Leaf")
	var u := Usable.new()
	u.name = "Use"
	u.prompt = "Leave the picture"
	k.own(u, ex)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.1, 2.1, 0.5)
	cs.shape = b
	cs.position.y = 1.05
	k.own(cs, u)
	var li := OmniLight3D.new()
	li.name = "Lamp"
	li.position = Vector3(0, 2.7, 0.8)
	li.light_color = Color(1.0, 0.25, 0.16)
	li.light_energy = 0.8
	li.omni_range = 5
	li.light_cull_mask = 0xFFFFF & ~(1 << 2)
	k.own(li, ex)


func devices() -> void:
	var s := Sundial.new()
	s.name = "Sundial"
	s.position = Vector3(4.5, 0, 4.25)
	s.sun = root3.get_node("Sun")
	k.own(s)
	var h := Hourglass.new()
	h.name = "Hourglass"
	h.position = Vector3(5, 0, -14.4)
	h.rotation_degrees.y = 12
	h.run_time = 45.0
	k.own(h)
	var gf := Grandfather.new()
	gf.name = "Grandfather"
	gf.position = Vector3(4.75, 0, -5.05)
	gf.rotation_degrees.y = -45
	k.own(gf)
	var t := Hourglass.new()
	t.name = "Twin"
	t.position = Vector3(7.6, 0, -58.2)
	t.small = true
	t.master = h
	k.own(t, root3.get_node("Beyond/Ledge"))


func enemies() -> void:
	var g: Node3D = k.group("Enemies")
	for i in 12:                                # a congregation, one to an hour, facing the Hand
		if i in [3, 9]:                         # the way in and the way through
			continue
		var a := TAU * i / 12.0
		var t := Tock.new()
		t.name = "Tock%d" % i
		t.position = Vector3(floorf(HAND.x + sin(a) * 5.7) + 0.5, 0, floorf(HAND.z - cos(a) * 5.7) + 0.5)
		t.rotation.y = atan2(HAND.x - t.position.x, HAND.z - t.position.z)
		t.awake = true
		k.own(t, g)
	for p: Vector3 in [Vector3(-15.5, 0, -6.5), Vector3(-21.5, 0, -2.5)]:
		var t := Tock.new()
		t.name = "TockWalk"
		t.position = p
		t.rotation.y = randf() * TAU
		t.awake = true
		k.own(t, g)
	var b: Node = root3.get_node("Beyond")
	for d: Array in [["IX", Vector3(-59.5, 0, -17.5)], ["IX", Vector3(-57.5, 0, -21.5)], ["XII", Vector3(-35.5, 0, -33.5)], ["XII", Vector3(-31.5, 0, -35.5)], ["XII", Vector3(-33.5, 0, -31.5)]]:
		var t := Tock.new()
		t.name = "Tock"
		t.position = d[1]
		t.awake = true
		k.own(t, b.get_node(d[0]))
	for i in 3:
		var f := Fugit.new()
		f.name = "Fugit%d" % i
		f.position = Vector3(-3 + 8 * i, 5.5 + i, -24 - 9 * i)
		f.add_to_group("glass_fugits", true)
		f.visible = false
		f.process_mode = Node.PROCESS_MODE_DISABLED
		k.own(f, g)
	var w := Understudy.new()                   # line 211: there is somebody in the floor
	w.name = "Watcher"
	w.position = Vector3(2.6, 0, -11.6)
	w.passive = true
	k.own(w)


func props() -> void:
	var g: Node3D = k.group("Props")
	for d: Array in [["numeral_V", Vector3(-6.2, 0.62, -7.6), 12], ["numeral_X", Vector3(-19.6, 0.62, -8.2), -30], ["numeral_I", Vector3(-12.4, 0.12, -2.1), 70], ["numeral_I", Vector3(-30.8, 0.62, 0.8), 20]]:
		var flat: bool = (d[1] as Vector3).y < 0.3
		k.prop("arcade", d[0], d[1], 70.0, "metal", {"label": "the numeral", "rot": Vector3(-90 if flat else 0, d[2], 0), "name": "Numeral"}, g)
	for d: Array in [["floor_cube_grey", Vector3(-24.2, 0.26, -8.0), 8], ["floor_cube_rust", Vector3(-23.0, 0.26, -8.6), 40], ["floor_cube_grey", Vector3(-23.7, 0.77, -8.3), 25], ["floor_cube_rust", Vector3(-41.0, 0.26, -6.5), 12]]:
		k.prop("arcade", d[0], d[1], 160.0, "marble", {"label": "the block", "rot": Vector3(0, d[2], 0), "name": "Block"}, g)
	for p: Vector3 in [Vector3(-10.6, 0.09, -8.7), Vector3(-25.2, 0.09, -1.4), Vector3(-37.8, 0.09, -11.2)]:
		k.prop("pickups", "egg_timer", p, 1.2, "glass", {"label": "the egg timer", "hp": 6.0, "script": "res://scripts/interact/egg_timer.gd", "name": "EggTimer"}, g)
	for p: Vector3 in [Vector3(-20.4, 0.12, -1.0), Vector3(-29.6, 0.12, -9.4)]:
		k.prop("pickups", "alarm_clock", p, 1.6, "metal", {"label": "the alarm clock", "hp": 14.0, "script": "res://scripts/interact/alarm_clock.gd", "name": "AlarmClock", "rot": Vector3(0, 40, 0)}, g)
	# --- section one's supplies
	k.pickup("weapon", Vector3(-6.5, 0, -5.0), g, {"item": "raytracer", "mesh_file": "raytracer", "mesh_node": "rt_body", "size": 2.4, "lift": 0.9})
	k.pickup("weapon", Vector3(4.5, 0.45, 5.35), g, {"item": "gizmo", "mesh_file": "gizmo", "mesh_node": "gz_body,gz_arrows", "size": 2.2, "lift": 0.85, "glow": Color(0.5, 0.7, 1.0), "hidden_until": "a1_down"})
	k.pickup("rays", Vector3(-13.0, 0, -8.6), g)
	k.pickup("rays", Vector3(-28.6, 0, -12.0), g)
	k.pickup("antialias", Vector3(-24.6, 0, -1.6), g)
	k.pickup("antialias_small", Vector3(8.6, 0, -11.2), g, {"hidden_until": "a1_down"})
	k.pickup("rays", Vector3(1.2, 0, -17.6), g, {"hidden_until": "a1_down"})
	k.pickup("rays", Vector3(22.0, 0, -8.6), g, {"hidden_until": "a1_down"})
	k.pickup("antialias", Vector3(31.0, 0, -1.6), g, {"hidden_until": "a1_down"})
	k.pickup("item", Vector3(-39.5, 1.32, -0.5), g, {"item": "prim_cylinder", "mesh_node": "prim_cylinder", "show_pad": false, "lift": 0.35})
	k.pickup("item", Vector3(-41.4, 0, -9.0), g, {"item": "prim_cube", "mesh_node": "prim_cube"})
	var b: Node3D = root3.get_node("Beyond")
	var at := func(n: String, off: Vector3) -> Vector3:
		var a := deg_to_rad({"IX": -60.0, "XII": 0.0, "VI_morning": -120.0, "III": 60.0, "VI_evening": 120.0}[n])
		var r := 30.5 if n == "VI_evening" else 29.0
		var f := Vector3(sin(a), 0, -cos(a))
		var s := Vector3(-f.z, 0, f.x)
		return HAND + f * (r + off.z) + s * off.x + Vector3(0, off.y, 0)
	k.pickup("item", at.call("IX", Vector3(0, 0, 1.2)), b.get_node("IX"), {"item": "winding_key", "mesh_node": "it_winding_key", "size": 2.0})
	k.pickup("rays", at.call("IX", Vector3(-2.6, 0, 0.2)), b.get_node("IX"))
	k.pickup("antialias", at.call("IX", Vector3(2.6, 0, 0.6)), b.get_node("IX"))
	k.pickup("weapon", at.call("XII", Vector3(0, 0, 1.0)), b.get_node("XII"), {"item": "tessellator", "mesh_file": "tessellator", "mesh_node": "ts_body", "size": 2.0, "lift": 0.9, "glow": Color(0.4, 1.0, 0.8)})
	k.pickup("tris", at.call("XII", Vector3(-2.4, 0, 0.0)), b.get_node("XII"))
	k.pickup("tris", at.call("XII", Vector3(2.4, 0, 0.4)), b.get_node("XII"))
	k.pickup("item", at.call("XII", Vector3(0.6, 0, 4.4)), b.get_node("XII"), {"item": "prim_cone", "mesh_node": "prim_cone"})
	k.pickup("item", at.call("VI_morning", Vector3(0, 0, 1.2)), b.get_node("VI_morning"), {"item": "prim_sphere", "mesh_node": "prim_sphere"})
	k.pickup("antialias", at.call("VI_morning", Vector3(-2.3, 0, 0.2)), b.get_node("VI_morning"))
	k.pickup("rays", at.call("VI_morning", Vector3(2.3, 0, 0.2)), b.get_node("VI_morning"))
	k.pickup("tris", at.call("III", Vector3(-1.2, 0, 0.6)), b.get_node("III"))
	k.pickup("antialias_small", at.call("III", Vector3(1.4, 0, 0.4)), b.get_node("III"))
	k.pickup("rays", at.call("VI_evening", Vector3(-1.2, 0, 0.0)), b.get_node("VI_evening"))
	k.pickup("antialias", at.call("VI_evening", Vector3(1.2, 0, 0.0)), b.get_node("VI_evening"))
	var l: Node3D = b.get_node("Ledge")
	k.pickup("item", Vector3(5, 0, -61.8), l, {"item": "pendulum", "mesh_file": "clock", "mesh_node": "clock_pendulum", "size": 0.8, "lift": 1.65})
	k.pickup("rays", Vector3(2.0, 0, -58.4), l)
	k.pickup("antialias", Vector3(8.3, 0, -62.8), l)
	k.pickup("item", Vector3(5, 8.95, -59.5), l, {"item": "missing_second", "mesh_node": "it_missing_second", "show_pad": false, "lift": 0.45, "size": 1.6, "glow": Color(1.0, 0.3, 0.2)})
	k.paper("c_second", Vector3(1.0, 1.55, -59.18), 0, l, {"size": Vector2(0.15, 0.15)})
	k.paper("c_glass", Vector3(9.18, 1.5, -18.5), -90, g, {"size": Vector2(0.15, 0.15)})
	k.paper("c_ground", Vector3(-8.5, 1.45, -0.80), 180, g, {"size": Vector2(0.15, 0.15)})
	k.paper("c_shadow", Vector3(9.5, 1.45, -9.20), 0, g, {"size": Vector2(0.15, 0.15)})
	k.paper("c_ray", Vector3(-7.4, 0.012, -4.2), 20, g, {"size": Vector2(0.17, 0.17), "tilt": -90, "curl": false})
	k.paper("c_tocks", Vector3(-17.5, 1.45, -9.20), 0, g, {"size": Vector2(0.15, 0.15)})
	k.paper("c_figure", Vector3(5.62, 1.30, -14.98), 192, g, {"size": Vector2(0.15, 0.15)})


## The pillar the picture was taken from, and the blocks that let you down off it.
func arrival() -> void:
	k.solid("arcade", "spawn_pillar", Vector3(-4.31, 2.35, 7.71), 0, null, "granite", "Pillar").outside = true
	k.solid("arcade", "tripod", Vector3(-4.75, 2.35, 8.15), 30, null, "wood", "Tripod").outside = true
	var g: Node3D = k.group("Steps")
	var a := Vector3(-5.0, 1.95, 5.6)
	for i in 7:
		var s: Solid = k.solid("arcade", "floor_cube_grey" if i % 2 == 0 else "floor_cube_rust", a + Vector3(-0.12 * i, -0.305 * i, -0.86 * i), randf_range(-9, 9), g, "marble", "Block%d" % i)
		s.visible = false
		s.outside = true
	var p := Player.new()
	p.name = "Player"
	p.position = Vector3(-4.31, 2.37, 7.71)
	k.own(p)
