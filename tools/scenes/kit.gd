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


func save(path: String) -> void:
	var ps := PackedScene.new()
	var e := ps.pack(root)
	if e == OK:
		e = ResourceSaver.save(ps, path)
	print("saved " if e == OK else "ERROR saving ", path, "  ", root.find_children("*", "", true, false).size(), " nodes")
