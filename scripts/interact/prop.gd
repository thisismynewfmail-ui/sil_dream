class_name Prop
extends RigidBody3D
## Something you can pick up. In stopped time a released object stays where you left it, still
## owing whatever speed it had. When time starts, it pays.

signal broken(prop: Prop)
signal struck(speed: float, body: Node)

@export var surf := "marble"
@export var label := ""
## 0 means it cannot be broken.
@export var hp := 0.0
@export var liftable := true
@export var scalable := true
## Damage dealt when this hits something, per (m/s x kg^0.5).
@export var hurt_scale := 1.0

var held := false
var owed := Vector3.ZERO
var owed_spin := Vector3.ZERO
var size := 1.0
var thrown_by_player := false
var base_mass := 1.0
var last_speed := 0.0
var _sound_wait := 0.0
var _free_t := 0.0
var _plate: StaticBody3D
var _suspended := false


func _ready() -> void:
	add_to_group("props")
	add_to_group("persist")
	collision_layer = 1 << 1
	collision_mask = 0b11111011 & ~(1 << 4)
	contact_monitor = true
	max_contacts_reported = 4
	base_mass = mass
	continuous_cd = mass < 6.0
	can_sleep = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	Clock.stage_changed.connect(_on_stage)
	if Clock.stopped():
		_suspend.call_deferred()


func use_text(p: Player) -> String:
	if not liftable or mass > p.hands.strength():
		return label if label != "" else ""
	return "Pick up" + (" " + label if label != "" else "")


func use(p: Player) -> void:
	if liftable and mass <= p.hands.strength():
		p.hands.grab(self)


func _on_stage(s: int) -> void:
	if s > 0 and _suspended:
		_suspended = false
		freeze = false
		linear_velocity = owed
		angular_velocity = owed_spin
		owed = Vector3.ZERO
		owed_spin = Vector3.ZERO
	elif s == 0:
		_suspend()


func _suspend() -> void:
	if held or _suspended:
		return
	_suspended = true
	owed = linear_velocity
	owed_spin = angular_velocity
	freeze = true


func picked_up() -> void:
	held = true
	_suspended = false
	freeze = false
	sleeping = false
	owed = Vector3.ZERO
	gravity_scale = 0.0


func let_go(v: Vector3) -> void:
	held = false
	gravity_scale = 1.0
	linear_velocity = v
	thrown_by_player = v.length() > 4.0
	_free_t = 0.0


func _physics_process(dt: float) -> void:
	_sound_wait = maxf(0.0, _sound_wait - dt)
	last_speed = linear_velocity.length()
	if Clock.stopped() and not held and not _suspended:
		_free_t += dt
		# a push lasts as long as you meant it, then the moment closes again
		if _free_t > (0.30 if last_speed > 3.0 else 0.04):
			_suspend()
	if global_position.y < -60.0:
		queue_free()
		return
	if Shadow.enabled and not freeze:
		_catch()


## Shadow-floor for loose objects: one plate that turns up underneath when there is a shadow there.
func _catch() -> void:
	var y := global_position.y
	if y < -1.0 or y > 2.5:
		if _plate:
			_plate.queue_free()
			_plate = null
		return
	var in_shadow := Shadow.at(get_world_3d().direct_space_state, global_position.x, global_position.z)
	if in_shadow and _plate == null:
		_plate = StaticBody3D.new()
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.4, 0.3, 1.4)
		c.shape = b
		c.position.y = -0.15
		_plate.add_child(c)
		_plate.collision_layer = 1 << 7
		_plate.collision_mask = 0
		_plate.set_meta("surf", "marble")
		get_parent().add_child(_plate)
		_plate.global_position = Vector3(global_position.x, 0, global_position.z)
		collision_mask |= 1 << 7
	elif _plate:
		if not in_shadow:
			_plate.queue_free()
			_plate = null
			sleeping = false
		elif Vector2(_plate.global_position.x - global_position.x, _plate.global_position.z - global_position.z).length() > 0.3:
			_plate.global_position = Vector3(global_position.x, 0, global_position.z)


func _exit_tree() -> void:
	if _plate and is_instance_valid(_plate):
		_plate.queue_free()


func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	if st.get_contact_count() == 0:
		return
	var hardest := 0.0
	var idx := 0
	for i in st.get_contact_count():
		var j := st.get_contact_impulse(i).length()
		if j > hardest:
			hardest = j
			idx = i
	var dv := hardest / maxf(mass, 0.1)
	if dv < 0.9 or _sound_wait > 0.0:
		return
	_sound_wait = 0.10
	var speed := maxf(dv, last_speed)
	var where := st.get_contact_collider_position(idx)
	var other := st.get_contact_collider_object(idx) as Node
	_hit.call_deferred(speed, where, other)


func _hit(speed: float, where: Vector3, other: Node) -> void:
	Audio.play_at("thud_" + surf, where, clampf(linear_to_db(speed / 9.0), -26.0, 2.0), randf_range(0.9, 1.1) * clampf(1.15 - mass * 0.004, 0.6, 1.2) / sqrt(size))
	struck.emit(speed, other)
	if other and is_instance_valid(other) and other.has_method("take_hit") and speed > 4.0 and not other is Player:
		other.take_hit({"damage": hurt_scale * speed * sqrt(mass) * 0.75, "pos": where, "dir": linear_velocity.normalized(), "kind": "prop", "source": self})
	if hp > 0.0 and speed > 5.0:
		take_hit({"damage": (speed - 4.0) * 5.0, "pos": where, "dir": Vector3.UP, "kind": "fall"})


func take_hit(h: Dictionary) -> void:
	if freeze and _suspended:
		owed += h.dir * h.damage * 0.22 / sqrt(maxf(mass, 0.5))      # a shot fired in a stopped instant still arrives
	elif not freeze:
		apply_impulse(h.dir * h.damage * 0.12 * sqrt(mass), h.pos - global_position)
	if hp <= 0.0:
		return
	hp -= h.damage
	if hp <= 0.0:
		smash(h.dir)


func smash(dir := Vector3.UP) -> void:
	broken.emit(self)
	Audio.play_at("break_" + surf, global_position, 0.0, randf_range(0.93, 1.07))
	var s: Array = Fx.SURF.get(surf, Fx.SURF.marble)
	Fx.burst(global_position, dir, s[0], 26, 5.0, 0.09 * size, 0.9, 80.0, true, -12.0, 0.05)
	if held and Game.player:
		Game.player.hands.held = null
	queue_free()


func set_size(s: float) -> void:
	s = clampf(s, 0.4, 2.5)
	var k := s / size
	size = s
	for c in get_children():
		if c is CollisionShape3D:
			var cs := c as CollisionShape3D
			cs.shape = _scaled(cs.shape, k)
			cs.position *= k
		elif c is Node3D:
			(c as Node3D).scale *= k
			(c as Node3D).position *= k
	mass = clampf(base_mass * s * s * s, 0.2, 4000.0)


static func _scaled(s: Shape3D, k: float) -> Shape3D:
	var o := s.duplicate() as Shape3D
	if o is BoxShape3D:
		o.size *= k
	elif o is SphereShape3D:
		o.radius *= k
	elif o is CylinderShape3D or o is CapsuleShape3D:
		o.radius *= k
		o.height *= k
	elif o is ConvexPolygonShape3D:
		var p: PackedVector3Array = o.points
		for i in p.size():
			p[i] *= k
		o.points = p
	return o


func save_state() -> Dictionary:
	return {"t": global_transform, "size": size, "gone": is_queued_for_deletion(), "owed": owed}


func load_state(d: Dictionary) -> void:
	global_transform = d.t
	if d.size != 1.0:
		set_size(d.size)
	owed = d.owed
	reset_physics_interpolation()
