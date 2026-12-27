class_name Unfall
extends Node3D
## The north arcade: forty pieces of a walkway that already fell. While the glass runs they are on
## their way back. Every piece is a real moving body, so it can carry you, crush nothing, and drop you.

signal settled

var pieces: Array[Dictionary] = []      # {body, home, away, order, t, goal, wobble}
var up := false
var low := false
var _shown := false


## Children are placed where they belong; "away" (where they fell to) and "order" ride along as metadata.
func _ready() -> void:
	for c in get_children():
		var body := c as AnimatableBody3D
		if body == null:
			continue
		body.sync_to_physics = true
		body.set_meta("temporary", true)
		pieces.append({"body": body, "home": body.transform, "away": body.get_meta("away"), "order": int(body.get_meta("order")), "t": 0.0, "delay": 0.0, "dir": 0})
		body.transform = body.get_meta("away")
		body.visible = false


func reveal() -> void:
	if _shown:
		return
	_shown = true
	for p in pieces:
		p.body.visible = true
		if p.order % 3 == 0:
			Fx.render_in(p.body, 1.6, Color(0.35, 0.95, 1.0), "")


func rise() -> void:
	reveal()
	up = true
	low = false
	for p in pieces:
		p.dir = 1
		p.delay = p.order * 0.16 * (1.0 - p.t)
	Audio.play_at("rubble_rise", to_global(Vector3(5, -6, -34)), 2.0, 1.0, 22.0)


func warn() -> void:
	low = true
	Audio.play_at("rubble_warn", to_global(Vector3(5, -2, -36)), 0.0, 1.0, 22.0)


func fall() -> void:
	up = false
	low = false
	for p in pieces:
		p.dir = -1
		p.delay = p.order * 0.10
	Audio.play_at("rubble_fall", to_global(Vector3(5, -6, -34)), 3.0, 1.0, 22.0)


func instant(v: bool) -> void:
	_shown = true
	up = v
	for p in pieces:
		p.body.visible = true
		p.t = 1.0 if v else 0.0
		p.dir = 0
		p.body.transform = p.home if v else p.away


func _physics_process(dt: float) -> void:
	dt *= Clock.flow
	var moving := false
	for p in pieces:
		if p.dir == 0:
			if low and p.t >= 1.0:
				var o := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.006
				p.body.transform = Transform3D(p.home.basis, p.home.origin + o)
			continue
		if p.delay > 0.0:
			p.delay -= dt
			moving = true
			continue
		p.t = clampf(p.t + dt * p.dir / (1.7 if p.dir > 0 else 2.6), 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - p.t, 3.0) if p.dir > 0 else 1.0 - pow(1.0 - p.t, 2.0)
		var a: Transform3D = p.away
		var b: Transform3D = p.home
		var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 0.92, e))
		p.body.transform = Transform3D(Basis(q), a.origin.lerp(b.origin, e))
		if p.t >= 1.0 or p.t <= 0.0:
			if p.dir > 0:
				p.body.transform = b
				Audio.play_at("rubble_lock", p.body.global_position, -8.0, randf_range(0.85, 1.15), 9.0)
			p.dir = 0
		moving = true
	if not moving and up and not low:
		pass
