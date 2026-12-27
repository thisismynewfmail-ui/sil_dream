class_name Hull
extends StaticBody3D
## Makes its parent mesh solid, using the parent's own triangles (or their convex hull).

@export var convex := true
@export var surf := "plaster"
@export var shiny := false
var _shape: CollisionShape3D


func _ready() -> void:
	set_meta("surf", surf)
	if shiny:
		set_meta("shiny", true)
	var m := get_parent() as MeshInstance3D
	if m == null or m.mesh == null:
		return
	_shape = CollisionShape3D.new()
	_shape.shape = Solid.shape_for(m.mesh, convex)
	add_child(_shape)
	m.visibility_changed.connect(_follow)
	_follow()


## Nothing you cannot see is allowed to be in your way.
func _follow() -> void:
	_shape.set_deferred("disabled", not is_visible_in_tree())


## For things that are built while the game runs.
static func on(m: MeshInstance3D, s: String, cvx := false, polished := false) -> Hull:
	var h := Hull.new()
	h.convex = cvx
	h.surf = s
	h.shiny = polished
	m.add_child(h)
	return h
