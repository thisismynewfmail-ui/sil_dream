class_name Understudy
extends Enemy
## Visible to Camera: OFF.  Visible in Reflections: ON.  Cast Shadows: ON.
## It is only ever in the floor. It would like to be standing where you are.

const SPEED := 1.35
const TOUCH := 0.85

var skeleton: Skeleton3D
var stagger := 0.0
var passive := false                    # some of them only watch
var _walk := 0.0
var _reach := 0.0
var _seen := 0.0
var _bones := {}
var _rest := {}
var _meshes: Array[MeshInstance3D] = []
var _loop: AudioStreamPlayer3D
var _step := 0.0
var _model: Node3D
var _target := Vector3.INF
var _fade := 0.0


func _ready() -> void:
	max_hp = 62.0
	worth = 6
	super()
	set_meta("surf", "silicone")
	collision_layer = 1 << 5            # only a ray that has already bounced can find this layer
	collision_mask = 0
	_model = load("res://assets/models/understudy.glb").instantiate()
	add_child(_model)
	skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.layers = PlanarMirror.LAYER_REFLECTION_ONLY
		m.material_override = load("res://assets/materials/understudy_skin.tres")
		_meshes.append(m)
		var s: MeshInstance3D = m.duplicate()      # the shadow is allowed to be real
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.layers = 1 << 1
		s.set_meta("no_bounds", true)
		m.get_parent().add_child(s)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in skeleton.get_bone_count():
		_bones[skeleton.get_bone_name(n)] = n
		_rest[skeleton.get_bone_name(n)] = skeleton.get_bone_rest(n).basis.get_rotation_quaternion()
	var c := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.34
	cs.height = 1.85
	c.shape = cs
	c.position.y = 0.93
	add_child(c)
	_walk = randf() * 10.0
	_pose(0.0)


func use_text(_p: Player) -> String:
	return ""


func take_hit(h: Dictionary) -> void:
	if dead or h.get("bounces", 0) < 1:
		return
	hp -= h.damage
	stagger = 0.75
	awake = true
	passive = false
	hit_marker(hp <= 0.0)
	Audio.play_at("under_hit", global_position + Vector3(0, 1, 0), 0.0, randf_range(0.95, 1.05))
	velocity = Vector3(h.dir.x, 0, h.dir.z).normalized() * 3.2
	_flash()
	if hp <= 0.0:
		dead = true
		killed.emit(self)
		Audio.play_at("under_die", global_position + Vector3(0, 1, 0), 2.0)
		for m in _meshes:
			m.layers = 1 << 1
		Fx.derender(self, Vector3(0, 0.6, 0), 1.5, Color(1.0, 0.62, 0.72))
		Fx.samples(global_position + Vector3(0, 1, 0), worth)
		queue_free()


## For an instant it is somewhere a camera can see.
func _flash() -> void:
	for m in _meshes:
		var g: MeshInstance3D = m.duplicate()
		g.layers = 1 << 1
		g.material_override = Fx.wire_material(Color(1.0, 0.55, 0.70), 1.6)
		m.get_parent().add_child(g)
		get_tree().create_timer(0.22).timeout.connect(g.queue_free)


func stand_at(p: Vector3) -> void:
	_target = p


## Marble reflects less the more steeply you look at it, so it has to shine harder the nearer it gets.
func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var near := clampf(1.0 - (c.global_position.distance_to(global_position) - 1.5) / 10.0, 0.0, 1.0)
	var g := lerpf(0.30, 3.0, near * near) * (0.92 + 0.08 * sin(_walk * 3.0)) * (0.55 if passive else 1.0)
	for m in _meshes:
		m.set_instance_shader_parameter("glow", g)


func _physics_process(dt: float) -> void:
	if dead or Clock.flow < 0.01:
		return
	var p := Game.player
	if p == null:
		return
	var to := p.global_position - global_position
	to.y = 0
	var d := to.length()
	stagger = maxf(0.0, stagger - dt)
	if passive:
		if d > 0.1:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(to.x, to.z), 1.0 - exp(-2.0 * dt))
		_walk += dt * 0.2
		_pose(0.0)
		return
	if not awake:
		if d < 14.0:
			awake = true
			Audio.play_at("under_wake", global_position + Vector3(0, 1, 0), 0.0)
			_loop = Audio.loop_on("under_loop", self, -4.0, 3.0, 16.0)
		_pose(0.0)
		return
	var v := Vector3.ZERO
	if stagger > 0.0:
		v = velocity * (stagger / 0.75)
	elif p.locked or p.dead:
		v = Vector3.ZERO
	elif d > TOUCH * 0.7:
		v = to.normalized() * (SPEED * (1.0 + clampf((8.0 - d) / 16.0, 0.0, 0.5)))
	var next := global_position + v * dt
	if _ground(next):
		global_position = next
	elif _ground(global_position + Vector3(v.x, 0, 0) * dt):
		global_position += Vector3(v.x, 0, 0) * dt
	elif _ground(global_position + Vector3(0, 0, v.z) * dt):
		global_position += Vector3(0, 0, v.z) * dt
	if stagger <= 0.0:
		velocity = v
		if d > 0.05:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * dt))
	var sp := v.length()
	_walk += sp * dt * 2.7
	_step += sp * dt
	if _step > 0.72:                    # the floor remembers being stood on
		_step = 0.0
		Audio.play_at("under_step", global_position, -9.0, randf_range(0.9, 1.1))
		Fx.ring(global_position + Vector3(0, 0.012, 0), 0.38, Color(1.0, 0.72, 0.80), 0.7, 0.35)
	_reach = move_toward(_reach, 1.0 if d < 3.4 and stagger <= 0.0 else 0.0, dt * 2.2)
	if d < TOUCH and absf(p.global_position.y) < 1.0 and stagger <= 0.0 and not p.dead and not p.locked:
		_seen += dt
		p.sand(0.25)
		if _seen > 0.35:
			_seen = 0.0
			p.damage(6.5, global_position + Vector3(0, 1.5, 0))
			Audio.play("under_touch", -5.0)
			Hud.hint("reflection", 0.5)            # only now: finding it by yourself is the good part
	_pose(clampf(sp / SPEED, 0.0, 1.0))


func _ground(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p + Vector3(0, -0.4, 0), 1))
	return not h.is_empty() or Shadow.at(space, p.x, p.z)


func _rot(bone: String, e: Vector3) -> void:
	if _bones.has(bone):
		skeleton.set_bone_pose_rotation(_bones[bone], _rest[bone] * Quaternion.from_euler(e))


## A walk with nobody in it: every joint is right, and none of them means anything.
func _pose(sp: float) -> void:
	var s := sin(_walk * PI)
	var c := cos(_walk * PI)
	_rot("thigh_l", Vector3(s * 0.50 * sp, 0, 0))
	_rot("thigh_r", Vector3(-s * 0.50 * sp, 0, 0))
	_rot("shin_l", Vector3(-maxf(0.0, -c) * 0.85 * sp - 0.05, 0, 0))
	_rot("shin_r", Vector3(-maxf(0.0, c) * 0.85 * sp - 0.05, 0, 0))
	_rot("spine", Vector3(0.03 + 0.10 * _reach, s * 0.07 * sp, 0))
	_rot("chest", Vector3(0.02, -s * 0.11 * sp, 0))
	_rot("head", Vector3(0.04 - 0.10 * _reach, 0, sin(_walk * 0.9) * 0.05 + 0.10 * _reach))
	var up := _reach * 1.35
	_rot("arm_l", Vector3(-s * 0.42 * sp * (1.0 - _reach) + up, 0, 0.10 - 0.15 * _reach))
	_rot("arm_r", Vector3(s * 0.42 * sp * (1.0 - _reach) + up, 0, -0.10 + 0.15 * _reach))
	_rot("fore_l", Vector3(0.18 + 0.25 * _reach, 0, 0))
	_rot("fore_r", Vector3(0.18 + 0.25 * _reach, 0, 0))
