class_name Shadow
extends RefCounted
## "A floor exists wherever a shadow falls." This is the physical half of that rule; the shadow
## floor shader is the visual half. Both ask the same question of the same sun and the same objects.

const CASTERS := 0b1011            # World | Props | Enemies
const PLANE_Y := 0.0

static var enabled := false
static var sun := Vector3(0.93, -0.199, -0.32)
static var burners: Array[SpotLight3D] = []


static func reset() -> void:
	enabled = false
	burners.clear()


static func set_sun(dir: Vector3) -> void:
	sun = dir.normalized()
	RenderingServer.global_shader_parameter_set("sd_sun_dir", sun)


## Is this point of the ground plane in shadow, and not being burned away by somebody's torch?
static func at(space: PhysicsDirectSpaceState3D, x: float, z: float) -> bool:
	if not enabled:
		return false
	var p := Vector3(x, PLANE_Y + 0.02, z)
	var q := PhysicsRayQueryParameters3D.create(p, p - sun * 140.0, CASTERS)
	q.hit_back_faces = true
	q.hit_from_inside = true
	if space.intersect_ray(q).is_empty():
		return false
	return not burned(p)


static func burned(p: Vector3) -> bool:
	for l in burners:
		if is_instance_valid(l) and l.visible and l.light_energy > 0.05:
			var to := p - l.global_position
			var d := to.length()
			if d < l.spot_range * 0.72 and to.normalized().dot(-l.global_basis.z) > cos(deg_to_rad(l.spot_angle * 0.82)):
				return true
	return false


## How much of a foot of the given radius is supported, 0..1.
static func support(space: PhysicsDirectSpaceState3D, pos: Vector3, radius: float) -> float:
	var n := 1.0 if at(space, pos.x, pos.z) else 0.0
	for i in 8:
		var a := TAU * i / 8.0
		if at(space, pos.x + cos(a) * radius, pos.z + sin(a) * radius):
			n += 1.0
	return n / 9.0
