@tool
class_name Paper
extends Area3D
## A page you can read. `note` is an id in notes.gd.

@export var note := ""
@export var size := Vector2(0.09, 0.09)
@export var color := Color(0.98, 0.90, 0.45)
@export var curl := true


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	monitoring = false
	var m := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	for i in n:
		for k in 2:
			for q: Array in ([[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]] if k == 0 else []):
				var x: float = (q[1] - 0.5) * size.x
				var t: float = float(q[0]) / n
				var y := (0.5 - t) * size.y
				var z := 0.002 + (pow(t, 3.0) * size.y * 0.32 if curl else 0.0)
				st.set_uv(Vector2(q[1], t))
				st.add_vertex(Vector3(x, y, z))
	st.generate_normals()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = load("res://assets/textures/scribble.png") if ResourceLoader.exists("res://assets/textures/scribble.png") else null
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.10
	m.material_override = mat
	add_child(m)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(size.x + 0.10, size.y + 0.10, 0.10)
	c.shape = b
	add_child(c)


func use_text(_p: Player) -> String:
	return "Read"


func cursor_shape() -> String:
	return "text"


func use(_p: Player) -> void:
	Game.add_note(note)
	Hud.menu.page(note)
