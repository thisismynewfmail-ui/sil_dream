class_name Ior
extends Node3D
## Index of refraction 1.52. He drinks so that people can see how he feels.

const MOODS := {"blue": Color(0.45, 0.75, 1.0), "calm": Color(0.4, 1.2, 1.0), "warm": Color(3.2, 1.3, 0.35)}

var _glass: MeshInstance3D
var _liquid: MeshInstance3D
var _level := 0.62
var _goal := 0.62
var _zone: Usable
var _t := 0.0
var _asked := {}
var _tint := Color(1, 1, 1)
var _tint_goal := Color(1, 1, 1)
var present := true


func _ready() -> void:
	add_to_group("persist")
	add_to_group("guests")
	var m: Node3D = load("res://assets/models/ior.glb").instantiate()
	add_child(m)
	_glass = m.get_node("ior_glass")
	_liquid = m.get_node("ior_liquid")
	for x: MeshInstance3D in [_glass, _liquid]:
		x.layers = 1 << 1
	_liquid.sorting_offset = -0.5
	var b := StaticBody3D.new()
	b.set_meta("surf", "glass")
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.26
	s.height = 1.15
	c.shape = s
	c.position = Vector3(0, 0.35, 0.05)
	b.add_child(c)
	add_child(b)
	_zone = Usable.box(Vector3(0.7, 1.5, 0.9), Vector3(0, 0.3, 0.1), "Speak")
	add_child(_zone)
	_zone.used.connect(func(_p: Player) -> void: speak())


func look_point() -> Vector3:
	return to_global(Vector3(0, 0.80, 0.22))


func on_line(d: Dictionary) -> void:
	match d.get("voice", ""):
		"io_drink_1": _goal = 0.78
		"io_room_1", "io_room_2": _tint_goal = Color(1.6, 0.9, 1.4)
		"io_ok_1": _goal = 0.35
		"io_back_1": _tint_goal = Color(4.0, 1.7, 0.45)
		_: _tint_goal = Color(1, 1, 1)


func set_present(v: bool) -> void:
	if v == present:
		return
	present = v
	_zone.enabled = v
	if not v:
		Fx.derender(self, Vector3(0, 0.2, 0), 0.8)
		visible = false
	else:
		visible = true
		Fx.render_in(self, 1.2)


func _process(dt: float) -> void:
	_t += dt
	var talk := Audio.voice_level() if Hud.talking() and Hud._talk.get("npc") == self else 0.0
	_level = lerpf(_level, _goal, 1.0 - exp(-0.8 * dt))
	_tint = _tint.lerp(_tint_goal, 1.0 - exp(-1.2 * dt))
	var y0 := -0.40
	_liquid.set_instance_shader_parameter("level", y0 + _level * 1.12 + talk * 0.035 + sin(_t * 0.7) * 0.004)
	_liquid.set_instance_shader_parameter("tint", _tint)
	rotation.z = sin(_t * 0.5) * 0.008


func speak() -> void:
	if Hud.talking():
		return
	var st := "io_again_1" if Game.flag("met_ior") else "io_first_1"
	if Game.flag("a1_done") and not Game.flag("io_back"):
		st = "io_back_1"
	Hud.talk(self, _script(), st)


func _script() -> Dictionary:
	var s := {}
	var m := func() -> Array:
		return [
			{"text": "What are you drinking?", "next": "io_drink_1", "if": func() -> bool: return not _asked.has("drink"), "do": func() -> void: _asked["drink"] = 1},
			{"text": "Do you know anything about Room One?", "next": "io_room_1", "if": func() -> bool: return not Game.flag("a1_done")},
			{"text": "Are you all right?", "next": "io_ok_1", "if": func() -> bool: return not _asked.has("ok"), "do": func() -> void: _asked["ok"] = 1},
			{"text": "Is that keyboard for anyone?", "next": "io_music_1", "if": func() -> bool: return not _asked.has("music"), "do": func() -> void: _asked["music"] = 1},
			{"text": "Goodbye.", "next": "io_bye"},
		]
	s.merge(Lines.chain(["io_first_1", "io_first_2"], "", {"choices": m.call(), "do": func() -> void: Game.set_flag("met_ior")}))
	for q: Array in [["io_again_1"], ["io_drink_1"], ["io_room_1", "io_room_2"], ["io_ok_1"], ["io_music_1"]]:
		s.merge(Lines.chain(q, "", {"choices": m.call()}))
	s["io_back_1"] = Lines.say("io_back_1", {"choices": m.call(), "do": func() -> void: Game.set_flag("io_back")})
	s["io_bye"] = Lines.say("io_bye", {"next": ""})
	return s


func save_state() -> Dictionary:
	return {"asked": _asked, "level": _goal}


func load_state(d: Dictionary) -> void:
	_asked = d.asked
	_goal = d.level
