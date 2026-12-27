class_name Tock
extends Enemy
## A clock with no hands on its face, because it is walking on them.
## It exists on the tick. Between ticks nothing can happen to it: damage is noted, and lands
## all at once when the next one comes.

enum { STATUE, CHASE, RAISED, STRUCK, STAGGER }

const REACH := 2.35
const HIT := 20.0
const STEPS := 2

var state := STATUE
var pending := 0.0
var pending_dir := Vector3.ZERO
var cell := Vector2i.ZERO
var grid: Grid
var sanded := 0.0
var lure := Vector3.INF                 # a noise worth walking to
var lure_t := 0.0
var _marks: Array[Node3D] = []
var _dial: Node3D
var _legs: Array[Node3D] = []
var _hub: Node3D
var _pose := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _move_t := 1.0
var _face := 0.0
var _face_from := 0.0
var _face_to := 0.0
var _skip := false
var _falling := false
var _raise := 0.0
var _raise_to := 0.0


func _ready() -> void:
	max_hp = 64.0
	worth = 4
	super()
	var m: Node3D = load("res://assets/models/tock.glb").instantiate()
	add_child(m)
	_hub = m
	_dial = m.find_child("tock_dial", true, false)
	for n: String in ["tock_leg_hour", "tock_leg_min", "tock_leg_sec"]:
		_legs.append(m.find_child(n, true, false))
	set_meta("surf", "enamel")
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.40
	s.height = 1.95
	c.shape = s
	c.position.y = 0.98
	add_child(c)
	Clock.tick.connect(_on_tick)
	grid = get_tree().get_first_node_in_group("grid") as Grid
	_face = rotation.y
	_face_to = _face
	rotation.y = 0.0
	_hub.rotation.y = _face
	_pose = randi() % 2
	_settle.call_deferred()


func _settle() -> void:
	cell = Grid.cell(global_position)
	var p := Grid.centre(cell)
	global_position = Vector3(p.x, global_position.y, p.z)
	_from = global_position
	_to = global_position
	reset_physics_interpolation()
	if grid:
		grid.claim(cell, self)
	_pose_legs(1.0)


func _exit_tree() -> void:
	if grid and is_instance_valid(grid):
		grid.release(self)


func hear(pos: Vector3, seconds: float) -> void:
	lure = pos
	lure_t = seconds


func take_hit(h: Dictionary) -> void:
	if dead:
		return
	var d: float = h.damage
	if h.get("bounces", 0) > 0:
		d *= 1.1
	pending += d
	if Clock.stopped():
		Hud.hint("owed", 0.6)
	pending_dir = h.dir
	if h.get("kind") == "push":
		pending_dir *= 3.0
	hit_marker(false)
	Audio.play_at("tock_owed", h.pos, -3.0, 0.8 + minf(pending / max_hp, 1.6) * 0.5)
	# the hit waits where it landed, glowing, until time gets round to it
	var g := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	s.radial_segments = 8
	s.rings = 4
	g.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = (Color(1.0, 0.85, 0.35) if pending < hp else Color(1.0, 0.30, 0.15)) * 2.6
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hub.add_child(g)
	g.global_position = h.pos
	_marks.append(g)
	if pending >= hp:
		for k in _marks:
			((k as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.30, 0.15) * 3.0
	if not awake:
		awake = true


func _on_tick(n: int) -> void:
	if dead or not is_inside_tree():
		return
	if sanded > 0.0:
		_skip = not _skip
		if _skip:
			return
	if pending > 0.0:
		hp -= pending
		for k in _marks:
			Fx.burst(k.global_position, pending_dir, Color(1.0, 0.75, 0.3), 8, 5.0, 0.03, 0.4, 70.0, false, -10.0, 2.0)
			k.queue_free()
		_marks.clear()
		var back := pending_dir
		pending = 0.0
		if hp <= 0.0:
			hit_marker(true)
			Audio.play_at("tock_die", global_position, 2.0, randf_range(0.94, 1.06), 9.0)
			Fx.burst(global_position + Vector3(0, 1.3, 0), back, Color(0.95, 0.94, 0.88), 26, 6.5, 0.12, 1.1, 75.0, true, -12.0, 0.05)
			Fx.burst(global_position + Vector3(0, 1.2, 0), back, Color(1.0, 0.8, 0.3), 14, 5.0, 0.06, 1.0, 85.0, false, -12.0, 0.6)
			die(back)
			return
		state = STAGGER
		var push := cell + Vector2i(roundi(back.x * 1.2), roundi(back.z * 1.2))
		if push != cell:
			if grid and grid.walkable(push, self):
				_step_to(push)
			elif grid and not grid.stands(push) and back.length() > 2.0:
				_fall(back)
				return
		Audio.play_at("tock_stagger", global_position, -2.0)
		return
	if grid and not grid.stands(cell):
		_fall(Vector3.ZERO)
		return
	if not awake or Game.player == null or Game.player.dead or Game.player.locked:
		return
	var p := Game.player
	var aim := lure if lure != Vector3.INF else p.global_position
	var to := p.global_position - global_position
	var near := Vector2(to.x, to.z).length() < REACH and absf(to.y) < 1.6
	_face_from = _face
	_face_to = atan2(aim.x - global_position.x, aim.z - global_position.z)
	match state:
		RAISED:
			_raise_to = -0.35
			state = STRUCK
			Audio.play_at("tock_strike", global_position, 0.0, randf_range(0.95, 1.05))
			if near or Vector2(to.x, to.z).length() < REACH + 0.35 and absf(to.y) < 1.6:
				p.damage(HIT, global_position + Vector3(0, 1.4, 0))
			return
		_:
			if near and lure == Vector3.INF:
				state = RAISED
				_raise_to = 1.0
				Audio.play_at("tock_raise", global_position, -1.0)
				return
			state = CHASE
	_raise_to = 0.0
	if grid:
		grid.flood(p.global_position, n)
		var to_cell := cell
		if lure != Vector3.INF:
			var best := centre_dist(cell, lure)
			for dz in range(-STEPS, STEPS + 1):
				for dx in range(-STEPS, STEPS + 1):
					var c := cell + Vector2i(dx, dz)
					if grid.walkable(c, self) and centre_dist(c, lure) < best:
						best = centre_dist(c, lure)
						to_cell = c
		else:
			to_cell = grid.next(cell, STEPS, self)
			if grid.dist.get(to_cell, 99) == 0:
				to_cell = grid.next(cell, 1, self)
		if to_cell != cell and to_cell != Grid.cell(p.global_position):
			_step_to(to_cell)
	Audio.play_at("tock_step", global_position, -9.0, randf_range(0.96, 1.04))


func centre_dist(c: Vector2i, p: Vector3) -> float:
	return Vector2(c.x + 0.5 - p.x, c.y + 0.5 - p.z).length()


func _step_to(c: Vector2i) -> void:
	cell = c
	if grid:
		grid.claim(c, self)
	_from = global_position
	_to = Grid.centre(c)
	_to.y = 0.0
	_move_t = 0.0
	_pose = 1 - _pose


func _fall(dir: Vector3) -> void:
	if _falling:
		return
	_falling = true
	if grid:
		grid.release(self)
	velocity = dir * 1.4 + Vector3(0, 1.0, 0)
	Audio.play_at("tock_fall", global_position, 0.0)
	hit_marker(true)
	killed.emit(self)
	Fx.samples(global_position + Vector3(0, 1, 0), worth)


func _physics_process(dt: float) -> void:
	if lure_t > 0.0:
		lure_t -= dt
		if lure_t <= 0.0:
			lure = Vector3.INF
	sanded = maxf(0.0, sanded - dt)
	if _falling:
		velocity.y -= 12.0 * dt
		global_position += velocity * dt
		_hub.rotation += Vector3(2.0, 0.6, 1.3) * dt
		if global_position.y < -40.0:
			dead = true
			queue_free()
		return
	if Clock.stopped():
		return
	# all motion happens in the first sixth of a second after the tick; then it is furniture again
	if _move_t < 1.0:
		_move_t = minf(1.0, _move_t + dt / 0.17)
		var e := 1.0 - pow(1.0 - _move_t, 3.0)
		var pos := _from.lerp(_to, e)
		pos.y = lerpf(_from.y, _to.y, e) + sin(_move_t * PI) * 0.16
		global_position = pos
	_face = lerp_angle(_face, _face_to, 1.0 - exp(-22.0 * dt)) if _move_t < 1.0 or absf(angle_difference(_face, _face_to)) > 0.01 and Clock.phase() < 0.35 else _face
	_raise = lerpf(_raise, _raise_to, 1.0 - exp(-26.0 * dt))
	if state == STRUCK and _raise < 0.0 and Clock.phase() > 0.3:
		_raise_to = 0.0
	_pose_legs(_move_t)


func _pose_legs(_t: float) -> void:
	_hub.rotation.y = _face
	if _legs.size() < 3 or _legs[0] == null:
		return
	var k := 1.0 if _pose == 0 else -1.0
	# hour and minute hands are the front legs, the second hand props it up from behind
	_legs[0].rotation = Vector3(0.10 + 0.16 * k, 0, 0.36)
	_legs[1].rotation = Vector3(0.10 - 0.16 * k - _raise * 1.9, 0, -0.30 - _raise * 0.25)
	_legs[2].rotation = Vector3(-0.52, 0.06 * k, 0)
	_dial.rotation = Vector3(-0.08 - _raise * 0.16, 0, 0.09 * k)
	_hub.position.y = -0.02 - 0.06 * maxf(_raise, 0.0)


func save_state() -> Dictionary:
	var d := super()
	d["face"] = _face
	d["pending"] = pending
	d["falling"] = _falling
	return d


func load_state(d: Dictionary) -> void:
	super(d)
	if d.get("falling", false):
		queue_free()
		return
	_face = d.face
	_face_to = d.face
	pending = d.pending
	_settle.call_deferred()
