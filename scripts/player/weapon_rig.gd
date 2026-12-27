class_name WeaponRig
extends Node3D
## Holds the tools, and gives them weight: sway, bob, recoil, raise and lower.

signal switched(w: Weapon)

const ORDER := ["raytracer", "gizmo", "tessellator"]
const SCRIPTS := {"raytracer": "res://scripts/player/raytracer.gd", "gizmo": "res://scripts/player/gizmo.gd", "tessellator": "res://scripts/player/tessellator.gd"}

var player: Player
var weapons := {}
var current: Weapon = null
var aim_fov := 0.0
var lowered := false
var _want := ""
var _raise := 0.0
var _sway := Vector2.ZERO
var _rec := Vector3.ZERO           # back, up, roll
var _rec_v := Vector3.ZERO
var _bob_t := 0.0
var _land := 0.0


func _ready() -> void:
	player.landed.connect(func(s: float) -> void: _land = clampf(s * 0.006, 0.0, 0.06))


func restore() -> void:
	for id: String in Game.stats.weapons:
		_make(id)
	if Game.stats.weapon != "":
		_want = Game.stats.weapon


func add(id: String, draw := true) -> void:
	if not id in Game.stats.weapons:
		Game.stats.weapons.append(id)
	_make(id)
	if draw:
		select(id)
		Hud.hint(id, 0.8)
		if Game.stats.weapons.size() == 2:
			Hud.hint("weapons", 1.0)


func _make(id: String) -> void:
	if weapons.has(id) or not SCRIPTS.has(id):
		return
	var w: Weapon = load(SCRIPTS[id]).new()
	w.id = id
	w.player = player
	w.rig = self
	add_child(w)
	w.setup()
	w.visible = false
	weapons[id] = w


func select(id: String) -> void:
	if weapons.has(id) and _want != id:
		_want = id


func holster() -> void:
	_want = ""


func lower(v: bool) -> void:
	lowered = v


func move_factor() -> float:
	return 1.0 if player.hands.held == null else clampf(1.05 - player.hands.held.mass / 900.0, 0.55, 1.0)


func recoil(back: float, up: float, roll := 0.0) -> void:
	_rec_v += Vector3(back, up, roll) * 26.0


func wants_mouse(rel: Vector2) -> bool:
	_sway += rel * 0.0009
	return current != null and current.wants_mouse(rel)


func _unhandled_input(e: InputEvent) -> void:
	if player.locked or player.dead or player.use_locked_to or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if e.is_action("weapon_next") or e.is_action("weapon_prev"):
		if e.is_pressed():
			var dir := 1 if e.is_action("weapon_next") else -1
			if current and current.wheel(dir):
				return
			_cycle(dir)
		return
	for i in ORDER.size():
		if e.is_action_pressed("weapon_%d" % (i + 1)):
			select(ORDER[i])
	if current == null or lowered or _raise < 0.6:
		return
	if e.is_action_pressed("fire"):
		current.primary(true)
	elif e.is_action_released("fire"):
		current.primary(false)
	elif e.is_action_pressed("alt_fire"):
		current.secondary(true)
	elif e.is_action_released("alt_fire"):
		current.secondary(false)
	elif e.is_action_pressed("reload"):
		current.reload()


func _cycle(dir: int) -> void:
	var have: Array = ORDER.filter(func(x: String) -> bool: return weapons.has(x))
	if have.is_empty():
		return
	var i := have.find(_want)
	select(have[posmod(i + dir, have.size())])


func _process(dt: float) -> void:
	var up := current != null and _want == current.id and not lowered and not player.dead
	_raise = move_toward(_raise, 1.0 if up else 0.0, dt * (4.5 if up else 6.0))
	if _raise <= 0.0 and (current == null or _want != current.id):
		if current:
			current.on_holster()
			current.visible = false
		current = weapons.get(_want)
		aim_fov = 0.0
		if current:
			current.visible = true
			current.on_draw()
			Game.stats.weapon = current.id
			Audio.play("draw", -12.0)
		switched.emit(current)
	if current == null:
		return
	current.cooldown = maxf(0.0, current.cooldown - dt)
	current.update(dt)
	# springs
	var sub := clampi(ceili(dt / 0.008), 1, 12)
	for i in sub:
		var h := minf(dt, 0.096) / sub
		_rec_v += (-_rec * 230.0 - _rec_v * 21.0) * h
		_rec += _rec_v * h
	_rec = _rec.limit_length(1.2)
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * dt)).limit_length(0.07)
	_land = lerpf(_land, 0.0, 1.0 - exp(-8.0 * dt))
	var sp := Vector2(player.velocity.x, player.velocity.z).length()
	var ground := player.is_on_floor() or player.on_shadow
	_bob_t += dt * (sp * 1.45 if ground else 0.6)
	var amt := clampf(sp / Player.WALK, 0.0, 1.4) * (1.0 if ground else 0.25) * (0.35 if aim_fov > 0.0 else 1.0)
	var bob := Vector3(cos(_bob_t) * 0.0085, -absf(sin(_bob_t)) * 0.0100, 0) * amt
	var idle := Vector3(sin(Clock.count * 0.0 + Time.get_ticks_msec() * 0.0009) * 0.0016, sin(Time.get_ticks_msec() * 0.0013) * 0.0020, 0)
	var e := 1.0 - pow(1.0 - _raise, 3.0)
	var run := clampf((sp - Player.WALK - 0.6) / 1.8, 0.0, 1.0) if ground and aim_fov <= 0.0 else 0.0
	var pos := current.rest
	if aim_fov > 0.0:
		pos = pos.lerp(Vector3(pos.x * 0.55, pos.y * 0.86, pos.z), 0.8)
	position = pos + bob + idle + Vector3(-_sway.x, _sway.y - _land, 0) + Vector3(0, _rec.y * 0.10, _rec.x * 0.12) + Vector3(0, -0.30, 0.10) * (1.0 - e) + Vector3(-0.02, -0.035, 0.03) * run
	rotation = Vector3(_rec.y * 1.1 - (1.0 - e) * 0.9 - run * 0.28, -_sway.x * 1.6 + run * 0.30, _rec.z - _sway.x * 1.2) + current.rest_rot
