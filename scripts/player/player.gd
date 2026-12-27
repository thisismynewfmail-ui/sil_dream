class_name Player
extends CharacterBody3D
## The camera. It has a height, a weight and a reach. It has no reflection and no shadow.

signal hurt(amount: float, from: Vector3)
signal died
signal focus_changed(target: Node, text: String)
signal landed(speed: float)

const WALK := 4.4
const RUN := 6.9
const DUCK_SPEED := 2.2
const ACCEL := 11.0
const FRICTION := 9.5
const AIR_ACCEL := 2.6
const GRAVITY := 16.0
const JUMP := 5.75
const STEP := 0.52
const STAND_H := 1.8
const DUCK_H := 1.0
const CRAWL_H := 0.62
const EYE := 1.65
const EYE_DUCK := 0.88
const RADIUS := 0.32
const REACH := 2.8
const FALL_LIMIT := -16.0
const USE_MASK := 0b11011
const LAYERS := 0b110111            # world, dynamic, mirror surfaces, viewmodel, sky; never "reflection only"

@export var locked := false         # cutscenes and dialogue
@export var can_fall_out := true

var camera: Camera3D
var rig: WeaponRig
var torch: SpotLight3D
var hands: Hands
var yaw := 0.0
var pitch := 0.0
var lean := 0.0
var ducked := false
var crawling := false
var on_shadow := false
var dead := false
var fidelity := 100.0
var slow := 1.0                     # 1 normal; sand pulls it down
var time_since_floor := 0.0
var safe_spot := Vector3.ZERO
var safe_yaw := 0.0
var focus: Node = null
var focus_text := ""
var use_locked_to: Node = null      # a device that has taken over the mouse
var look_scale := 1.0
var gravity_scale := 1.0

var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _eye_h := EYE
var _step_offset := 0.0
var _bob := 0.0
var _bob_amt := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _kick := Vector2.ZERO
var _roll := 0.0
var _foot := 0.0
var _fov := 80.0
var _jump_buffer := 0.0
var _mantle := {}
var _slow_t := 0.0
var _was_floor := true
var _fall_speed := 0.0
var _regen_wait := 0.0
var _safe_t := 0.0
var _hold_use := 0.0
var _last_in_shadow_y := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 2
	collision_mask = 0b1000 | 0b11 | (1 << 6)
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.35
	wall_min_slide_angle = 0.0
	max_slides = 6
	_capsule = CapsuleShape3D.new()
	_capsule.radius = RADIUS
	_capsule.height = STAND_H
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	_shape.position.y = STAND_H / 2
	add_child(_shape)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.near = 0.04
	camera.far = 9000.0
	camera.cull_mask = LAYERS
	add_child(camera)
	camera.make_current()
	torch = SpotLight3D.new()
	torch.spot_range = 26.0
	torch.spot_angle = 24.0
	torch.spot_attenuation = 0.9
	torch.spot_angle_attenuation = 0.7
	torch.light_color = Color(1.0, 0.95, 0.86)
	torch.light_energy = 5.0
	torch.shadow_enabled = true
	torch.shadow_bias = 0.04
	torch.position = Vector3(0.16, -0.12, 0.0)
	torch.visible = false
	camera.add_child(torch)
	rig = WeaponRig.new()
	rig.player = self
	camera.add_child(rig)
	hands = Hands.new()
	hands.player = self
	add_child(hands)

	Game.player = self
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	yaw = rotation.y
	rotation.y = 0.0
	safe_spot = global_position
	safe_yaw = yaw
	fidelity = Game.stats.fidelity
	_fov = Settings.v.fov
	var p := Game.take_pending_player()
	if not p.is_empty():
		global_position = p.pos
		yaw = p.yaw
		pitch = p.pitch
		safe_spot = p.pos
	reset_physics_interpolation()
	rig.restore()
	_place_camera(0.0)


func _exit_tree() -> void:
	if Game.player == self:
		Game.player = null


func eye_position() -> Vector3:
	return camera.global_position


func aim() -> Vector3:
	return -camera.global_basis.z


func store_stats() -> void:
	Game.stats.fidelity = fidelity


func save_transform() -> Dictionary:
	return {"pos": safe_spot if on_shadow or not is_on_floor() else global_position, "yaw": yaw, "pitch": pitch}


func teleport(pos: Vector3, y := INF, p := INF) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if y != INF:
		yaw = y
	if p != INF:
		pitch = p
	safe_spot = pos
	safe_yaw = yaw
	_step_offset = 0.0
	reset_physics_interpolation()
	_place_camera(0.0)


# ------------------------------------------------------------ input
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if use_locked_to and use_locked_to.has_method("mouse_drag"):
			use_locked_to.mouse_drag(e.relative)
			return
		if locked or dead:
			return
		if rig.wants_mouse(e.relative):
			return
		var s: float = Settings.v.sensitivity * 0.01 * look_scale * (camera.fov / 80.0)
		yaw -= e.relative.x * s
		pitch = clampf(pitch - e.relative.y * s * (-1.0 if Settings.v.invert_y else 1.0), -1.54, 1.54)
	if locked or dead:
		return
	if e.is_action_pressed("jump"):
		_jump_buffer = 0.13
	elif e.is_action_pressed("use"):
		_use()
	elif e.is_action_released("use"):
		_hold_use = 0.0
	elif e.is_action_pressed("torch"):
		if Game.flag("has_hand") or Game.flag("tutorial_off"):
			torch.visible = not torch.visible
			Audio.play("torch_on" if torch.visible else "torch_off", -6.0)


func _process(dt: float) -> void:
	if not locked and not dead:
		var j := Vector2(Input.get_axis("look_left", "look_right"), Input.get_axis("look_up", "look_down"))
		if j != Vector2.ZERO:
			j *= j.length()
			yaw -= j.x * 3.4 * dt
			pitch = clampf(pitch - j.y * 2.4 * dt * (-1.0 if Settings.v.invert_y else 1.0), -1.54, 1.54)
	_place_camera(dt)
	_find_focus()


func _place_camera(dt: float) -> void:
	var k := 1.0 - exp(-14.0 * dt) if dt > 0.0 else 1.0
	_eye_h = lerpf(_eye_h, (0.44 if crawling else EYE_DUCK) if ducked else EYE, 1.0 - exp(-11.0 * dt) if dt > 0.0 else 1.0)
	_step_offset = lerpf(_step_offset, 0.0, k)
	var want := 0.0
	if not locked and not dead and Input.is_action_pressed("lean_left"):
		want -= 1.0
	if not locked and not dead and Input.is_action_pressed("lean_right"):
		want += 1.0
	lean = lerpf(lean, _lean_limit(want), k * 0.7)
	var sub := clampi(ceili(dt / 0.008), 0, 12)          # stable however long the frame was
	for i in sub:
		var h := minf(dt, 0.096) / sub
		_dip_v += (-_dip * 190.0 - _dip_v * 17.0) * h
		_dip += _dip_v * h
	_dip = clampf(_dip, -0.5, 0.3)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * dt))
	_roll = lerpf(_roll, 0.0, 1.0 - exp(-5.0 * dt))
	var bob: float = Settings.v.head_bob * _bob_amt
	var b := Vector3(cos(_bob * 0.5) * 0.018, absf(sin(_bob * 0.5)) * 0.030 - 0.015, 0) * bob
	var basis_y := Basis(Vector3.UP, yaw)
	var origin := get_global_transform_interpolated().origin if is_inside_tree() else global_position
	camera.global_position = origin + Vector3(0, _eye_h + _step_offset + _dip, 0) + basis_y * (b + Vector3(lean * 0.42, -absf(lean) * 0.08, 0))
	camera.global_basis = basis_y * Basis(Vector3.RIGHT, clampf(pitch + _kick.x, -1.55, 1.55)) * Basis(Vector3.UP, _kick.y) * Basis(Vector3.BACK, -lean * 0.16 + _roll)
	var goal: float = Settings.v.fov
	if not locked and Input.is_action_pressed("zoom"):
		goal = 26.0
	elif rig and rig.aim_fov > 0.0:
		goal = rig.aim_fov
	elif Vector2(velocity.x, velocity.z).length() > WALK + 1.0:
		goal += 3.5
	_fov = lerpf(_fov, goal, 1.0 - exp(-10.0 * dt) if dt > 0.0 else 1.0)
	camera.fov = _fov


func _lean_limit(want: float) -> float:
	if want == 0.0:
		return 0.0
	var side := Basis(Vector3.UP, yaw) * Vector3(want, 0, 0)
	var from := global_position + Vector3(0, _eye_h, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + side * 0.65, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return want if h.is_empty() else want * clampf((from.distance_to(h.position) - 0.2) / 0.45, 0.0, 1.0)


# ------------------------------------------------------------ movement
func _physics_process(dt: float) -> void:
	if dead:
		velocity.y -= GRAVITY * dt
		move_and_slide()
		return
	_slow_t = maxf(0.0, _slow_t - dt)
	slow = move_toward(slow, 0.45 if _slow_t > 0.0 else 1.0, dt * 2.0)
	_jump_buffer = maxf(0.0, _jump_buffer - dt)
	if not _mantle.is_empty():
		_do_mantle(dt)
		return
	_duck(dt)
	_crawl()
	var grounded := is_on_floor() or on_shadow
	var wish := Vector3.ZERO
	if not locked:
		var i := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wish = Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y)
		if wish.length() > 1.0:
			wish = wish.normalized()
	var top := DUCK_SPEED if ducked else (RUN if Input.is_action_pressed("sprint") and not locked else WALK)
	top *= slow * rig.move_factor()
	var flat := Vector3(velocity.x, 0, velocity.z)
	if grounded:
		time_since_floor = 0.0
		var rate := ACCEL if wish.length() > 0.05 else FRICTION
		flat = flat.lerp(wish * top, 1.0 - exp(-rate * dt))
	else:
		time_since_floor += dt
		var along := flat.dot(wish.normalized()) if wish.length() > 0.05 else 0.0
		if along < top:
			flat += wish * AIR_ACCEL * top * dt
	velocity.x = flat.x
	velocity.z = flat.z
	var g := GRAVITY * gravity_scale
	if not is_on_floor() and not on_shadow:
		velocity.y -= g * dt * lerpf(1.0, 0.75, 1.0 - slow)
	if _jump_buffer > 0.0 and not locked:
		if time_since_floor < 0.13 and not ducked:
			velocity.y = JUMP * lerpf(0.72, 1.0, slow) * (1.0 if gravity_scale >= 0.9 else 0.8)
			_jump_buffer = 0.0
			time_since_floor = 1.0
			on_shadow = false
			floor_snap_length = 0.0
			Audio.play("jump", -14.0, randf_range(0.95, 1.05))
		elif _try_mantle():
			return
	else:
		floor_snap_length = 0.35 if velocity.y <= 0.1 else 0.0
	if not grounded and Input.is_action_pressed("jump") and velocity.y < 2.0 and not locked and _try_mantle():
		return
	_fall_speed = minf(velocity.y, 0.0)
	if grounded and wish.length() > 0.05:
		_step_up(dt)
	_shadow_floor(dt)
	move_and_slide()
	if on_shadow and global_position.y < 0.0:
		global_position.y = 0.0
	_push_props()
	var now := is_on_floor() or on_shadow
	if now and not _was_floor:
		_dip_v += clampf(_fall_speed, -14.0, 0.0) * 0.16
		landed.emit(-_fall_speed)
		_footstep(clampf(-_fall_speed / 8.0, 0.3, 1.3))
		if _fall_speed < -13.0:
			damage((-_fall_speed - 13.0) * 7.0, global_position, "fall")
	_was_floor = now
	_steps(dt, now)
	_track_safe(dt)
	if global_position.y < FALL_LIMIT and can_fall_out:
		out_of_frame()


## Shadows hold. Only while you are at floor height, and only over nothing.
func _shadow_floor(_dt: float) -> void:
	on_shadow = false
	if not Shadow.enabled or is_on_floor() or velocity.y > 0.05:
		return
	var y := global_position.y
	if y > 0.05 or y < -0.32:
		if y > 0.05 and y + velocity.y * get_physics_process_delta_time() > 0.0:
			return
		if y < -0.32:
			return
	if Shadow.support(get_world_3d().direct_space_state, global_position, 0.17) >= 0.30:
		on_shadow = true
		velocity.y = 0.0
		if y < 0.0:
			_step_offset += y
		global_position.y = 0.0


func _step_up(dt: float) -> void:
	var motion := Vector3(velocity.x, 0, velocity.z) * dt
	if motion.length() < 0.004:
		return
	var probe := motion.normalized() * maxf(motion.length(), 0.09)
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, probe, hit):
		return
	if hit.get_normal().y > 0.65:
		return
	var up := Vector3.UP * STEP
	if test_move(global_transform, up):
		return
	var t := global_transform.translated(up)
	if test_move(t, probe):
		return
	t = t.translated(probe)
	var down := KinematicCollision3D.new()
	if not test_move(t, -up, down):
		return
	var rise := STEP + down.get_travel().y
	if rise < 0.015 or down.get_normal().y < 0.6:
		return
	global_position.y += rise + 0.002
	_step_offset -= rise


## Crouched and pushing into something low, you get lower.
func _crawl() -> void:
	if not ducked:
		crawling = false
		return
	var fwd := Vector3(velocity.x, 0, velocity.z)
	if not crawling and fwd.length() > 0.2 or not crawling and Input.is_action_pressed("move_forward"):
		var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD * 0.35
		if test_move(global_transform, dir):
			_capsule.height = CRAWL_H + 0.03
			_shape.position.y = CRAWL_H / 2 + 0.02
			if test_move(global_transform, dir):
				_capsule.height = DUCK_H
				_shape.position.y = DUCK_H / 2
			else:
				crawling = true
	elif crawling:
		_capsule.height = DUCK_H
		_shape.position.y = DUCK_H / 2
		if test_move(global_transform, Vector3.ZERO, null, 0.0005, true) or test_move(global_transform, Basis(Vector3.UP, yaw) * Vector3.FORWARD * 0.3):
			_capsule.height = CRAWL_H + 0.03
			_shape.position.y = CRAWL_H / 2 + 0.02
		else:
			crawling = false


func _duck(_dt: float) -> void:
	var want := Input.is_action_pressed("crouch") and not locked
	if want == ducked:
		return
	if want:
		ducked = true
		_capsule.height = DUCK_H
		_shape.position.y = DUCK_H / 2
		if not is_on_floor() and not on_shadow:      # crouch-jump: feet come up, not the head down
			global_position.y += 0.35
			_step_offset -= 0.35
	else:
		var q := PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = RADIUS - 0.02
		c.height = STAND_H - 0.02
		q.shape = c
		q.transform = Transform3D(Basis(), global_position + Vector3(0, STAND_H / 2 + 0.03, 0))
		q.collision_mask = 0b11
		q.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			ducked = false
			_capsule.height = STAND_H
			_shape.position.y = STAND_H / 2


func _try_mantle() -> bool:
	if ducked or not _mantle.is_empty():
		return false
	var fwd := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var space := get_world_3d().direct_space_state
	var chest := global_position + Vector3(0, 1.0, 0)
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + fwd * 0.75, 0b11))
	if wall.is_empty():
		var low := global_position + Vector3(0, 0.4, 0)
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(low, low + fwd * 0.75, 0b11))
		if wall.is_empty():
			return false
	if wall.normal.y > 0.5:
		return false
	var over: Vector3 = wall.position + fwd * 0.28
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(over.x, global_position.y + 2.35, over.z), Vector3(over.x, global_position.y + 0.55, over.z), 0b11))
	if top.is_empty() or top.normal.y < 0.7:
		return false
	var goal: Vector3 = top.position + Vector3(0, 0.03, 0)
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = RADIUS - 0.03
	c.height = STAND_H - 0.04
	q.shape = c
	q.transform = Transform3D(Basis(), goal + Vector3(0, STAND_H / 2 + 0.03, 0))
	q.collision_mask = 0b11
	q.exclude = [get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return false
	_mantle = {"from": global_position, "to": goal, "t": 0.0, "time": 0.22 + 0.13 * (goal.y - global_position.y)}
	velocity = Vector3.ZERO
	_jump_buffer = 0.0
	Audio.play("mantle", -8.0)
	return true


func _do_mantle(dt: float) -> void:
	_mantle.t += dt / _mantle.time
	var t: float = minf(_mantle.t, 1.0)
	var a: Vector3 = _mantle.from
	var b: Vector3 = _mantle.to
	var up := smoothstep(0.0, 0.72, t)
	var fw := smoothstep(0.38, 1.0, t)
	global_position = Vector3(lerpf(a.x, b.x, fw), lerpf(a.y, b.y, up), lerpf(a.z, b.z, fw))
	_roll = sin(t * PI) * 0.035
	if t >= 1.0:
		_mantle = {}
		velocity = (b - a).slide(Vector3.UP).normalized() * 1.6


func _push_props() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is Prop and not (o as Prop).freeze:
			var p := o as Prop
			var n := -c.get_normal()
			n.y = 0
			var rel := (velocity - p.linear_velocity).dot(n)
			if rel > 0.0:
				p.apply_impulse(n * minf(rel, 3.0) * minf(p.mass, 30.0) * 0.35, c.get_position() - p.global_position)


func surface_under() -> String:
	if on_shadow:
		return "shadow"
	var from := global_position + Vector3(0, 0.2, 0)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.8, 0b1000011, [get_rid()]))
	if h.is_empty():
		return "marble"
	return Surf.of(h.collider)


func _steps(dt: float, grounded: bool) -> void:
	var sp := Vector2(velocity.x, velocity.z).length()
	_bob_amt = lerpf(_bob_amt, clampf(sp / WALK, 0.0, 1.25) if grounded else 0.0, 1.0 - exp(-8.0 * dt))
	if grounded and sp > 0.6:
		_bob += sp * dt * 2.9
		_foot += sp * dt
		if _foot > (2.05 if sp > WALK + 0.6 else 1.65):
			_foot = 0.0
			_footstep(0.35 if ducked else clampf(sp / RUN, 0.35, 1.0))


func _footstep(v: float) -> void:
	Audio.play("step_" + surface_under(), linear_to_db(v) - 9.0, randf_range(0.94, 1.06))


func _track_safe(dt: float) -> void:
	_safe_t -= dt
	if _safe_t <= 0.0 and is_on_floor() and not on_shadow and velocity.length() < RUN + 1.0:
		var space := get_world_3d().direct_space_state
		for i in 4:                      # remember only ground with ground around it
			var o := Vector3(cos(TAU * i / 4), 0, sin(TAU * i / 4)) * 0.6
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + o + Vector3(0, 0.4, 0), global_position + o + Vector3(0, -0.5, 0), 1))
			if h.is_empty() or not h.collider is StaticBody3D or h.collider.has_meta("temporary"):
				return
		_safe_t = 0.3
		safe_spot = global_position
		safe_yaw = yaw


func out_of_frame() -> void:
	if Game.changing or dead:
		return
	locked = true
	hands.drop()
	Audio.play("out_of_frame", -4.0)
	await Curtain.close("fade")
	teleport(safe_spot + Vector3(0, 0.05, 0), safe_yaw, 0.0)
	fidelity = maxf(1.0, fidelity - 8.0)
	Game.stats_changed.emit()
	Curtain.caption("OUT OF FRAME", 0.5)
	await get_tree().create_timer(0.35).timeout
	locked = false
	Curtain.open("fade")


# ------------------------------------------------------------ using things
func _find_focus() -> void:
	var t: Node = null
	var text := ""
	if not locked and not dead and use_locked_to == null and hands.held == null:
		var from := camera.global_position
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(from, from + aim() * (REACH + 1.0), USE_MASK)
		q.collide_with_areas = true
		q.exclude = [get_rid()]
		var h := space.intersect_ray(q)
		var end := from + aim() * REACH
		if not h.is_empty():
			end = h.position
			var far := from.distance_to(end) > REACH
			t = _usable(h.collider)
			if t and far and not t.has_meta("far"):
				t = null
			if far:
				end = from + aim() * REACH
		if t == null:                    # a little forgiveness for small things
			var sq := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.24
			sq.shape = ball
			sq.transform.origin = end - aim() * 0.12
			sq.collision_mask = USE_MASK & ~1
			sq.collide_with_areas = true
			sq.exclude = [get_rid()]
			var best := INF
			for r in space.intersect_shape(sq, 8):
				var u := _usable(r.collider)
				if u is Node3D:
					var c := (r.collider as Node3D).global_position
					var off := (c - from - aim() * (c - from).dot(aim())).length()
					if off < best and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from.lerp(c, 0.93), 1)).is_empty():
						best = off
						t = u
		if t:
			text = t.use_text(self)
			if not Game.flag("has_hand") and not t.has_meta("handless"):
				text = "That needs a hand"
	if t != focus or text != focus_text:
		focus = t
		focus_text = text
		focus_changed.emit(t, text)


func _usable(o: Node) -> Node:
	while o and not o.has_method("use_text"):
		o = o.get_parent() if not o is Window else null
	return o if o and o.use_text(self) != "" else null


func _use() -> void:
	if use_locked_to:
		if use_locked_to.has_method("release"):
			use_locked_to.release()
		return
	if hands.held:
		hands.drop()
		return
	if focus and focus.has_method("use"):
		if not Game.flag("has_hand") and not focus.has_meta("handless"):
			Audio.play("use_nothing", -10.0)
			return
		focus.use(self)
	else:
		Audio.play("use_nothing", -16.0)


# ------------------------------------------------------------ being hurt
func damage(amount: float, from := Vector3.INF, kind := "hit") -> void:
	if dead or locked and kind != "fall":
		return
	amount *= [0.6, 1.0, 1.5][clampi(Settings.v.difficulty, 0, 2)]
	fidelity -= amount
	if from != Vector3.INF:
		var d := (from - camera.global_position).normalized()
		var local := camera.global_basis.inverse() * d
		_kick += Vector2(0.03 * signf(local.z + 0.2), -0.03 * signf(local.x)) * clampf(amount / 12.0, 0.4, 2.0)
		_roll += -0.05 * signf(local.x) * clampf(amount / 15.0, 0.3, 1.5)
	Audio.play("hurt", -3.0, randf_range(0.93, 1.07))
	hurt.emit(amount, from)
	Game.stats_changed.emit()
	if fidelity <= 0.0:
		die()


func heal(amount: float) -> bool:
	if fidelity >= Game.max_fidelity():
		return false
	fidelity = minf(Game.max_fidelity(), fidelity + amount)
	Game.stats_changed.emit()
	return true


func sand(seconds: float) -> void:
	_slow_t = maxf(_slow_t, seconds)


func kick_view(p: float, y: float) -> void:
	_kick += Vector2(p, y)


func die() -> void:
	dead = true
	hands.drop()
	died.emit()
	Audio.play("death", -2.0)
	_capsule.height = 0.66
	_shape.position.y = 0.33
	ducked = true
	create_tween().tween_property(self, "_roll", 0.7, 0.7)
	await get_tree().create_timer(1.6).timeout
	await Curtain.close("fade")
	await Curtain.caption("RENDER ABORTED", 0.9)
	Game.respawn_from_save()
