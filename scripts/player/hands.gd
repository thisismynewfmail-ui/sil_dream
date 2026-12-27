class_name Hands
extends Node
## Carrying things. Bare-handed up to 25 kg; the Gizmo borrows this with a longer, stronger arm.

const BARE := 25.0

var player: Player
var held: Prop = null
var distance := 1.45
var by_gizmo := false
var spin := Basis()
var _stuck := 0.0


func strength() -> float:
	return BARE


func grab(p: Prop, gizmo := false, dist := 1.45) -> void:
	if held or p.held:
		return
	held = p
	by_gizmo = gizmo
	distance = dist
	_stuck = 0.0
	spin = Basis(Vector3.UP, -player.yaw) * p.global_basis.orthonormalized()
	p.picked_up()
	p.add_collision_exception_with(player)
	if not gizmo:
		player.rig.lower(true)
	Audio.play("grab", -8.0)


func drop(v := Vector3.ZERO) -> void:
	if held == null:
		return
	var p := held
	held = null
	if is_instance_valid(p):
		p.remove_collision_exception_with(player)
		p.let_go(v if v != Vector3.ZERO else p.linear_velocity.limit_length(3.0))
	if not by_gizmo:
		player.rig.lower(false)


func throw(force: float) -> void:
	if held == null:
		return
	var p := held
	var v := player.aim() * force / clampf(sqrt(p.mass) * 0.32, 0.8, 5.0) + player.velocity * 0.4
	drop(v)
	p.thrown_by_player = true
	p.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
	Audio.play("throw", -6.0, randf_range(0.94, 1.06))


func _unhandled_input(e: InputEvent) -> void:
	if held and not by_gizmo and not player.locked and e.is_action_pressed("fire"):
		throw(13.0)
		get_viewport().set_input_as_handled()


func _physics_process(dt: float) -> void:
	if held == null:
		return
	if not is_instance_valid(held):
		held = null
		if not by_gizmo:
			player.rig.lower(false)
		return
	var reach := distance + held.size * 0.25
	var goal := player.eye_position() + player.aim() * reach - Vector3(0, 0.12, 0)
	var d := goal - held.global_position
	var want := d * (14.0 if by_gizmo else 16.0)
	held.linear_velocity = held.linear_velocity.lerp(want.limit_length(16.0), 1.0 - exp(-22.0 * dt))
	var target := Basis(Vector3.UP, player.yaw) * spin
	var q := (target * held.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var ax := q.get_axis()
	held.angular_velocity = ax * minf(q.get_angle() * 14.0, 12.0) if q.get_angle() > 0.004 else Vector3.ZERO
	_stuck = _stuck + dt if d.length() > 1.1 else 0.0
	if _stuck > 0.45 or d.length() > 6.0:
		drop()


func rotate_held(rel: Vector2) -> void:
	spin = Basis(Vector3.UP, rel.x * 0.008) * Basis(Vector3.RIGHT, rel.y * 0.008) * spin


func scale_held(step: float) -> void:
	if held and held.scalable:
		var before := held.size
		held.set_size(held.size * (1.0 + step))
		if absf(held.size - before) > 0.001:
			Audio.play("scale_up" if step > 0 else "scale_down", -12.0, 1.0 / held.size)
