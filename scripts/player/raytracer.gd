extends Weapon
## Fires one ray. The ray does what rays do: it carries on until something absorbs it.
## Marble, metal and glass do not absorb it.

const DAMAGE := 22.0
const BONUS := 0.65             # extra per bounce
const RATE := 0.17
const MAG := 12
const RANGE := 180.0
const COLORS := [Color(1.0, 0.96, 0.86), Color(0.30, 0.95, 1.0), Color(1.0, 0.35, 0.90), Color(1.0, 0.85, 0.20), Color(0.5, 1.0, 0.4), Color(1.0, 0.3, 0.2)]
const FIRST := 0b1001111               # World, Props, (player excluded), Enemies
const AFTER := 0b1101111             # ... and the Understudies, once the ray is a reflection

var reloading := 0.0
var preview := false
var _prism: Node3D
var _spin := 0.0
var _dots: Array[MeshInstance3D] = []
var _cell: Node3D
var _lamps: Array[MeshInstance3D] = []
var _hint_t := 0.0


func setup() -> void:
	title = "Raytracer"
	rest = Vector3(0.135, -0.150, -0.36)
	load_model("res://assets/models/raytracer.glb")
	_prism = part("rt_prism")
	_cell = part("rt_cell")
	for i in 5:
		var l := part("rt_lamp_%d" % i)
		if l:
			_lamps.append(l)
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 8
	sm.rings = 4
	for i in 90:
		var d := MeshInstance3D.new()
		d.mesh = sm
		d.top_level = true
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.layers = 1 << 1
		d.visible = false
		add_child(d)
		_dots.append(d)
	_light_lamps()


func ammo() -> Array:
	return [Game.stats.rays_mag, Game.stats.rays]


func on_draw() -> void:
	reloading = 0.0
	_light_lamps()


func on_holster() -> void:
	secondary(false)


func _light_lamps() -> void:
	for i in _lamps.size():
		var on := i < Game.ray_depth()
		_lamps[i].set_instance_shader_parameter("tint", COLORS[(i + 1) % COLORS.size()] if on else Color(0.12, 0.12, 0.14))
		_lamps[i].set_instance_shader_parameter("glow", 1.0 if on else 0.0)


func primary(down: bool) -> void:
	if not down or cooldown > 0.0 or reloading > 0.0:
		return
	if Game.stats.rays_mag <= 0:
		if Game.stats.rays > 0:
			reload()
		else:
			Audio.play("dry", -8.0)
			cooldown = 0.25
		return
	Game.stats.rays_mag -= 1
	Game.stats_changed.emit()
	cooldown = RATE
	_spin += 9.0
	rig.recoil(0.42, 0.34, randf_range(-0.10, 0.10))
	player.kick_view(0.007, randf_range(-0.003, 0.003))
	Audio.play("ray_fire", -4.0, randf_range(0.97, 1.03))
	var from := player.eye_position()
	var spread: float = 0.0045 * pow(0.6, Game.upgrades.samples) * (0.3 if preview else 1.0) + (0.006 if player.velocity.length() > 5.0 else 0.0)
	var dir := (player.aim() + player.camera.global_basis * Vector3(randfn(0, spread), randfn(0, spread), 0)).normalized()
	var muzzle := player.camera.global_transform * Vector3(0.15, -0.115, -0.62)
	Fx.flash(muzzle, COLORS[0], 1.6, 4.0, 0.07)
	var path := trace(from, dir)
	var a := muzzle
	for i in path.size():
		var s: Dictionary = path[i]
		var col: Color = COLORS[mini(i, COLORS.size() - 1)]
		Fx.beam(a, s.end, col, 0.030 + 0.008 * i, 0.16 + 0.05 * i, 3.2)
		a = s.end
		if s.hit.is_empty():
			continue
		if s.bounce:
			Fx.burst(s.end, s.hit.normal, COLORS[mini(i + 1, COLORS.size() - 1)], 7, 3.5, 0.020, 0.3, 60.0, false, -4.0, 3.0)
			Audio.play_at("ray_bounce", s.end, -5.0, 1.0 + 0.16 * i)
		else:
			_land(s.hit, s.dir, i)
	if path.size() > 1 and not Game.flag("bounced"):
		Game.set_flag("bounced")


func _land(h: Dictionary, dir: Vector3, bounces: int) -> void:
	var o: Node = h.collider
	while o and not o.has_method("take_hit"):
		o = o.get_parent() if not o is Window else null
	var dmg: float = DAMAGE * (1.0 + BONUS * bounces) * (1.0 + 0.2 * Game.upgrades.samples)
	if o:
		o.take_hit({"damage": dmg, "pos": h.position, "dir": dir, "kind": "ray", "bounces": bounces, "source": player, "normal": h.normal})
	Fx.impact(h.position, h.normal, Surf.of(h.collider), 1.0 + 0.3 * bounces)


## Follows the ray. Each entry: {end, hit, bounce, dir}. Shadow-floor reflects, exactly as marble does.
func trace(from: Vector3, dir: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var space := get_world_3d().direct_space_state
	var left := RANGE
	var ex: Array[RID] = [player.get_rid()]
	for i in Game.ray_depth() + 1:
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * left, FIRST if i == 0 else AFTER, ex)
		q.collide_with_areas = false
		var h := space.intersect_ray(q)
		var end: Vector3 = h.position if not h.is_empty() else from + dir * left
		var floor_hit := false
		if dir.y < -0.001 and Shadow.enabled and from.y > 0.0:
			var t := -from.y / dir.y
			var p := from + dir * t
			if t < from.distance_to(end) - 0.01 and Shadow.at(space, p.x, p.z):
				end = Vector3(p.x, 0.0, p.z)
				h = {"position": end, "normal": Vector3.UP, "collider": player.get_parent()}
				floor_hit = true
		var can := i < Game.ray_depth() and not h.is_empty() and (floor_hit or Surf.shiny(h.collider)) and not (h.collider is Node and _is_target(h.collider))
		out.append({"end": end, "hit": h, "bounce": can, "dir": dir})
		if not can:
			break
		left -= from.distance_to(end)
		if left <= 0.5:
			break
		var n: Vector3 = h.normal
		dir = dir.bounce(n).normalized()
		from = end + n * 0.004
	return out


func _is_target(n: Node) -> bool:
	while n:
		if n.is_in_group("enemies"):
			return true
		n = n.get_parent()
	return false


func secondary(down: bool) -> void:
	preview = down
	rig.aim_fov = 52.0 if down else 0.0
	if not down:
		for d in _dots:
			d.visible = false
	else:
		Audio.play("ray_preview", -16.0)


func reload() -> void:
	if reloading > 0.0 or Game.stats.rays_mag >= MAG or Game.stats.rays <= 0:
		return
	reloading = 1.05
	Audio.play("ray_reload", -5.0)


func update(dt: float) -> void:
	_spin = lerpf(_spin, 0.6, 1.0 - exp(-3.5 * dt))
	if _prism:
		_prism.rotate_object_local(Vector3.FORWARD, _spin * dt)
	if reloading > 0.0:
		var before := reloading
		reloading -= dt
		var t := 1.0 - reloading / 1.05
		model.rotation = Vector3(-0.55, 0.35, 0.50) * sin(clampf(t, 0, 1) * PI)
		model.position = Vector3(-0.02, -0.045, 0.02) * sin(clampf(t, 0, 1) * PI)
		if _cell:
			_cell.position.z = 0.16 * smoothstep(0.12, 0.35, t) * (1.0 - smoothstep(0.55, 0.78, t))
		if before > 0.42 and reloading <= 0.42:
			var need := mini(MAG - Game.stats.rays_mag, Game.stats.rays)
			Game.stats.rays_mag += need
			Game.stats.rays -= need
			Game.stats_changed.emit()
		if reloading <= 0.0:
			model.rotation = Vector3.ZERO
			model.position = Vector3.ZERO
	if _cell:
		_cell.scale = Vector3.ONE
		var fill := float(Game.stats.rays_mag) / MAG
		for m in _cell.find_children("*glow*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).set_instance_shader_parameter("glow", 0.15 + fill)
	if preview and rig._raise > 0.8:
		_draw_preview()


## Alt-fire: see where a ray would go before you spend it.
func _draw_preview() -> void:
	var path := trace(player.eye_position(), player.aim())
	var k := 0
	var a := player.camera.global_transform * Vector3(0.10, -0.08, -0.6)
	for i in path.size():
		var b: Vector3 = path[i].end
		var L := a.distance_to(b)
		var gap := 0.42 if i == 0 else 0.30
		var s := 1.2 if i == 0 else 0.15
		while s < minf(L, 40.0) and k < _dots.size():
			var d := _dots[k]
			var p := a.lerp(b, s / L)
			d.visible = true
			d.global_position = p
			var cd := p.distance_to(player.eye_position())
			d.scale = Vector3.ONE * (0.012 + cd * 0.0016)
			d.material_override = _dot_mat(i)
			k += 1
			s += gap + cd * 0.028
		a = b
	for j in range(k, _dots.size()):
		_dots[j].visible = false


static var _dm: Array[StandardMaterial3D] = []
func _dot_mat(i: int) -> StandardMaterial3D:
	if _dm.is_empty():
		for c: Color in COLORS:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = c * 1.6
			_dm.append(m)
	return _dm[mini(i, _dm.size() - 1)]
