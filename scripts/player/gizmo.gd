extends Weapon
## The transform tool. Move, rotate, scale: the three things you could ever do to anything here.
## Right button grabs, left throws, wheel resizes, hold R and move the mouse to turn it.
## Devices that offer a handle (the sundial, the hourglass) are turned the same way.

const RANGE := 11.0
const MAX_MASS := 1800.0

var device: Node = null
var target: Node = null
var _arrows: Node3D
var _rings: Node3D
var _box: SelectionBox
var _turn := Vector3.ZERO
var _loop: AudioStreamPlayer
var _mode := 0.0


func setup() -> void:
	title = "Gizmo"
	rest = Vector3(0.150, -0.155, -0.40)
	load_model("res://assets/models/gizmo.glb")
	_arrows = part("gz_arrows")
	_rings = part("gz_rings")
	_box = SelectionBox.new()
	_box.top_level = true
	add_child(_box)


func on_holster() -> void:
	_end_device()
	if player.hands.held and player.hands.by_gizmo:
		player.hands.drop()
	_box.show_for(null)


func primary(down: bool) -> void:
	if not down or cooldown > 0.0 or device:
		return
	var h := player.hands
	if h.held:
		if h.by_gizmo:
			h.throw(34.0)
			Audio.play("gizmo_throw", -3.0)
			rig.recoil(0.7, 0.35)
			player.kick_view(0.012, 0)
			cooldown = 0.35
		return
	cooldown = 0.45
	rig.recoil(0.5, 0.2)
	Audio.play("gizmo_push", -5.0)
	var hit := _probe(6.5)
	Fx.beam(_tip(), hit.position if not hit.is_empty() else player.eye_position() + player.aim() * 6.0, Color(0.35, 0.6, 1.0), 0.05, 0.18, 1.6)
	if hit.is_empty():
		return
	var o := _climb(hit.collider, "take_hit")
	if o:
		o.take_hit({"damage": 9.0, "pos": hit.position, "dir": player.aim(), "kind": "push", "force": 12.0, "source": player, "bounces": 0, "normal": hit.normal})
	if o is Prop and not (o as Prop).freeze:
		(o as Prop).apply_central_impulse(player.aim() * 7.0 * sqrt((o as Prop).mass) * 1.6)


func secondary(down: bool) -> void:
	var h := player.hands
	if down:
		if h.held:
			h.drop()
			return
		var far := _item_ahead()
		if far:
			far.come_to(player)
			Audio.play("gizmo_grab", -6.0)
			Fx.beam(_tip(), far.global_position + Vector3(0, far.lift, 0), Color(0.35, 0.6, 1.0), 0.05, 0.25, 1.8)
			return
		var hit := _probe(RANGE)
		var d := _device(hit)
		if hit.is_empty() and d == null:
			Audio.play("gizmo_fail", -12.0)
			return
		if d and d.gizmo_begin(player):
			device = d
			_loop = Audio.play("gizmo_hold", -14.0)
			Audio.play("gizmo_grab", -6.0)
			return
		var p: Prop = _climb(hit.collider, "picked_up") as Prop if not hit.is_empty() else null
		if p and p.liftable and p.mass <= MAX_MASS:
			h.grab(p, true, clampf(player.eye_position().distance_to(p.global_position), 1.8, 3.4))
			Audio.play("gizmo_grab", -6.0)
		else:
			Audio.play("gizmo_fail", -12.0)
	elif device:
		_end_device()


func _end_device() -> void:
	if device:
		if is_instance_valid(device):
			device.gizmo_end()
		device = null
		Audio.play("gizmo_release", -8.0)


func wheel(dir: int) -> bool:
	if player.hands.held and player.hands.by_gizmo:
		player.hands.scale_held(-0.09 * dir)
		_mode = 1.0
		return true
	return device != null


func wants_mouse(rel: Vector2) -> bool:
	if device:
		device.gizmo_drag(rel)
		_turn += Vector3(rel.y, rel.x, 0) * 0.01
		return true
	if player.hands.held and player.hands.by_gizmo and Input.is_action_pressed("rotate_held"):
		player.hands.rotate_held(rel)
		_turn += Vector3(rel.y, rel.x, 0) * 0.01
		return true
	return false


func _tip() -> Vector3:
	return player.camera.global_transform * Vector3(0.14, -0.08, -0.66)


## Devices are picked by their bounding box, the way a modelling program does it: pointing through
## the gap in an hourglass still means the hourglass.
func _device(hit: Dictionary) -> Node3D:
	var from := player.eye_position()
	var to := from + player.aim() * RANGE
	var limit: float = from.distance_to(hit.position) if not hit.is_empty() else RANGE
	var best := _climb(hit.collider, "gizmo_begin") as Node3D if not hit.is_empty() else null
	if best:
		return best
	for n: Node3D in get_tree().get_nodes_in_group("gizmo"):
		if not n.is_visible_in_tree():
			continue
		var inv := n.global_transform.affine_inverse()
		var at: Variant = (n.gizmo_bounds() as AABB).intersects_segment(inv * from, inv * to)
		if at != null:
			var d := from.distance_to(n.global_transform * (at as Vector3))
			if d < limit:
				limit = d
				best = n
	return best


func _probe(r: float) -> Dictionary:
	var from := player.eye_position()
	var q := PhysicsRayQueryParameters3D.create(from, from + player.aim() * r, 0b11011, [player.get_rid()])
	q.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(q)


## Small things out of reach can be called over.
func _item_ahead() -> Pickup:
	var from := player.eye_position()
	var best: Pickup = null
	var bd := 0.12
	for n in get_tree().get_nodes_in_group("pickups"):
		var q := n as Pickup
		if q.gone or not q._shown or not q.is_visible_in_tree():
			continue
		var c := q.global_position + Vector3(0, q.lift, 0)
		var to := c - from
		if to.length() > RANGE + 1.0 or to.length() < 1.5:
			continue
		var a := to.normalized().angle_to(player.aim())
		if a < bd and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, c, 1)).is_empty():
			bd = a
			best = q
	return best


func _climb(n: Node, method: String) -> Node:
	while n:
		if n.has_method(method):
			return n
		n = n.get_parent() if not n is Window else null
	return null


func update(dt: float) -> void:
	var h := player.hands
	target = null
	if h.held and h.by_gizmo:
		target = h.held
	elif device:
		target = device
		if device.has_method("gizmo_hold"):
			device.gizmo_hold(dt)
		if player.eye_position().distance_to(device.global_position) > RANGE + 5.0:
			_end_device()
	elif rig._raise > 0.8:
		var hit := _probe(RANGE)
		target = _item_ahead()
		if target == null:
			var d := _device(hit)
			var p: Prop = _climb(hit.collider, "picked_up") as Prop if not hit.is_empty() else null
			if d:
				target = d
			elif p and p.liftable and p.mass <= MAX_MASS:
				target = p
	_box.show_for(target, target != null and (target == device or target == h.held))
	var turning := device != null or (h.held and h.by_gizmo and Input.is_action_pressed("rotate_held"))
	_mode = move_toward(_mode, 1.0 if turning else 0.0, dt * 6.0)
	if _arrows:
		_arrows.scale = Vector3.ONE * maxf(1.0 - _mode, 0.001)
		_arrows.rotation = _arrows.rotation.lerp(Vector3(0.25, 0.55, 0) + _turn, 1.0 - exp(-10.0 * dt)) + Vector3(0, sin(Time.get_ticks_msec() * 0.001) * 0.002, 0)
	if _rings:
		_rings.scale = Vector3.ONE * maxf(_mode, 0.001)
		_rings.rotation = Vector3(0.25, 0.55, 0) + _turn
