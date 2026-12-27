extends Node3D
## Small, bright, short-lived things.

var _add: ShaderMaterial
var _wire: ShaderMaterial
var _quad: QuadMesh
var _shard_mesh: Mesh
var _px_mesh: BoxMesh


func _ready() -> void:
	_add = ShaderMaterial.new()
	_add.shader = load("res://assets/shaders/fx_beam.gdshader")
	_wire = ShaderMaterial.new()
	_wire.shader = load("res://assets/shaders/fx_wire.gdshader")
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, .6, 0), Vector3(-.5, -.35, .05), Vector3(.5, -.3, -.05)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(v)
	_shard_mesh = st.commit()
	_px_mesh = BoxMesh.new()
	_px_mesh.size = Vector3.ONE


func clear() -> void:
	for c in get_children():
		c.queue_free()


func wire_material(col := Color(0.35, 0.95, 1.0), energy := 1.5) -> ShaderMaterial:
	var m: ShaderMaterial = _wire.duplicate()
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("energy", energy)
	return m


## A lit segment between two points, always facing the camera.
func beam(a: Vector3, b: Vector3, col: Color, width := 0.035, life := 0.14, energy := 3.0) -> void:
	var L := a.distance_to(b)
	if L < 0.01:
		return
	var m := MeshInstance3D.new()
	m.mesh = _quad
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: ShaderMaterial = _add.duplicate()
	mat.set_shader_parameter("color", col)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("a", a)
	mat.set_shader_parameter("b", b)
	mat.set_shader_parameter("width", width)
	m.material_override = mat
	m.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	add_child(m)
	var t := create_tween()
	t.tween_method(func(x: float) -> void: mat.set_shader_parameter("energy", x), energy, 0.0, life).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)


func burst(pos: Vector3, dir: Vector3, col: Color, count := 14, speed := 5.0, size := 0.035, life := 0.55, spread := 55.0, shards := false, gravity := -12.0, glow := 1.0) -> void:
	var p := GPUParticles3D.new()
	p.amount = maxi(count, 1)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir if dir.length_squared() > 0.01 else Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = speed * 0.35
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, gravity * Clock.flow, 0)
	pm.damping_min = 0.5
	pm.damping_max = 2.0
	pm.scale_min = size * 0.4
	pm.scale_max = size
	pm.angle_min = -180
	pm.angle_max = 180
	pm.angular_velocity_min = -500
	pm.angular_velocity_max = 500
	pm.particle_flag_rotate_y = true
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	p.process_material = pm
	p.draw_pass_1 = _shard_mesh if shards else _px_mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.2
	m.roughness = 0.3
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	p.material_override = m
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)


func flash(pos: Vector3, col: Color, energy := 3.0, rng := 5.0, life := 0.12) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	add_child(l)
	l.global_position = pos
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, life)
	t.tween_callback(l.queue_free)


const SURF := {
	"marble": [Color(0.75, 0.70, 0.66), "hit_marble"], "granite": [Color(0.80, 0.60, 0.50), "hit_marble"], "metal": [Color(1.0, 0.80, 0.35), "hit_metal"],
	"wood": [Color(0.75, 0.48, 0.25), "hit_wood"], "glass": [Color(0.75, 0.95, 1.0), "hit_glass"], "sand": [Color(0.70, 0.50, 0.42), "hit_soft"],
	"cloth": [Color(0.6, 0.5, 0.5), "hit_soft"], "plastic": [Color(0.85, 0.82, 0.72), "hit_wood"], "plaster": [Color(0.92, 0.88, 0.80), "hit_soft"],
	"silicone": [Color(0.95, 0.72, 0.66), "hit_soft"], "enamel": [Color(0.95, 0.94, 0.88), "hit_enamel"],
}


func impact(pos: Vector3, n: Vector3, surf := "marble", strength := 1.0) -> void:
	var s: Array = SURF.get(surf, SURF.marble)
	burst(pos + n * 0.02, n, s[0], int(8 * strength) + 4, 4.2, 0.030, 0.5, 48.0, surf in ["glass", "enamel"], -12.0, 0.15)
	Audio.play_at(s[1], pos, -4.0, randf_range(0.92, 1.1))


## Anything that dies goes back the way it came: texture, then facets, then wire, then nothing.
func derender(root: Node3D, impulse := Vector3.ZERO, life := 0.9, col := Color(0.35, 0.95, 1.0)) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var g := MeshInstance3D.new()
		g.mesh = mi.mesh
		g.skeleton = NodePath("")
		g.material_override = wire_material(col, 2.0)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.layers = mi.layers
		add_child(g)
		g.global_transform = mi.global_transform
		var drift := impulse * randf_range(0.3, 0.8) + Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1))
		var spin := Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
		var t := create_tween().set_parallel()
		t.tween_property(g, "global_position", g.global_position + drift, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(g, "rotation", g.rotation + spin, life)
		t.tween_method(func(x: float) -> void: (g.material_override as ShaderMaterial).set_shader_parameter("energy", x), 2.0, 0.0, life)
		t.chain().tween_callback(g.queue_free)


## Matter arriving. Wire first, then the solid is drawn in from the top.
func render_in(root: Node3D, life := 1.4, col := Color(0.35, 0.95, 1.0), sound := "render_in") -> void:
	if sound != "" and root.is_inside_tree():
		Audio.play_at(sound, root.global_position, -4.0)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var bb := mi.mesh.get_aabb()
		mi.set_instance_shader_parameter("reveal_y", Vector2(bb.position.y, bb.end.y))
		mi.set_instance_shader_parameter("reveal", 0.0)
		var w := MeshInstance3D.new()
		w.mesh = mi.mesh
		w.material_override = wire_material(col, 0.0)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.layers = mi.layers
		mi.add_child(w)
		var t := mi.create_tween()
		t.tween_method(func(x: float) -> void: (w.material_override as ShaderMaterial).set_shader_parameter("energy", x), 0.0, 1.6, life * 0.25)
		t.tween_method(func(x: float) -> void: mi.set_instance_shader_parameter("reveal", x), 0.0, 1.0, life * 0.75)
		t.tween_method(func(x: float) -> void: (w.material_override as ShaderMaterial).set_shader_parameter("energy", x), 1.6, 0.0, 0.3)
		t.tween_callback(w.queue_free)


func ring(pos: Vector3, radius: float, col: Color, life := 0.6, energy := 2.5) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.94
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 6
	m.mesh = tm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = col * energy
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	add_child(m)
	m.global_position = pos
	m.scale = Vector3.ONE * 0.1
	var t := create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3(radius, 0.3, radius), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, life)
	t.chain().tween_callback(m.queue_free)


## Currency. Drops out of things, thinks about it, then comes to you.
func samples(pos: Vector3, n: int) -> void:
	for i in n:
		var s := SampleOrb.new()
		add_child(s)
		s.global_position = pos + Vector3(randf_range(-.2, .2), randf_range(0, .3), randf_range(-.2, .2))
		s.vel = Vector3(randf_range(-2, 2), randf_range(2, 4), randf_range(-2, 2))
