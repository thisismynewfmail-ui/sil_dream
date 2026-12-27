extends "res://tools/tests/bot.gd"
## Does the world stop you exactly where it looks as if it should?
## Fires the same rays at the physics space and at the visible triangles, and lists every disagreement.
##   tools/test.sh res://tools/tests/audit_collision.gd hub|area1 [rays]

const TOL := 0.05
const LONG := 14.0

var meshes: Array = []            # {node, tri, inv, aabb}


signal done
var code := 0


func run(t: SceneTree, args: Array) -> Signal:
	_audit(t, args)
	return done


func _audit(t: SceneTree, args: Array) -> void:
	setup(t)
	seed(20031116)
	var hub: bool = args.is_empty() or args[0] == "hub"
	var n := int(args[1]) if args.size() > 1 else 9000
	for f: String in ["arrived", "met_lathe", "has_hand"] if hub else ["a1_arrived", "a1_down", "a1_sun", "a1_glass", "a1_struck"]:
		game.flags[f] = true
	game.scene_path = game.HUB if hub else game.AREA1
	tree.change_scene_to_file(game.scene_path)
	for i in 30:
		await tree.physics_frame
	var L: Node3D = tree.current_scene
	p().set_physics_process(false)
	p().global_position = Vector3(0, -200, 0)
	gather(L)
	await tree.physics_frame
	var space := L.get_world_3d().direct_space_state
	var starts := standing(space, hub)
	var ghost := {}                # hit something you cannot see
	var hollow := {}               # passed through something you can
	var agree := 0
	for i in n:
		var s: Vector3 = starts[randi() % starts.size()]
		var o := s + Vector3(0, [0.25, 0.9, 1.6][i % 3], 0)
		var d := Vector3(randfn(0, 1), randfn(0, 0.55), randfn(0, 1)).normalized()
		var q := PhysicsRayQueryParameters3D.create(o, o + d * LONG, 0b1000011)
		var h := space.intersect_ray(q)
		var pd: float = o.distance_to(h.position) if h else LONG
		var m := cast(o, d)
		if absf(pd - m[0]) < TOL or (pd >= LONG - 0.01 and m[0] >= LONG - 0.01):
			agree += 1
		elif pd < m[0]:
			var k := where(h.collider)
			ghost[k] = ghost.get(k, []) + [[snappedf(m[0] - pd, 0.01), h.position, o]]
		else:
			var k := where(m[1])
			hollow[k] = hollow.get(k, []) + [[snappedf(pd - m[0], 0.01), o + d * m[0], o]]
	print("%d rays from %d standing places against %d meshes: %.2f%% agree within %d mm" % [n, starts.size(), meshes.size(), 100.0 * agree / n, TOL * 1000])
	list("stopped by something invisible", ghost, n)
	list("passed through something visible", hollow, n)
	done.emit()


func where(x: Object) -> String:
	return str(tree.current_scene.get_path_to(x as Node)) if x else "?"


func list(title: String, d: Dictionary, n: int) -> void:
	var ks := d.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return d[a].size() > d[b].size())
	var total := 0
	for k: String in ks:
		total += d[k].size()
	print("%s: %d rays (%.2f%%), %d things" % [title, total, 100.0 * total / n, ks.size()])
	for k: String in ks.slice(0, 26):
		var g: Array = d[k].map(func(x: Array) -> float: return x[0])
		g.sort()
		if OS.has_environment("SPOTS") and d[k].size() < 40:
			print("      ", d[k].slice(0, 40).map(func(x: Array) -> Array: return [x[2].snapped(Vector3.ONE * 0.01), x[1].snapped(Vector3.ONE * 0.01)]))
		print("   %4d  %-52s gap %.2f median %.2f  e.g. %s" % [d[k].size(), k, g[0], g[g.size() / 2], d[k][0][1].snapped(Vector3.ONE * 0.01)])


func gather(L: Node3D) -> void:
	for m: GeometryInstance3D in L.find_children("*", "GeometryInstance3D", true, false):
		if not m.is_visible_in_tree() or not (m.layers & 0b111) or skip(m):
			continue
		if m is MeshInstance3D and m.mesh:
			add(m, m.mesh, m.global_transform)
		elif m is MultiMeshInstance3D and m.multimesh and m.multimesh.mesh and m.name != "Leds":
			for i in m.multimesh.instance_count:
				add(m, m.multimesh.mesh, m.global_transform * m.multimesh.get_instance_transform(i))


func skip(n: Node) -> bool:
	if n is GPUParticles3D or n is Label3D or n.has_meta("no_bounds") or n.has_meta("ghost"):
		return true
	var x := n
	while x:
		if x is Player or x is Enemy or x is Pickup or x is Paper or x is PlanarMirror or x.name in ["Outside", "ShadowFloor", "Draft", "Mobile", "BakedLight", "Shaft", "Water", "hourglass_sand", "hourglass_sand_upper", "hourglass_stream", "Earth", "Atmosphere"]:
			return true
		x = x.get_parent()
	return false


func add(n: Node, mesh: Mesh, t: Transform3D) -> void:
	var tri := mesh.generate_triangle_mesh()
	if tri:
		meshes.append({"node": n, "tri": tri, "inv": t.affine_inverse(), "t": t, "box": (t * mesh.get_aabb()).grow(0.001), "pane": "glass" in str(n.name), "faces": tri.get_faces()})


func cast(o: Vector3, d: Vector3) -> Array:
	var best := LONG
	var who: Node = null
	for m: Dictionary in meshes:
		var box: AABB = m.box
		if not box.has_point(o) and not box.intersects_segment(o, o + d * best):
			continue
		var inv: Transform3D = m.inv
		var ld := (inv.basis * d).normalized()
		var lo := inv * o
		for hop in 8:                       # look past the backs of things: they are not drawn
			var r: Dictionary = (m.tri as TriangleMesh).intersect_ray(lo, ld)
			if not r:
				break
			var f: int = r.face_index * 3       # intersect_ray turns every normal to face the ray, so work out the real one
			var F: PackedVector3Array = m.faces
			if Plane(F[f], F[f + 1], F[f + 2]).normal.dot(ld) > 0.0 and not m.pane:
				lo = r.position + ld * 0.002
				continue
			var w := o.distance_to((m.t as Transform3D) * (r.position as Vector3))
			if w < best:
				best = w
				who = m.node
			break
	return [best, who]


## Places a person could be: random columns, dropped onto whatever holds them, with room for a body.
func standing(space: PhysicsDirectSpaceState3D, hub: bool) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 0b11
	var tops := [2.6, 7.2, -2.2] if hub else [3.0, 12.0]
	for i in 9000:
		var x := randf_range(-10, 21.5) if hub else (randf_range(-44, 104) if i % 2 else randf_range(-2, 12))
		var z := randf_range(-30, 13) if hub else randf_range(-20, 8)
		var top: float = tops[i % tops.size()]
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - 3.6, z), 0b11))
		if h and h.normal.y > 0.7:
			q.transform = Transform3D(Basis(), h.position + Vector3(0, 0.9, 0))
			if space.intersect_shape(q, 1).is_empty():
				out.append(h.position)
	return out
