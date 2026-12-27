@tool
class_name SlabPiece
extends AnimatableBody3D
## A chunk of floor that can move. Pattern, mesh and collision all travel together.

@export var cells: Array[Vector2i] = []         # relative to this node's home position
@export var origin := Vector3.ZERO              # where the pattern was cut from
@export var material: Material


func _ready() -> void:
	set_meta("surf", "marble")
	for c in get_children():
		if c.has_meta("slab"):
			c.free()
	if cells.is_empty():
		return
	var m := MeshInstance3D.new()
	m.mesh = Slab.make_mesh(cells, 0.5)
	m.material_override = material
	m.layers = 1 << 2
	m.set_instance_shader_parameter("carried", 1.0)
	m.set_instance_shader_parameter("carried_from", origin)
	m.set_meta("slab", true)
	add_child(m)
	if not Engine.is_editor_hint():
		var s := CollisionShape3D.new()
		s.shape = m.mesh.create_trimesh_shape()
		s.set_meta("slab", true)
		add_child(s)
