extends RefCounted
## Assembles scenes/main.tscn, the title.   godot --headless --path . -s tools/run.gd -- res://tools/scenes/build_title.gd

const Kit := preload("res://tools/scenes/kit.gd")


func run(_tree: SceneTree, _args: Array) -> int:
	seed(12)
	var k := Kit.new()
	var r := Node3D.new()
	r.name = "Title"
	k.root = r
	r.set_script(load("res://scripts/ui/title.gd"))
	var sun: DirectionalLight3D = k.space(Vector3(0.30, -0.235, -0.925).normalized(), Vector3(8.0, 20.0, -20.0))
	sun.directional_shadow_max_distance = 60.0
	var dir := Vector3(0.50, -0.62, -0.60).normalized()
	sun.basis = Basis.looking_at(dir)
	r.set("sun_dir", dir)
	var cells: Array[Vector2i] = []
	for z in range(-9, 13):
		for x in range(-12, 13):
			var d := Vector2(x + 0.5, (z + 0.5) * 1.05).length()
			if d < 9.6 + randf() * 1.6 or (z >= 0 and absf(x + 0.5) < 9.0 - 0.2 * z):
				cells.append(Vector2i(x, z))
	k.slab(cells, null, "Floor")
	var m := PlanarMirror.new()
	m.name = "Mirror"
	m.materials = [load("res://assets/materials/checker.tres")] as Array[ShaderMaterial]
	k.own(m)
	var g: Node3D = k.group("Letters")
	var pk: Node = load("res://assets/models/title.glb").instantiate()
	for q: MeshInstance3D in pk.find_children("*", "MeshInstance3D", true, false):
		var i := MeshInstance3D.new()
		i.name = q.name
		i.mesh = k.mesh("title", q.name)
		i.position = q.position
		i.layers = 1 << 1
		k.own(i, g)
	pk.free()
	for x: float in [-7.5, 7.5]:
		k.solid("arcade", "hoop_column", Vector3(x, 0, -5.5), 0, null, "granite", "Column")
	k.solid("arcade", "column_stump_b", Vector3(-8.2, 0, 1.6), 50, null, "granite", "Stump")
	var s := MeshInstance3D.new()
	s.name = "Sphere"
	var sm := SphereMesh.new()
	sm.radius = 0.62
	sm.height = 1.24
	sm.radial_segments = 96
	sm.rings = 48
	s.mesh = sm
	s.position = Vector3(5.6, 0.62, 2.3)
	s.layers = 1 << 1
	s.material_override = load("res://assets/materials/chrome.tres")
	k.own(s)
	var p := ReflectionProbe.new()
	p.name = "Probe"
	p.position = Vector3(1.0, 1.6, 3.2)
	p.size = Vector3(40, 24, 40)
	p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	p.cull_mask = 0b100111
	p.max_distance = 6000.0
	k.own(p)
	var c := Camera3D.new()
	c.name = "Camera"
	c.position = Vector3(0, 1.5, 13.0)
	c.fov = 40.0
	c.far = 8000.0
	c.cull_mask = 0b110111
	k.own(c)
	k.save("res://scenes/main.tscn")
	r.free()
	return 0
