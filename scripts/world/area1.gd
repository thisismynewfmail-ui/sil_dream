extends Node3D
## Section One, The Colonnade of Hours. Directs the scene; the systems do the work.

const POSTCARD := {"pos": Vector3(-4.31, 2.37, 7.71), "yaw": -45.03, "pitch": -8.62, "fov": 52.6}
const MUSIC := {
	0: {"still": 1.0},
	1: {"still": 0.7, "pulse": 0.75, "glass": 0.65},
	2: {"still": 0.5, "pulse": 0.85, "glass": 0.7, "choir": 0.75, "bass": 0.6},
	3: {"pulse": 1.0, "choir": 0.9, "glass": 0.6, "bass": 1.0, "drums": 1.0, "strings": 1.0},
}

@onready var sun: DirectionalLight3D = $Sun
@onready var dial: Sundial = $Sundial
@onready var glass: Hourglass = $Hourglass
@onready var old_man: Grandfather = $Grandfather
@onready var unfall: Unfall = $Unfall
@onready var loop: LoopArcade = $LoopArcade
@onready var grid: Grid = $Grid
@onready var mirror: PlanarMirror = $Mirror
@onready var beyond: Node3D = $Beyond          # everything outside the original frame
@onready var steps: Node3D = $Steps
@onready var exit_door: Node3D = $Exit

var combat := 0.0
var _presence := 0.0
var _presence_goal := 0.0
var _floor_mat: ShaderMaterial
var _strike := 0
var _striking := false
var _watcher: Understudy
var _pa_t := 0.0
var _last_layers := {}


func _ready() -> void:
	_floor_mat = load("res://assets/materials/shadowfloor.tres")
	Shadow.reset()
	Shadow.enabled = true
	Fx.clear()
	mirror.set_quality(Settings.v.mirror)
	Settings.changed.connect(func() -> void: mirror.set_quality(Settings.v.mirror))
	dial.first_turned.connect(_on_sun)
	glass.flipped.connect(_on_flip)
	glass.running_low.connect(unfall.warn)
	glass.ran_out.connect(unfall.fall)
	old_man.wound.connect(_begin_strike)
	old_man.released.connect(_go_quietly)
	loop.lap.connect(_on_lap)
	Clock.stage_changed.connect(func(_s: int) -> void: _score())
	Game.flag_changed.connect(_on_flag)
	exit_door.get_node("Use").used.connect(func(_p: Player) -> void: _leave())
	Game.level_ready(self)
	await get_tree().physics_frame
	await get_tree().physics_frame
	grid.build()
	var p := Game.player
	Shadow.burners.append(p.torch)
	if not Game.flag("a1_arrived"):
		_arrive()
	else:
		_resume()


func _exit_tree() -> void:
	Shadow.reset()
	RenderingServer.global_shader_parameter_set("sd_mirror_plane", Vector4(0, 1, 0, -1e6))


# ------------------------------------------------------------ arriving
## The first thing you see is the reference picture, from the place it was made.
func _arrive() -> void:
	var p := Game.player
	Clock.set_stage(0, true)
	_floor_mat.set_shader_parameter("presence", 0.0)
	p.teleport(POSTCARD.pos, deg_to_rad(POSTCARD.yaw), deg_to_rad(POSTCARD.pitch))
	p.locked = true
	var fov := p._fov
	p._fov = POSTCARD.fov
	Audio.music("hours", {"still": 1.0}, 3.0)
	Audio.ambience("void", -10.0)
	_score()
	var t := 0.0
	var held: bool = not OS.has_environment("SD_BOT")
	while t < (5.0 if held else 0.1):          # hold the frame
		p.camera.fov = POSTCARD.fov
		p._fov = POSTCARD.fov
		await get_tree().process_frame
		t += get_process_delta_time()
	Game.set_flag("a1_arrived")
	p._fov = fov if fov > 40.0 else float(Settings.v.fov)
	p.locked = false
	Hud.objective("UNTITLED, 1993", 6.0)
	Hud.hint("climb", 5.0)
	Hud.hint("save", 25.0)
	_steps_arrive()
	_presence_goal = 1.0
	Game.save_game("auto")


## Blocks of floor get up and make you a staircase.
func _steps_arrive() -> void:
	var i := 0
	for s: Node3D in steps.get_children():
		s.visible = true
		var home := s.position
		s.position = home + Vector3(randf_range(-2, 2), -9.0 - i, randf_range(-2, 2))
		var t := s.create_tween()
		t.tween_interval(0.5 + i * 0.30)
		t.tween_property(s, "position", home, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void: Audio.play_at("rubble_lock", s.global_position, -5.0, 0.9 + randf() * 0.2))
		i += 1


func _resume() -> void:
	var st := 0
	if Game.flag("a1_struck"):
		st = 3
	elif Game.flag("a1_quiet"):
		st = 0
	elif Game.flag("a1_sun") and Game.flag("a1_glass"):
		st = 2
	elif Game.flag("a1_sun") or Game.flag("a1_glass"):
		st = 1
	Clock.set_stage(st, true)
	_presence = 1.0
	_presence_goal = 1.0
	_floor_mat.set_shader_parameter("presence", 1.0)
	for s: Node3D in steps.get_children():
		s.visible = true
	if Game.flag("a1_sun") or Game.flag("a1_glass"):
		_reveal_beyond(true)
	if Game.flag("a1_struck") or Game.flag("a1_quiet"):
		_open_end(true)
	if glass.left > 0.0:
		unfall.instant(true)
	elif Game.flag("a1_sun") or Game.flag("a1_glass"):
		unfall.instant(false)
	Audio.music("hours", {}, 0.5)
	Audio.ambience("void", -10.0)
	_score()


# ------------------------------------------------------------ the three timepieces
func _on_sun() -> void:
	if Game.flag("a1_sun"):
		return
	Game.set_flag("a1_sun")
	Audio.play("time_starts", 0.0)
	_advance()


func _on_flip() -> void:
	unfall.rise()
	if not Game.flag("a1_glass"):
		Game.set_flag("a1_glass")
		_advance()
		_first_fugits()


func _advance() -> void:
	_reveal_beyond(false)
	Clock.set_stage(2 if Game.flag("a1_sun") and Game.flag("a1_glass") else 1)
	await get_tree().create_timer(2.5).timeout
	Hud.objective(Story.objective())
	Game.save_game("auto")


func _reveal_beyond(instant: bool) -> void:
	if beyond.visible:
		return
	beyond.visible = true
	beyond.process_mode = Node.PROCESS_MODE_INHERIT
	for c in beyond.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).disabled = false
	unfall.reveal()
	grid.build.call_deferred()
	if not instant:
		Audio.play("render_world", -2.0)
		for isle: Node3D in beyond.get_children():
			for m: MeshInstance3D in isle.find_children("*", "MeshInstance3D", true, false):
				if m.layers & (1 << 2):
					m.set_instance_shader_parameter("reveal", 0.0)
					m.create_tween().tween_method(func(x: float) -> void: m.set_instance_shader_parameter("reveal", x), 0.0, 1.0, 3.2)
		Fx.render_in(beyond, 2.6, Color(0.35, 0.95, 1.0), "")


func _first_fugits() -> void:
	await get_tree().create_timer(3.0).timeout
	for f in get_tree().get_nodes_in_group("glass_fugits"):
		if f is Fugit:
			(f as Fugit).visible = true
			(f as Fugit).process_mode = Node.PROCESS_MODE_INHERIT
			Fx.render_in(f, 1.2)
			await get_tree().create_timer(1.4).timeout


func _on_flag(n: String, v: Variant) -> void:
	if not v:
		return
	match n:
		"a1_key_in", "a1_pend_in":
			if Game.flag("a1_key_in") and Game.flag("a1_pend_in"):
				Hud.objective(Story.objective())
			Game.save_game.call_deferred("auto")


# ------------------------------------------------------------ twelve strokes
func _begin_strike() -> void:
	Game.set_flag("a1_striking")
	Game.save_game("auto")
	_striking = true
	old_man.start_running()
	Clock.set_stage(3)
	_score()
	Hud.objective(Story.objective(), 5.0)
	dial.sweep = 6.0
	await get_tree().create_timer(1.5).timeout
	for i in range(1, 13):
		if not is_inside_tree() or not _striking:
			return
		_strike = i
		Audio.play_at("bell_strike", old_man.global_position + Vector3(0, 3, 0), 5.0, 1.0, 40.0)
		Fx.ring(old_man.global_position + Vector3(0, 0.05, 0), 34.0, Color(1.0, 0.82, 0.45), 2.2, 1.4)
		Hud.objective(["", "One.", "Two.", "Three.", "Four.", "Five.", "Six.", "Seven.", "Eight.", "Nine.", "Ten.", "Eleven.", "Twelve."][i], 1.6)
		_wave(i)
		if i % 2 == 0:
			_gift(i / 2 - 1)
		await get_tree().create_timer(4.0).timeout
	_strike_done()


## Every other stroke he lets go of something he was keeping. Whatever you are shortest of.
func _gift(n: int) -> void:
	var p := Game.player
	if p == null:
		return
	var at: Array[Vector3] = [Vector3(1.8, 0, -1.8), Vector3(8.2, 0, -8.2), Vector3(8.2, 0, -1.8), Vector3(1.8, 0, -8.2), Vector3(5.0, 0, 1.4), Vector3(5.0, 0, -11.4)]
	var g := Pickup.new()
	var rays: int = Game.stats.rays + Game.stats.rays_mag
	if p.fidelity < 45.0:
		g.kind = "antialias"
	elif rays < 30:
		g.kind = "rays"
	elif p.fidelity < 75.0:
		g.kind = "antialias"
	elif "tessellator" in Game.stats.weapons and Game.stats.tris < 12:
		g.kind = "tris"
	else:
		g.kind = "rays"
	g.position = at[n % at.size()]
	g.add_to_group("gifts")
	add_child(g)
	g.remove_from_group("persist")
	Fx.render_in(g, 0.8, Color(1.0, 0.82, 0.45))


func _wave(i: int) -> void:
	match i:
		1:
			for e in get_tree().get_nodes_in_group("enemies"):
				if e is Tock:
					(e as Tock).awake = true
		2: _march(4, 58.0)
		3: _tocks([Vector2i(-13, -3), Vector2i(-13, -8)])
		4: _fly(2)
		5: _march(4, 58.0)
		6: _rise(1)
		7: _tocks([Vector2i(2, -18), Vector2i(8, -18), Vector2i(-13, -5)])
		8: _fly(2)
		9: _march(6, 58.0)
		10: _rise(2)
		11: _tocks([Vector2i(5, 6), Vector2i(1, 6)])


## Out of infinity, in step.
func _march(n: int, x: float) -> void:
	for k in n:
		_spawn("tock", Vector3(x + 2.0 * (k / 2), 0, -3.5 if k % 2 == 0 else -6.5), -PI / 2)


func _tocks(cells: Array) -> void:
	for c: Vector2i in cells:
		if grid.walkable(c):
			_spawn("tock", Grid.centre(c), randf() * TAU)


func _fly(n: int) -> void:
	for k in n:
		_spawn("fugit", Vector3(5 + 14 * cos(k * 2.4), 9, -5 + 14 * sin(k * 2.4)), 0.0)


func _rise(n: int) -> void:
	for k in n:
		_spawn("understudy", Vector3(2.0 + 6.0 * k, 0, -17.0 + 21.0 * (k % 2)), 0.0)


func _spawn(kind: String, pos: Vector3, yaw: float) -> Enemy:
	var e: Enemy
	match kind:
		"tock": e = Tock.new()
		"fugit": e = Fugit.new()
		_: e = Understudy.new()
	e.position = pos
	e.rotation.y = yaw
	e.awake = true
	e.add_to_group("strikers")
	$Enemies.add_child(e)
	e.remove_from_group("persist")
	if e is Fugit:
		e.awake = false
		(e as Fugit).wake()
	Fx.render_in(e, 0.7, Color(1.0, 0.75, 0.35), "")
	return e


func _strike_done() -> void:
	_striking = false
	Audio.play("last_stroke", 2.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).dead:
			(e as Enemy).worth = 1
			(e as Enemy).die(Vector3.UP)
			await get_tree().create_timer(0.05).timeout
	dial.sweep = 0.8
	Audio.mix({"choir": 0.9, "glass": 0.8, "still": 0.6, "bells": 0.8}, 3.0)
	_last_layers = {}
	await get_tree().create_timer(2.8).timeout
	Game.flags.erase("a1_striking")
	Game.set_flag("a1_struck")
	var p := Game.player
	if p and not p.dead:
		p.heal(40)
		old_man.speak("gf_after_1")
		await Hud.talk_finished
	Game.give("acq_hour")
	_open_end(false)


func _go_quietly() -> void:
	dial.sweep = 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Fugit:
			(e as Fugit).awake = false
	Clock.set_stage(0)
	Audio.play("one_second", 0.0)
	Audio.mix({"still": 1.0, "bells": 0.5}, 1.0)
	_last_layers = {}
	Game.give("acq_second")
	_open_end(false)


func _open_end(instant: bool) -> void:
	loop.looping = false
	$EndCap.visible = false
	$EndCap.process_mode = Node.PROCESS_MODE_DISABLED
	var draft: MeshInstance3D = $Draft
	draft.visible = true
	if not instant:                                  # the next picture gets sketched in while you watch
		var dm: ShaderMaterial = draft.material_override
		dm.set_shader_parameter("progress", 0.0)
		create_tween().tween_method(func(x: float) -> void: dm.set_shader_parameter("progress", x), 0.0, 1.0, 14.0)
	exit_door.visible = true
	exit_door.process_mode = Node.PROCESS_MODE_INHERIT
	for c in exit_door.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).disabled = false
	if not instant:
		Audio.play("arcade_ends", 0.0)
		Fx.render_in(exit_door, 2.4)
		Hud.objective(Story.objective())
		Game.save_game("auto")


func _on_lap(n: int) -> void:
	match n:
		3: Hud.subtitle("", "...", 2.0)
		5: $LoopOdd/Lap5.visible = true
		8: $LoopOdd/Lap8.visible = true
		12:
			$LoopOdd/Lap12.visible = true
			$LoopOdd/Lap12.process_mode = Node.PROCESS_MODE_INHERIT
			for c in $LoopOdd/Lap12.find_children("*", "Pickup", true, false):
				(c as Pickup).appear()


func _leave() -> void:
	Game.set_flag("a1_done")
	Audio.play_at("door_open", exit_door.global_position, 0.0)
	Game.goto_scene(Game.HUB, "room1", "white")


# ------------------------------------------------------------ sound and small things
func _score() -> void:
	if _striking:
		_set_layers({"pulse": 1.0, "choir": 1.0, "glass": 0.5, "bass": 1.0, "drums": 1.0, "strings": 1.0, "bells": 0.7}, 1.0)
		return
	var L: Dictionary = MUSIC[Clock.stage].duplicate()
	if Game.flag("a1_struck"):
		L = {"still": 0.5, "choir": 0.8, "glass": 0.8, "bells": 0.7, "pulse": 0.4}
	elif Clock.stage > 0 and combat > 0.0:
		L["drums"] = 0.9
		L["bass"] = 0.95
		L["strings"] = 0.8 if Clock.stage >= 2 else 0.0
	_set_layers(L, 1.6)


func _set_layers(L: Dictionary, fade: float) -> void:
	if L.hash() == _last_layers.hash():
		return
	_last_layers = L
	Audio.mix(L, fade)


func _process(dt: float) -> void:
	if absf(_presence - _presence_goal) > 0.001:
		_presence = move_toward(_presence, _presence_goal, dt / 3.0)
		_floor_mat.set_shader_parameter("presence", _presence)
	var p := Game.player
	if p == null:
		return
	var hot := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and (e as Enemy).awake and not (e as Enemy).dead and not (e is Understudy and (e as Understudy).passive):
			var d := (e as Enemy).global_position.distance_to(p.global_position)
			if d < (15.0 if e is Tock else 20.0) and Clock.stage > 0:
				hot = true
			if e is Understudy and d < 13.0 and not Game.flag("a1_seen_under"):
				Game.set_flag("a1_seen_under")
	var was := combat > 0.0
	combat = 6.0 if hot else maxf(0.0, combat - dt)
	if was != (combat > 0.0):
		_score()
	_watch(p)
	if not Game.flag("a1_down") and p.is_on_floor() and p.global_position.y < 0.3 and p.global_position.y > -0.1:
		Game.set_flag("a1_down")


## Early on, something stands in the floor beside the Grandfather. Go and look, and it isn't there.
func _watch(p: Player) -> void:
	var w := get_node_or_null("Watcher") as Understudy
	if w == null:
		return
	if Game.flag("a1_sun") or Game.flag("a1_glass"):
		w.queue_free()
		return
	var d := w.global_position.distance_to(p.global_position)
	if d < 4.2:
		Audio.play_at("under_wake", w.global_position, -8.0, 0.8)
		w.queue_free()
