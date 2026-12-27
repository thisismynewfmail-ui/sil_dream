class_name SwingDoor
extends AnimatableBody3D
## A door on hinges. The body is the leaf, so it is as solid as it looks, wherever it is in its swing.

signal opened
signal tried_locked

@export var mesh: Mesh
@export var locked := false
@export var locked_text := "Locked"
@export var need_item := ""
@export var label := "Open"
@export var angle := 98.0
@export var both_ways := true
@export var width := 0.98
@export var height := 2.13
@export var surf := "wood"

var is_open := false
var _t := 0.0
var _goal := 0.0
var _rest := 0.0


func _ready() -> void:
	add_to_group("persist")
	sync_to_physics = false
	set_meta("surf", surf)
	collision_layer = 1
	_rest = rotation.y
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.layers = 1 << 1
	m.set_instance_shader_parameter("use_probes", 1.0)
	add_child(m)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(width, height, 0.045)
	c.shape = b
	c.position = Vector3(width / 2, height / 2, 0)
	add_child(c)


func use_text(_p: Player) -> String:
	if is_open:
		return "Close"
	return label


func use(p: Player) -> void:
	if locked:
		if need_item != "" and Game.has(need_item):
			locked = false
			Audio.play_at("door_unlock", global_position, -2.0)
		else:
			Audio.play_at("door_locked", global_position, -4.0)
			Hud.subtitle("", locked_text, 2.5)
			tried_locked.emit()
			return
	swing(not is_open, p.global_position)


func unlock() -> void:
	if locked:
		locked = false
		Audio.play_at("door_unlock", global_position, -2.0)


func swing(open: bool, from := Vector3.INF) -> void:
	is_open = open
	var side := 1.0
	if both_ways and from != Vector3.INF:
		var local := (from - global_position).rotated(Vector3.UP, -_rest)
		side = 1.0 if local.z > 0.0 else -1.0
	if open:
		_goal = deg_to_rad(angle) * side
		opened.emit()
	else:
		_goal = 0.0
	Audio.play_at("door_open" if open else "door_close", global_position + Vector3(0, 1, 0), -3.0)


func _physics_process(dt: float) -> void:
	if absf(_t - _goal) < 0.001:
		return
	var step := move_toward(_t, _goal, dt * (0.6 + 3.4 * clampf(absf(_goal - _t), 0.0, 0.7)))
	var before := global_transform
	rotation.y = _rest + step
	var p := Game.player
	if p:                                    # never sweep the player into a wall: wait for them
		var q := PhysicsShapeQueryParameters3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(width, height, 0.09)
		q.shape = b
		q.transform = global_transform * Transform3D(Basis(), Vector3(width / 2, height / 2, 0))
		q.collision_mask = 1 << 2
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			global_transform = before
			return
	_t = step


func save_state() -> Dictionary:
	return {"open": is_open, "locked": locked, "t": _goal}


func load_state(d: Dictionary) -> void:
	is_open = d.open
	locked = d.locked
	_t = d.t
	_goal = d.t
	rotation.y = _rest + _t
