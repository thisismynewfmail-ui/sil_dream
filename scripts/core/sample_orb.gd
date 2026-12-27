class_name SampleOrb
extends MeshInstance3D
## One sample: a single point of light that wants to be part of a picture.

static var _m: SphereMesh
static var _mat: StandardMaterial3D
var vel := Vector3.ZERO
var age := 0.0


func _ready() -> void:
	if _m == null:
		_m = SphereMesh.new()
		_m.radius = 0.045
		_m.height = 0.09
		_m.radial_segments = 10
		_m.rings = 5
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.albedo_color = Color(1.0, 0.93, 0.62) * 2.2
	mesh = _m
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(dt: float) -> void:
	age += dt
	var p := Game.player
	if p == null:
		queue_free()
		return
	var to := p.eye_position() - Vector3(0, 0.5, 0) - global_position
	if age > 0.55:
		vel = vel.lerp(to.normalized() * (6.0 + age * 7.0), 1.0 - exp(-7.0 * dt))
	else:
		vel.y -= 9.0 * dt
		if global_position.y < 0.08 and global_position.y > -0.5 and vel.y < 0:
			vel.y *= -0.4
	global_position += vel * dt
	if to.length() < 0.5 or age > 6.0:
		Game.add_samples(1)
		Audio.play("sample", -14.0, randf_range(0.95, 1.3))
		queue_free()
