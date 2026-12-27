class_name Sundial
extends Node3D
## You do not turn the dial. You turn the sun. Every shadow in the picture is geared to it.

signal turned(theta: float)
signal first_turned

const ELEVATION := 11.5
const LIMIT := 120.0
const HOURS := {-120: "VI", -100: "VII", -80: "VIII", -60: "IX", -40: "X", -20: "XI", 0: "XII", 20: "I", 40: "II", 60: "III", 80: "IV", 100: "V", 120: "VI"}

@export var theta := 71.0               # direction shadows point, degrees clockwise from north (-Z)
@export var sun: DirectionalLight3D
@export var sweep := 0.0                # degrees a second, when the clock is doing the turning

var _target := 71.0
var _held := false
var _drum: Node3D
var _used := false
var _creak := 0.0
var _last := 71.0
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group("persist")
	add_to_group("gizmo")
	var m: Node3D = load("res://assets/models/sundial.glb").instantiate()
	add_child(m)
	_drum = m.find_child("sundial_drum", true, false)
	for n: String in ["sundial_drum", "sundial_face"]:
		var mi := m.find_child(n, true, false) as MeshInstance3D
		var b := StaticBody3D.new()
		b.set_meta("surf", "metal" if n == "sundial_drum" else "marble")
		var c := CollisionShape3D.new()
		if n == "sundial_drum":
			var cy := CylinderShape3D.new()
			cy.radius = 1.85
			cy.height = 0.445
			c.shape = cy
			c.position.y = 0.2225
		else:
			c.shape = mi.mesh.create_trimesh_shape()
		b.add_child(c)
		add_child(b)
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.02
	tm.outer_radius = 2.07
	tm.rings = 96
	tm.ring_segments = 8
	_ring.mesh = tm
	_ring.position.y = 0.23
	_ring.set_meta("no_bounds", true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(0.25, 0.55, 1.0) * 1.8
	_ring.material_override = mt
	_ring.visible = false
	add_child(_ring)
	_target = theta
	_last = theta
	apply()


static func direction(t: float, elev := ELEVATION) -> Vector3:
	var a := deg_to_rad(t)
	var e := deg_to_rad(elev)
	return Vector3(sin(a) * cos(e), -sin(e), -cos(a) * cos(e))


func apply() -> void:
	var d := direction(theta)
	if sun:
		sun.look_at_from_position(sun.global_position, sun.global_position + d)
	Shadow.set_sun(d)
	if _drum:
		_drum.rotation.y = -deg_to_rad(theta)
	turned.emit(theta)


func hour_name() -> String:
	var h := roundi(theta / 20.0) * 20
	if absf(theta - h) < 2.5 and HOURS.has(h):
		return HOURS[h]
	return ""


func _physics_process(dt: float) -> void:
	if sweep != 0.0:
		theta = wrapf(theta + sweep * dt * Clock.flow, -180.0, 180.0)
		_target = clampf(theta, -LIMIT, LIMIT)
		apply()
		return
	if absf(theta - _target) > 0.01:
		theta = lerpf(theta, _target, 1.0 - exp(-7.0 * dt))
		if absf(theta - _target) < 0.03:
			theta = _target
		_creak += absf(theta - _last)
		_last = theta
		if _creak > 3.3:
			_creak = 0.0
			Audio.play_at("dial_click", global_position, -7.0, randf_range(0.94, 1.06))
		apply()


func _moved() -> void:
	if not _used:
		_used = true
		first_turned.emit()


# ------------------------------------------------------------ Gizmo interface
func gizmo_begin(_p: Player) -> bool:
	if sweep != 0.0:
		return false
	_held = true
	_ring.visible = true
	return true


func gizmo_drag(rel: Vector2) -> void:
	_target = clampf(_target + rel.x * 0.22, -LIMIT, LIMIT)
	_moved()


func gizmo_end() -> void:
	_held = false
	_ring.visible = false
	var h := roundf(_target / 20.0) * 20.0
	if absf(_target - h) < 7.0:            # it wants to be an hour
		_target = h
	Audio.play_at("dial_set", global_position, -4.0)


func gizmo_text() -> String:
	var h := hour_name()
	return ("Hold and turn" if not _held else "Turning") + ("  —  " + h if h != "" else "")


func gizmo_bounds() -> AABB:
	return AABB(Vector3(-1.87, 0, -1.87), Vector3(3.74, 0.47, 3.74))


# by hand: one hour at a time, for anyone without the tool
func use_text(p: Player) -> String:
	if sweep != 0.0 or (p.rig.current and p.rig.current.id == "gizmo"):
		return ""
	var h := hour_name()
	return "Push the dial on an hour" + (" (now %s)" % h if h != "" else "")


func use(_p: Player) -> void:
	var h := (floorf(_target / 20.0 + 0.01) + 1.0) * 20.0
	_target = h if h <= LIMIT else -LIMIT
	Audio.play_at("dial_set", global_position, -4.0)
	_moved()


func save_state() -> Dictionary:
	return {"theta": _target, "used": _used}


func load_state(d: Dictionary) -> void:
	theta = d.theta
	_target = theta
	_last = theta
	_used = d.used
	apply()
