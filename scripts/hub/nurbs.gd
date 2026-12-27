class_name Nurbs
extends Node3D
## The hotel cat. Her level of detail depends on how much she is loved, and she is never seen moving:
## she only does it while you are not rendering her.

const NAMES := ["12 polygons", "150 polygons", "510 polygons", "2,200 polygons", "smooth"]

@export var spots: Array[NodePath] = []

var strokes := 0
var lod := 0
var _sets: Array[Dictionary] = []
var _t := 0.0
var _purr := 0.0
var _away := 0.0
var _spot := 0
var _zone: Usable
var _loop: AudioStreamPlayer3D
var _look := Vector2.ZERO


func _ready() -> void:
	add_to_group("persist")
	add_to_group("guests")
	var m: Node3D = load("res://assets/models/nurbs.glb").instantiate()
	add_child(m)
	for i in 5:
		var d := {"body": m.get_node("nurbs_body_%d" % i), "head": m.get_node("nurbs_head_%d" % i), "tail": m.get_node("nurbs_tail_%d" % i)}
		_sets.append(d)
	for x: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		x.layers = 1 << 1
		x.set_instance_shader_parameter("use_probes", 1.0)
		if x.name.contains("body") or x.name.contains("head"):
			Hull.on(x, "cloth", true)
	_zone = Usable.box(Vector3(0.36, 0.44, 0.44), Vector3(0, 0.2, 0), "Stroke Nurbs")
	add_child(_zone)
	_zone.used.connect(func(_p: Player) -> void: stroke())
	_show()


func set_present(v: bool) -> void:
	visible = v
	_zone.enabled = v


func _show() -> void:
	for i in 5:
		for k: String in _sets[i]:
			(_sets[i][k] as Node3D).visible = i == lod


func stroke() -> void:
	strokes += 1
	_purr = 6.0
	Audio.play_at("cat_purr" if strokes % 3 else "cat_meow", global_position, -2.0, randf_range(0.95, 1.08))
	if strokes % 3 == 0 and lod < 4:
		lod += 1
		_show()
		Fx.ring(global_position + Vector3(0, 0.15, 0), 0.5, Color(1.0, 0.75, 0.4), 0.6, 0.8)
		Audio.play_at("cat_lod", global_position, -4.0, 1.0 + 0.12 * lod)
		Hud.toast("Nurbs: " + NAMES[lod], "secret" if lod == 4 else "info")
		if lod == 4:
			Game.set_flag("nurbs_smooth")


func _process(dt: float) -> void:
	_t += dt
	_purr = maxf(0.0, _purr - dt)
	var p := Game.player
	if p == null:
		return
	var s := _sets[lod]
	var to := to_local(p.eye_position()) - (s.head as Node3D).position
	var yaw := clampf(atan2(to.x, to.z), -1.1, 1.1)
	var pit := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 0.4)
	if to.length() > 7.0:
		yaw = sin(_t * 0.21) * 0.6
		pit = 0.0
	_look = _look.lerp(Vector2(yaw, pit), 1.0 - exp(-3.0 * dt))
	(s.head as Node3D).rotation = Vector3(_look.y + (0.25 if _purr > 0.0 else 0.0), _look.x, sin(_t * 9.0) * 0.012 * minf(_purr, 1.0))
	(s.tail as Node3D).rotation.y = sin(_t * 1.1) * 0.10
	(s.body as Node3D).scale = Vector3.ONE * (1.0 + sin(_t * (2.0 if _purr <= 0.0 else 5.0)) * 0.006)
	# unwatched for long enough, she is somewhere else
	var seen := p.camera.is_position_in_frustum(global_position + Vector3(0, 0.15, 0)) and p.global_position.distance_to(global_position) < 24.0
	_away = 0.0 if seen else _away + dt
	if _away > 14.0 and spots.size() > 1:
		var n := randi() % spots.size()
		var q := get_node_or_null(spots[n]) as Node3D
		if n != _spot and q and not p.camera.is_position_in_frustum(q.global_position):
			_spot = n
			_away = 0.0
			global_transform = Transform3D(q.global_basis, q.global_position)


func save_state() -> Dictionary:
	return {"strokes": strokes, "lod": lod}


func load_state(d: Dictionary) -> void:
	strokes = d.strokes
	lod = d.lod
	_show()
