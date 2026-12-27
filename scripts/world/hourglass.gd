class_name Hourglass
extends Node3D
## Turn it over and what fell, un-falls, for as long as there is sand.

signal flipped
signal running_low
signal ran_out

@export var run_time := 48.0
@export var small := false              # the desk-sized twin at the far end; drives the same sand
@export var master: Hourglass

var left := 0.0                         # seconds of sand still to fall
var turning := false
var _model: Node3D
var _pivot: Node3D
var _sand_u: MeshInstance3D
var _sand_l: MeshInstance3D
var _stream: MeshInstance3D
var _angle := 0.0
var _held := false
var _warned := false
var _hiss: AudioStreamPlayer3D
var _ring: MeshInstance3D
var _h := 1.91


func _ready() -> void:
	add_to_group("persist")
	_pivot = Node3D.new()
	_pivot.position.y = _h
	add_child(_pivot)
	_model = load("res://assets/models/hourglass.glb").instantiate()
	_pivot.add_child(_model)
	_model.position.y = -_h
	_sand_l = _model.find_child("hourglass_sand", true, false)
	_sand_l.position.y = _h
	_sand_u = _sand_l.duplicate()
	_sand_l.get_parent().add_child(_sand_u)
	_sand_u.set_instance_shader_parameter("upper", 1.0)
	_stream = _model.find_child("hourglass_stream", true, false)
	for s: MeshInstance3D in [_sand_l, _sand_u, _stream]:
		s.custom_aabb = AABB(Vector3(-1, -2, -1), Vector3(2, 4, 2))
	var b := StaticBody3D.new()
	b.set_meta("surf", "wood")
	for y: float in [0.05, 3.77]:
		_cyl(b, 0.875, 0.10, Vector3(0, y, 0))
	for k in 4:
		var a := deg_to_rad(45 + 90 * k)
		_cyl(b, 0.055, 3.62, Vector3(cos(a) * 0.745, 1.91, -sin(a) * 0.745))
	add_child(b)
	var g := StaticBody3D.new()
	g.set_meta("surf", "glass")
	_cyl(g, 0.60, 1.05, Vector3(0, 0.66, 0))
	_cyl(g, 0.34, 0.75, Vector3(0, 1.45, 0))
	_cyl(g, 0.34, 0.75, Vector3(0, 2.37, 0))
	_cyl(g, 0.60, 1.05, Vector3(0, 3.16, 0))
	add_child(g)
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.12
	tm.outer_radius = 2.18
	tm.rings = 96
	tm.ring_segments = 8
	_ring.mesh = tm
	_ring.position.y = _h
	_ring.rotation.x = PI / 2
	_ring.set_meta("no_bounds", true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1.0, 0.25, 0.22) * 1.8
	_ring.material_override = mt
	_ring.visible = false
	add_child(_ring)
	if small:
		scale = Vector3.ONE * 0.45
	_levels()


func _cyl(b: Node, r: float, h: float, p: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	c.shape = s
	c.position = p
	b.add_child(c)


func source() -> Hourglass:
	return master if master else self


func _levels() -> void:
	var k := source().left / source().run_time
	_sand_u.set_instance_shader_parameter("level", k)
	_sand_l.set_instance_shader_parameter("level", 1.0 - k)
	_stream.visible = k > 0.0 and not turning
	# the stream reaches from the neck to the top of the heap
	var top := 0.10 + 1.79 * (1.0 - k) * 0.80 * 0.62 + pow(maxf(1.0 - k, 0.0), 0.62) * 0.80 * 0.78 * 0.55
	_stream.position.y = top
	_stream.scale.y = maxf(_h - top, 0.05)
	_stream.set_instance_shader_parameter("flow", clampf(k * 12.0, 0.0, 1.0) * Clock.flow)


func _process(dt: float) -> void:
	if master == null and left > 0.0 and not turning:
		left = maxf(0.0, left - dt * Clock.flow)
		if left < 9.0 and not _warned:
			_warned = true
			running_low.emit()
		if left <= 0.0:
			ran_out.emit()
			if _hiss:
				_hiss.queue_free()
				_hiss = null
	if not turning and not _held:
		_angle = lerpf(_angle, 0.0, 1.0 - exp(-6.0 * dt))
	_pivot.rotation.z = _angle
	_pivot.position.y = _h + sin(clampf(absf(_angle), 0, PI)) * 0.34
	_levels()


func flip() -> void:
	if turning:
		return
	turning = true
	_held = false
	_ring.visible = false
	Audio.play_at("glass_turn", global_position + Vector3(0, 1.5, 0), 0.0)
	var t := create_tween()
	t.tween_property(self, "_angle", PI, 0.35 + 0.8 * (1.0 - _angle / PI)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	turning = false
	_angle = 0.0
	var s := source()
	s.left = s.run_time
	s._warned = false
	Audio.play_at("glass_set", global_position, 0.0)
	if s._hiss == null:
		s._hiss = Audio.loop_on("sand_run", s, -5.0, 3.0, 20.0)
	s.flipped.emit()


func gizmo_begin(_p: Player) -> bool:
	if turning:
		return false
	_held = true
	_ring.visible = true
	return true


func gizmo_drag(rel: Vector2) -> void:
	if turning:
		return
	_angle = clampf(_angle + (absf(rel.x) + absf(rel.y)) * signf(rel.x + rel.y) * 0.0062, 0.0, PI)
	if _angle > PI * 0.55:
		flip()


func gizmo_end() -> void:
	_held = false
	_ring.visible = false


func gizmo_text() -> String:
	var s := source()
	return "Hold and turn over" if s.left <= 0.0 else "%d seconds of sand" % ceili(s.left)


func gizmo_bounds() -> AABB:
	return AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 3.82, 1.8))


func use_text(p: Player) -> String:
	if turning or (p.rig.current and p.rig.current.id == "gizmo"):
		return ""
	return "Turn it over"


func use(_p: Player) -> void:
	flip()


func save_state() -> Dictionary:
	return {"left": left}


func load_state(d: Dictionary) -> void:
	left = d.left
	if left > 0.0:
		flipped.emit.call_deferred()
