@tool
class_name Solid
extends StaticBody3D
## Static scenery. Its collision is made from the very mesh you see, once per mesh, and shared.

@export var mesh: Mesh:
	set(v):
		mesh = v
		if is_inside_tree():
			_build()
@export var surf := "marble"
@export var shiny := -1                 # -1 decide from surface, 0 no, 1 yes
@export var convex := false
@export var casts := true
## Things the picture does not know about (the pillar you stood on) neither cast shadows nor hold any.
@export var outside := false
@export var material: Material
@export_flags_3d_render var render_layers := 1

static var _shapes := {}


static func shape_for(m: Mesh, cvx := false) -> Shape3D:
	var k := [m, cvx]
	if not _shapes.has(k):
		_shapes[k] = m.create_convex_shape(true, true) if cvx else m.create_trimesh_shape()
	return _shapes[k]


func _ready() -> void:
	set_meta("surf", surf)
	if outside:
		collision_layer = 1 << 6
	if shiny >= 0:
		set_meta("shiny", shiny == 1)
	_build()


func _build() -> void:
	for c in get_children():
		if c.has_meta("solid"):
			c.free()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.layers = render_layers
	if material:
		mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts and not outside else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("solid", true)
	add_child(mi)
	if Engine.is_editor_hint():
		return
	var cs := CollisionShape3D.new()
	cs.shape = shape_for(mesh, convex)
	cs.set_meta("solid", true)
	add_child(cs)


func visual() -> MeshInstance3D:
	for c in get_children():
		if c is MeshInstance3D:
			return c
	return null
