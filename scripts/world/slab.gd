@tool
class_name Slab
extends StaticBody3D
## A checkerboard platform made of one-metre marble cells. The mesh and the collision are
## the same triangles, built from `cells`, so what you see is exactly what you stand on.

@export var cells: Array[Vector2i] = []:
	set(v):
		cells = v
		if is_inside_tree():
			rebuild()
@export var thickness := 0.5
@export var material: Material


static func rect(x0: int, z0: int, x1: int, z1: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for z in range(z0, z1):
		for x in range(x0, x1):
			out.append(Vector2i(x, z))
	return out


static func make_mesh(list: Array[Vector2i], t: float) -> ArrayMesh:
	var set := {}
	for c in list:
		set[c] = true
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nn: Vector3) -> void:
		var i := v.size()
		v.append_array([a, b, c, d])
		n.append_array([nn, nn, nn, nn])
		idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	for c: Vector2i in set:
		var x := float(c.x)
		var z := float(c.y)
		quad.call(Vector3(x, 0, z), Vector3(x + 1, 0, z), Vector3(x + 1, 0, z + 1), Vector3(x, 0, z + 1), Vector3.UP)
		quad.call(Vector3(x, -t, z + 1), Vector3(x + 1, -t, z + 1), Vector3(x + 1, -t, z), Vector3(x, -t, z), Vector3.DOWN)
		if not set.has(c + Vector2i(-1, 0)):
			quad.call(Vector3(x, 0, z), Vector3(x, 0, z + 1), Vector3(x, -t, z + 1), Vector3(x, -t, z), Vector3.LEFT)
		if not set.has(c + Vector2i(1, 0)):
			quad.call(Vector3(x + 1, 0, z + 1), Vector3(x + 1, 0, z), Vector3(x + 1, -t, z), Vector3(x + 1, -t, z + 1), Vector3.RIGHT)
		if not set.has(c + Vector2i(0, -1)):
			quad.call(Vector3(x + 1, 0, z), Vector3(x, 0, z), Vector3(x, -t, z), Vector3(x + 1, -t, z), Vector3.FORWARD)
		if not set.has(c + Vector2i(0, 1)):
			quad.call(Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1), Vector3(x + 1, -t, z + 1), Vector3(x, -t, z + 1), Vector3.BACK)
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _ready() -> void:
	add_to_group("slabs")
	rebuild()


func rebuild() -> void:
	for c in get_children():
		if c.has_meta("slab"):
			c.free()
	if cells.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = make_mesh(cells, thickness)
	mi.material_override = material
	mi.layers = 1 << 2            # mirror surfaces do not appear in their own reflection
	mi.set_meta("slab", true)
	add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape()
	cs.set_meta("slab", true)
	add_child(cs)
