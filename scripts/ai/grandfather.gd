class_name Grandfather
extends Node3D
## The clock at the centre of the picture. He was somebody. His face is a dial, so he makes his
## expressions with the time: ten past ten is a smile, twenty past eight is not.

signal wound
signal released

const EYES := Vector3(0, 3.36, 0.30)

var running := false
var hour := 12.0
var minute := 2.0
var second := 0.0
var has_pendulum := false
var has_key := false
var _parts := {}
var _swing := 0.0
var _mood := Vector2(12, 2)
var _mood_t := 0.0
var _talk_glow := 0.0
var _met_light := false
var _busy := false
var _pend: Node3D
var _key: Node3D
var _tick_l: AudioStreamPlayer3D
var _shiver := 0.0
var _winding := 0.0
var _zone: Usable
var _hsec := 0.0
var _asked := {}


func _ready() -> void:
	add_to_group("persist")
	var m: Node3D = load("res://assets/models/clock.glb").instantiate()
	add_child(m)
	for c in m.get_children():
		_parts[c.name] = c
	_pend = _parts["clock_pendulum"]
	_pend.visible = false
	var body := StaticBody3D.new()
	body.set_meta("surf", "wood")
	for b: Array in [[Vector3(1.02, 0.16, 0.70), Vector3(0, 0.08, 0)], [Vector3(0.88, 0.80, 0.57), Vector3(0, 0.55, 0)], [Vector3(0.82, 1.98, 0.50), Vector3(0, 1.90, 0)],
			[Vector3(0.96, 0.92, 0.60), Vector3(0, 3.36, 0)], [Vector3(1.22, 0.26, 0.86), Vector3(0, 3.96, 0)], [Vector3(0.90, 0.32, 0.12), Vector3(0, 4.24, 0.27)]]:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = b[0]
		c.shape = s
		c.position = b[1]
		body.add_child(c)
	add_child(body)
	_zone = Usable.box(Vector3(1.0, 3.6, 0.7), Vector3(0, 1.8, 0.10), "Speak")
	_zone.set_meta("far", true)
	add_child(_zone)
	_zone.used.connect(func(_p: Player) -> void: speak())
	_key = (load("res://assets/models/pickups.glb").instantiate() as Node3D)
	var k := _key.find_child("it_winding_key", true, false) as Node3D
	k.get_parent().remove_child(k)
	k.owner = null
	_key.free()
	_key = k
	add_child(_key)
	_key.position = (_parts["clock_winder"] as Node3D).position + Vector3(0, 0, 0.05)
	_key.rotation = Vector3(0, 0, 0)
	_key.scale = Vector3.ONE * 0.8
	_key.visible = false
	Clock.tick.connect(_on_tick)
	_hands(true)
	_restore()


func _restore() -> void:
	has_key = Game.flag("a1_key_in")
	has_pendulum = Game.flag("a1_pend_in")
	_pend.visible = has_pendulum
	_key.visible = has_key
	if Game.flag("a1_struck"):
		running = true
		minute = 4


func look_point() -> Vector3:
	return to_global(EYES)


func on_line(d: Dictionary) -> void:
	var moods := {"gf_light_1": Vector2(10, 10), "gf_after_2": Vector2(8, 20), "gf_ready_3": Vector2(8, 22), "gf_ready_4": Vector2(12, 2), "gf_second_2": Vector2(10, 9), "gf_wind_1": Vector2(9, 15), "gf_after_4": Vector2(10, 10), "gf_pend_1": Vector2(10, 8)}
	if moods.has(d.get("voice", "")) and (has_key or running):
		_mood = moods[d.voice]
		_mood_t = 4.0


func _on_tick(n: int) -> void:
	if not running:
		_shiver = 1.0 if Clock.stage > 0 else 0.0
		return
	second += 6.0
	_hsec = 1.0
	if second >= 360.0:
		second -= 360.0
		minute += 1.0
	Audio.play_at("gf_tick" if n % 2 == 0 else "gf_tock", global_position + Vector3(0, 2.4, 0), -9.0)


func _process(dt: float) -> void:
	_mood_t = maxf(0.0, _mood_t - dt)
	_shiver = maxf(0.0, _shiver - dt * 6.0)
	_hsec = maxf(0.0, _hsec - dt * 9.0)
	_hands()
	if has_pendulum:
		_swing += dt * PI * (1.0 if running else 0.0)
		_pend.rotation.z = sin(_swing) * 0.085 * (1.0 if running else 0.0)
	if running:
		(_parts["clock_weight_l"] as Node3D).position.y = maxf(1.0, (_parts["clock_weight_l"] as Node3D).position.y - dt * 0.0006)
	var talk := Audio.voice_level() if Hud.talking() and Hud._talk.get("npc") == self else 0.0
	_talk_glow = lerpf(_talk_glow, talk, 1.0 - exp(-18.0 * dt))
	(_parts["clock_dial"] as Node3D).position.z = 0.006 * _talk_glow
	(_parts["clock_door"] as Node3D).rotation.y = lerpf((_parts["clock_door"] as Node3D).rotation.y, _door_goal - 0.02 * _talk_glow, 1.0 - exp(-4.0 * dt))


var _door_goal := 0.0


func _hands(_snap := false) -> void:
	var h := fmod(hour, 12.0) + minute / 60.0
	var m := minute
	if _mood_t > 0.0:
		h = _mood.x + _mood.y / 60.0
		m = _mood.y
	var hh: Node3D = _parts["hand_hour"]
	var mh: Node3D = _parts["hand_min"]
	var sh: Node3D = _parts["hand_sec"]
	hh.rotation.z = lerp_angle(hh.rotation.z, -h / 12.0 * TAU, 0.12)
	mh.rotation.z = lerp_angle(mh.rotation.z, -m / 60.0 * TAU + sin(_shiver * 20.0) * 0.012 * _shiver, 0.12)
	sh.rotation.z = -deg_to_rad(second + 1.6 * sin(_hsec * 9.0) * _hsec) if running else deg_to_rad(-6.0 * 41) + sin(_shiver * 26.0) * 0.05 * _shiver
	sh.visible = running or Game.flag("a1_quiet")


# ------------------------------------------------------------ conversation
func speak(start := "") -> void:
	if _busy or Hud.talking():
		return
	if Game.flag("a1_striking"):
		return
	var s := _script()
	if start == "":
		start = _opening()
	Hud.talk(self, s, start)


func _opening() -> String:
	if Game.flag("a1_struck") or Game.flag("a1_quiet"):
		return "gf_done_1"
	if Game.has("winding_key") or Game.has("pendulum"):
		return "handover"
	if has_key and has_pendulum:
		return "gf_ready_1" if not Game.flag("a1_ready") else "ask_ready"
	if not Game.flag("a1_met"):
		return "gf_first_1"
	if Game.flag("a1_sun") and not _met_light:
		_met_light = true
		return "gf_light_1"
	return "gf_again_1"


func _script() -> Dictionary:
	var s := {}
	var menu := func() -> Array:
		return [
			{"text": "Who are you?", "next": "gf_who_1", "if": func() -> bool: return not _asked.has("who"), "do": func() -> void: _asked["who"] = 1},
			{"text": "What is this place?", "next": "gf_place_1", "if": func() -> bool: return not _asked.has("place"), "do": func() -> void: _asked["place"] = 1},
			{"text": "Why has everything stopped?", "next": "gf_stop_1", "if": func() -> bool: return Clock.stage == 0 and not _asked.has("stop"), "do": func() -> void: _asked["stop"] = 1},
			{"text": "How do I leave?", "next": "gf_leave_1"},
			{"text": "How do I cross where there's no floor?", "next": "gf_shadow_1", "if": func() -> bool: return Game.flag("a1_sun")},
			{"text": "What do I do with the hourglass?", "next": "gf_glass_1", "if": func() -> bool: return not has_pendulum},
			{"text": "There's something in the floor.", "next": "gf_under_1", "if": func() -> bool: return Game.flag("a1_seen_under") and not _asked.has("under"), "do": func() -> void: _asked["under"] = 1},
			{"text": "Goodbye.", "next": "gf_bye"},
		]
	s.merge(Lines.chain(["gf_first_1", "gf_first_2", "gf_first_3"], "", {"choices": menu.call(), "do": func() -> void: Game.set_flag("a1_met")}))
	s.merge(Lines.chain(["gf_again_1"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_who_1", "gf_who_2"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_place_1", "gf_place_2"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_stop_1", "gf_stop_2"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_leave_1", "gf_leave_2", "gf_leave_3"], "", {"choices": menu.call(), "do": func() -> void: Hud.objective(Story.objective())}))
	s.merge(Lines.chain(["gf_light_1", "gf_light_2"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_shadow_1", "gf_shadow_2"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_glass_1"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_under_1", "gf_under_2", "gf_under_3", "gf_under_4"], "", {"choices": menu.call()}))
	s.merge(Lines.chain(["gf_bye", "gf_done_1", "gf_wait_1"]))
	s["gf_bye"].next = ""
	s["gf_done_1"].next = ""
	s["handover"] = {"branch": func() -> String:
		if Game.has("winding_key"):
			return "gf_key_1"
		if Game.has("pendulum"):
			return "gf_pend_1"
		return "gf_ready_1" if has_key and has_pendulum else ""}
	s["gf_key_1"] = Lines.say("gf_key_1", {"next": "handover", "do": take_key})
	s["gf_pend_1"] = Lines.say("gf_pend_1", {"next": "handover", "do": take_pendulum})
	s.merge(Lines.chain(["gf_ready_1", "gf_ready_2", "gf_ready_3", "gf_ready_4", "gf_ready_5"], "", {"choices": _decide(), "do": func() -> void: Game.set_flag("a1_ready")}))
	s["ask_ready"] = Lines.say("gf_ready_5", {"choices": _decide()})
	s["gf_wind_1"] = Lines.say("gf_wind_1", {"next": ""})
	s.merge(Lines.chain(["gf_second_1", "gf_second_2"], "", {"choices": [{"text": "Just the one.", "next": "gf_second_3"}, {"text": "No. Not yet.", "next": "gf_wait_1"}]}))
	s["gf_second_3"] = Lines.say("gf_second_3", {"next": "", "do": func() -> void: _pending_end = "second"})
	s.merge(Lines.chain(["gf_after_1", "gf_after_2", "gf_after_3", "gf_after_4"], "", {}))
	return s


var _pending_end := ""


func _decide() -> Array:
	return [
		{"text": "Wind the clock.", "next": "gf_wind_1", "do": func() -> void: _pending_end = "wind"},
		{"text": "I found this. It's only a second.", "next": "gf_second_1", "if": func() -> bool: return Game.has("missing_second")},
		{"text": "Not yet.", "next": "gf_wait_1"},
	]


func on_talk_end() -> void:
	var e := _pending_end
	_pending_end = ""
	if e == "wind":
		_wind()
	elif e == "second":
		_give_second()


func take_key() -> void:
	Game.take("winding_key")
	Game.set_flag("a1_key_in")
	has_key = true
	_key.visible = true
	Fx.render_in(_key, 0.9, Color(0.35, 0.95, 1.0), "")
	Audio.play_at("gf_key", global_position + Vector3(0, 3.2, 0), 0.0)


func take_pendulum() -> void:
	Game.take("pendulum")
	Game.set_flag("a1_pend_in")
	_door_goal = -1.75
	Audio.play_at("gf_door", global_position + Vector3(0, 2, 0), 0.0)
	has_pendulum = true
	await get_tree().create_timer(0.7).timeout
	_pend.visible = true
	Fx.render_in(_pend, 1.0, Color(0.35, 0.95, 1.0), "")
	Audio.play_at("gf_pendulum", global_position + Vector3(0, 2, 0), 0.0)
	await get_tree().create_timer(1.6).timeout
	_door_goal = 0.0


## Six half-turns of the key, by you.
func _wind() -> void:
	_busy = true
	var p := Game.player
	p.locked = true
	for i in 6:
		Audio.play_at("gf_wind", global_position + Vector3(0, 3.2, 0), 0.0, 0.94 + i * 0.03)
		var t := create_tween()
		t.tween_property(_key, "rotation:z", _key.rotation.z - PI * 0.5, 0.36).set_trans(Tween.TRANS_SINE)
		await t.finished
		await get_tree().create_timer(0.14).timeout
	p.locked = false
	_busy = false
	wound.emit()


func _give_second() -> void:
	Game.take("missing_second")
	Game.set_flag("a1_quiet")
	Audio.play_at("gf_second", global_position + Vector3(0, 3.2, 0), 0.0)
	released.emit()


func start_running() -> void:
	running = true
	minute = 2
	second = 354


func save_state() -> Dictionary:
	return {"asked": _asked, "light": _met_light}


func load_state(d: Dictionary) -> void:
	_asked = d.asked
	_met_light = d.light
	_restore()
