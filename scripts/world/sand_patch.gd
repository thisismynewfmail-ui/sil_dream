class_name SandPatch
extends Area3D
## Spilled time. Everything in it takes longer, including you.

var radius := 2.4
var life := 9.0
var _mesh: MeshInstance3D


static func pour(parent: Node, from: Vector3, r := 2.4) -> void:
	var w := (parent as Node3D).get_world_3d().direct_space_state
	var h := w.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 14.0, 1))
	var y := INF
	if not h.is_empty():
		y = h.position.y
	elif Shadow.at(w, from.x, from.z):
		y = 0.0
	if y == INF:
		return
	var s := SandPatch.new()
	s.radius = r
	parent.add_child(s)
	s.global_position = Vector3(from.x, y + 0.012, from.z)
	Audio.play_at("sand_pour", s.global_position, -3.0)


func _ready() -> void:
	collision_layer = 0
	collision_mask = (1 << 2) | (1 << 3)
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = 1.2
	c.shape = s
	c.position.y = 0.5
	add_child(c)
	_mesh = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * radius * 2.3
	_mesh.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/fx_sandpatch.gdshader")
	m.set_shader_parameter("sand_tex", load("res://assets/textures/sand.jpg"))
	_mesh.material_override = m
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_mesh.rotation.y = randf() * TAU
	create_tween().tween_method(func(x: float) -> void: m.set_shader_parameter("grow", x), 0.0, 1.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _physics_process(dt: float) -> void:
	life -= dt
	if life < 1.5:
		(_mesh.material_override as ShaderMaterial).set_shader_parameter("fade", clampf(life / 1.5, 0.0, 1.0))
	if life <= 0.0:
		queue_free()
		return
	for b in get_overlapping_bodies():
		if b is Player:
			(b as Player).sand(0.3)
		elif "sanded" in b:
			b.sanded = 0.4
