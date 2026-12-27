class_name Fugit
extends Enemy
## Tempus fugit. It is an hourglass and it does fly. Being made of sand, it does not care about ticks.
## Break one above something you would like to slow down.

enum { PERCH, CIRCLE, DIVE, CLIMB }

var state := PERCH
var home := Vector3.ZERO
var _t := 0.0
var _angle := 0.0
var _dir := 1.0
var _wings: Array[Node3D] = []
var _body: Node3D
var _flap := 0.0
var _wait := 0.0
var _sprayed := false
var _hum: AudioStreamPlayer3D
var sanded := 0.0


func _ready() -> void:
	max_hp = 30.0
	worth = 3
	super()
	set_meta("surf", "glass")
	collision_mask = 0b1
	var m: Node3D = load("res://assets/models/fugit.glb").instantiate()
	add_child(m)
	_body = m
	for n: String in ["fugit_wing_l", "fugit_wing_r", "fugit_tip_l", "fugit_tip_r"]:
		_wings.append(m.find_child(n, true, false))
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.46
	c.shape = s
	add_child(c)
	home = global_position
	_angle = randf() * TAU
	_dir = [-1.0, 1.0].pick_random()
	_wait = randf_range(1.5, 4.0)


func wake() -> void:
	if awake:
		return
	awake = true
	state = CIRCLE
	_hum = Audio.loop_on("fugit_wings", self, -8.0, 4.0, 34.0)
	Audio.play_at("fugit_wake", global_position, -2.0)


func take_hit(h: Dictionary) -> void:
	if dead:
		return
	hp -= h.damage
	velocity += h.dir * h.get("force", 3.0)
	hit_marker(hp <= 0.0)
	Audio.play_at("hit_glass", h.pos, -2.0)
	if not awake and not Clock.stopped():
		wake()
	if hp <= 0.0:
		shatter(h.dir)


func shatter(dir: Vector3) -> void:
	Audio.play_at("fugit_die", global_position, 2.0, randf_range(0.95, 1.05), 9.0)
	Fx.burst(global_position, dir, Color(0.75, 0.95, 1.0), 26, 5.5, 0.10, 1.0, 85.0, true, -12.0, 0.2)
	Fx.burst(global_position, Vector3.DOWN, Color(0.72, 0.52, 0.45), 40, 3.0, 0.035, 1.1, 40.0, false, -12.0, 0.0)
	SandPatch.pour(get_parent(), global_position)
	die(dir)


func _physics_process(dt: float) -> void:
	var k := Clock.flow
	if k <= 0.01 or dead:
		return
	dt *= k
	_t += dt
	var p := Game.player
	if not awake:
		if p and _t > 1.0 and global_position.distance_to(p.global_position) < 26.0:
			wake()
		return
	if p == null or p.dead:
		return
	var eye := p.eye_position()
	var goal := global_position
	var accel := 6.0
	match state:
		CIRCLE:
			_angle += dt * 0.75 * _dir
			goal = eye + Vector3(cos(_angle) * 8.0, 3.2 + sin(_t * 1.3) * 0.7, sin(_angle) * 8.0)
			_wait -= dt
			if _wait <= 0.0 and not p.locked:
				state = DIVE
				_sprayed = false
				_wait = 1.5
				Audio.play_at("fugit_dive", global_position, 0.0)
		DIVE:
			goal = eye + Vector3(0, 0.1, 0) + p.velocity * 0.18
			accel = 13.0
			_wait -= dt
			var d := global_position.distance_to(eye)
			if d < 2.4 and not _sprayed:
				_sprayed = true
				Audio.play_at("sand_spray", global_position, -1.0)
				Fx.burst(global_position, (eye - global_position).normalized(), Color(0.72, 0.52, 0.45), 46, 7.0, 0.035, 0.7, 24.0, false, -6.0, 0.0)
				p.damage(8.0, global_position)
				p.sand(2.2)
				state = CLIMB
				_wait = 1.3
			elif _wait <= 0.0:
				state = CLIMB
				_wait = 1.0
		CLIMB:
			goal = global_position + (global_position - eye).normalized() * 5.0 + Vector3(0, 4.0, 0)
			accel = 9.0
			_wait -= dt
			if _wait <= 0.0:
				state = CIRCLE
				_wait = randf_range(2.6, 5.0)
				_dir = -_dir if randf() < 0.4 else _dir
	var to := goal - global_position
	var want := to.limit_length(1.0) * (10.5 if state == DIVE else 5.8)
	velocity = velocity.lerp(want, 1.0 - exp(-accel * 0.5 * dt))
	for o in get_tree().get_nodes_in_group("enemies"):
		if o is Fugit and o != self:
			var away := global_position - (o as Node3D).global_position
			if away.length() < 2.0:
				velocity += away.normalized() * dt * 9.0
	move_and_slide()
	_flap += dt * (17.0 if state == CLIMB else (7.0 if state == DIVE else 11.0))
	var look := (eye - global_position)
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(look.x, look.z), 1.0 - exp(-6.0 * dt))
	_body.rotation.x = lerpf(_body.rotation.x, 0.75 if state == DIVE else 0.12, 1.0 - exp(-6.0 * dt))
	_body.rotation.z = -velocity.dot(_body.global_basis.x) * 0.05
	_pose_wings()


func _pose_wings() -> void:
	if _wings.size() < 4 or _wings[0] == null:
		return
	var a := sin(_flap) * 0.62 + 0.18
	var b := sin(_flap - 0.9) * 0.55
	if state == DIVE:
		a = 0.95
		b = -0.5
	_wings[0].rotation.z = -a
	_wings[1].rotation.z = a
	_wings[2].rotation.z = -b
	_wings[3].rotation.z = b
