class_name SelectionBox
extends MeshInstance3D
## The orange corner brackets every 3D program draws round the thing you have selected.

var _im := ImmediateMesh.new()
var _node: Node = null
var _mat := StandardMaterial3D.new()
var _hot := false


func _ready() -> void:
	mesh = _im
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = false
	material_override = _mat
	process_priority = 1100


func show_for(n: Node, hot := false) -> void:
	_node = n
	_hot = hot
	visible = n != null


static func bounds_of(n: Node3D) -> AABB:
	if n.has_method("gizmo_bounds"):
		return n.gizmo_bounds()
	var out := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree() and not m.has_meta("no_bounds"):
			var b := n.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
	return out


func _process(_dt: float) -> void:
	_im.clear_surfaces()
	if _node == null or not is_instance_valid(_node) or not _node is Node3D:
		return
	var n := _node as Node3D
	var b := bounds_of(n).grow(0.03)
	if b.size.length() < 0.01:
		return
	global_transform = Transform3D(n.get_global_transform_interpolated().basis.orthonormalized() if not n.has_method("gizmo_bounds") else n.global_basis.orthonormalized(), n.get_global_transform_interpolated().origin)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := Color(1.0, 0.62, 0.12) * (2.2 if _hot else 1.2)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := cam.global_position.distance_to(n.global_position) * 0.0022 + 0.002
	for i in 8:
		var p := b.position + b.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)
		for ax in 3:
			var dir := Vector3.ZERO
			dir[ax] = -1.0 if (i >> ax) & 1 else 1.0
			var L := clampf(b.size[ax] * 0.24, 0.03, 0.5)
			_bar(p, p + dir * L, w, c)
	_im.surface_end()


func _bar(a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var d := (b - a).normalized()
	var u := (Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).cross(d).normalized() * w * 0.5
	var v := d.cross(u)
	var q := [u + v, u - v, -u - v, -u + v]
	for i in 4:
		var s: Vector3 = q[i]
		var t: Vector3 = q[(i + 1) % 4]
		for p: Vector3 in [a + s, b + s, b + t, a + s, b + t, a + t]:
			_im.surface_set_color(c)
			_im.surface_add_vertex(p)
