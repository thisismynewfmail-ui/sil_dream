extends Weapon
## Close work. One triangle goes in; it comes out as many.

const DAMAGE := 11.0
const MAG := 6
const RANGE := 45.0
const PATTERN := [Vector2(0, 0), Vector2(0, 1), Vector2(-0.87, -0.5), Vector2(0.87, -0.5), Vector2(0, -0.5), Vector2(0.43, 0.25), Vector2(-0.43, 0.25), Vector2(-0.43, -0.5), Vector2(0.43, -0.5)]

var reloading := 0.0
var _pump: Node3D
var _tri: Node3D
var _pump_t := 1.0
var _angle := 0.0


func setup() -> void:
	title = "Tessellator"
	rest = Vector3(0.150, -0.165, -0.40)
	load_model("res://assets/models/tessellator.glb")
	_pump = part("ts_pump")
	_tri = part("ts_core")


func ammo() -> Array:
	return [Game.stats.tris_mag, Game.stats.tris]


func on_draw() -> void:
	reloading = 0.0


func primary(down: bool) -> void:
	if not down or cooldown > 0.0:
		return
	if reloading > 0.0 and Game.stats.tris_mag > 0:
		reloading = 0.0
	if reloading > 0.0:
		return
	if Game.stats.tris_mag <= 0:
		if Game.stats.tris > 0:
			reload()
		else:
			Audio.play("dry", -8.0)
			cooldown = 0.3
		return
	Game.stats.tris_mag -= 1
	Game.stats_changed.emit()
	cooldown = 0.78
	_pump_t = 0.0
	_angle += 0.7
	rig.recoil(1.5, 0.95, randf_range(-0.3, 0.3))
	player.kick_view(0.026, randf_range(-0.008, 0.008))
	Audio.play("tess_fire", -1.0, randf_range(0.96, 1.04))
	var cam := player.camera.global_basis
	var from := player.eye_position()
	var muzzle := player.camera.global_transform * Vector3(0.14, -0.12, -0.8)
	Fx.flash(muzzle, Color(0.3, 1.0, 0.8), 3.0, 6.0, 0.09)
	var space := get_world_3d().direct_space_state
	var hits := {}
	for p: Vector2 in PATTERN:
		var o := p.rotated(_angle) * 0.055
		var dir := (player.aim() + cam.x * o.x + cam.y * o.y).normalized()
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * RANGE, 0b1011, [player.get_rid()]))
		var end: Vector3 = h.position if not h.is_empty() else from + dir * RANGE
		Fx.beam(muzzle, end, Color(0.35, 1.0, 0.82), 0.014, 0.10, 1.8)
		if h.is_empty():
			continue
		_stick(h, dir)
		var t: Node = h.collider
		while t and not t.has_method("take_hit"):
			t = t.get_parent() if not t is Window else null
		if t:
			if not hits.has(t):
				hits[t] = {"n": 0, "pos": h.position, "normal": h.normal}
			hits[t].n += 1
		else:
			Fx.burst(h.position, h.normal, Color(0.35, 1.0, 0.82), 3, 3.0, 0.03, 0.4, 50.0, true, -10.0, 1.0)
	for t: Node in hits:
		t.take_hit({"damage": DAMAGE * hits[t].n * (1.0 + 0.2 * Game.upgrades.samples), "pos": hits[t].pos, "dir": player.aim(), "kind": "tri", "bounces": 0, "force": 2.0 * hits[t].n, "source": player, "normal": hits[t].normal})
	if not hits.is_empty() or true:
		Audio.play_at("tess_hit", from + player.aim() * 4.0, -10.0)


func _stick(h: Dictionary, dir: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Fx._shard_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.95, 0.78)
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.9, 0.7)
	mat.emission_energy_multiplier = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.2
	m.material_override = mat
	var par: Node = h.collider if h.collider is Node3D else Fx
	par.add_child(m)
	m.global_transform = Transform3D(Basis.looking_at(-dir if absf(dir.y) < 0.98 else Vector3.FORWARD).rotated(dir, randf() * TAU).scaled(Vector3.ONE * 0.09), h.position)
	m.rotate_object_local(Vector3.RIGHT, PI * 0.5 + randf_range(-0.4, 0.4))
	var t := m.create_tween()
	t.tween_interval(4.0)
	t.tween_property(m, "scale", Vector3.ONE * 0.001, 0.5)
	t.tween_callback(m.queue_free)


func reload() -> void:
	if reloading > 0.0 or Game.stats.tris_mag >= MAG or Game.stats.tris <= 0:
		return
	reloading = 0.5


func update(dt: float) -> void:
	_pump_t = minf(1.0, _pump_t + dt / 0.62)
	if _pump:
		var k := smoothstep(0.30, 0.52, _pump_t) * (1.0 - smoothstep(0.62, 0.88, _pump_t))
		_pump.position.z = 0.09 * k
		if _pump_t > 0.36 and _pump_t - dt / 0.62 <= 0.36:
			Audio.play("tess_pump", -7.0)
	if _tri:
		_tri.rotate_object_local(Vector3.FORWARD, dt * (1.0 + 14.0 * (1.0 - _pump_t)))
	if reloading > 0.0:
		reloading -= dt
		model.rotation.x = lerpf(model.rotation.x, -0.42, 1.0 - exp(-12.0 * dt))
		model.rotation.z = lerpf(model.rotation.z, 0.30, 1.0 - exp(-12.0 * dt))
		if reloading <= 0.0:
			Game.stats.tris_mag += 1
			Game.stats.tris -= 1
			Game.stats_changed.emit()
			Audio.play("tess_load", -7.0, randf_range(0.95, 1.05))
			if Game.stats.tris_mag < MAG and Game.stats.tris > 0:
				reloading = 0.36
	else:
		model.rotation = model.rotation.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
