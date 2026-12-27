class_name MrLathe
extends Node3D
## The concierge. One profile, one revolution. The hands are his own.

var present := true
var toggles := 0
var _body: Node3D
var _head: Node3D
var _gl: Node3D
var _gr: Node3D
var _t := 0.0
var _lean := Vector2.ZERO
var _gest := 0.0
var _gest_t := 0.0
var _zone: Usable
var _asked := {}
var _bell := 0.0
var _said_guests := 0


func _ready() -> void:
	add_to_group("persist")
	add_to_group("guests")
	var m: Node3D = load("res://assets/models/lathe.glb").instantiate()
	add_child(m)
	_body = m.get_node("lathe_body")
	_head = m.get_node("lathe_head")
	_gl = m.get_node("lathe_glove_l")
	_gr = m.get_node("lathe_glove_r")
	for x: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		x.layers = 1 << 1
		x.set_instance_shader_parameter("use_probes", 1.0)
	var f: MeshInstance3D = _head.get_node("lathe_face")      # it is on the back of his head, where only the glass can see it
	f.layers = PlanarMirror.LAYER_REFLECTION_ONLY
	f.scale = Vector3(1.19, 1.05, 1.34)                       # proud of the ivory, like a mask that grew there
	f.material_override = load("res://assets/materials/silicone_hand.tres")
	Hull.on(_body as MeshInstance3D, "wood")
	Hull.on(_head as MeshInstance3D, "wood")
	_zone = Usable.box(Vector3(0.9, 1.9, 0.9), Vector3(0, 1.0, 0.0), "Speak")
	_zone.set_meta("far", true)
	add_child(_zone)
	_zone.used.connect(func(_p: Player) -> void: speak())


func look_point() -> Vector3:
	return global_position + Vector3(0, 1.62, 0)


func on_line(_d: Dictionary) -> void:
	_gest = 1.0
	_gest_t = randf() * TAU


func ring() -> void:
	_bell = 1.0


func _process(dt: float) -> void:
	if not present:
		return
	_t += dt
	var p := Game.player
	if p:
		var d := (p.eye_position() - global_position)
		var a := Vector2(d.x, d.z).limit_length(4.0) * 0.011
		_lean = _lean.lerp(a, 1.0 - exp(-2.5 * dt))
	var talk := Audio.voice_level() if Hud.talking() and Hud._talk.get("npc") == self else 0.0
	_gest = move_toward(_gest, 0.35 if Hud.talking() else 0.0, dt * 0.5)
	_bell = maxf(0.0, _bell - dt * 1.5)
	_body.rotation = Vector3(_lean.y, 0, -_lean.x) * (1.0 + _bell)
	_head.position = Vector3(_lean.x * 2.6, 1.52 + sin(_t * 1.3) * 0.004 + talk * 0.018 + _bell * 0.05, _lean.y * 2.6)
	_head.rotation = Vector3(_lean.y * 2.0 + talk * 0.05, sin(_t * 0.4) * 0.05, -_lean.x * 2.0)
	var g := _gest
	_gl.position = Vector3(0.34 + sin(_t * 0.9) * 0.010 + g * 0.06 * sin(_gest_t + _t * 2.3), 1.17 + sin(_t * 1.1) * 0.012 + g * (0.12 + 0.07 * sin(_t * 3.1 + _gest_t)), 0.34 + g * 0.05 * cos(_t * 2.1))
	_gr.position = Vector3(-0.34 - sin(_t * 0.8) * 0.010 - g * 0.05 * sin(_t * 2.0), 1.17 + sin(_t * 1.0 + 1.0) * 0.012 + g * 0.07 * (1.0 + sin(_t * 2.7)), 0.34 + g * 0.04 * sin(_t * 2.6))
	_gl.rotation = Vector3(-0.25 * g + 0.10 * sin(_t * 2.9) * g, 0.12, 0.55 * g * sin(_t * 1.7 + _gest_t))
	_gr.rotation = Vector3(-0.20 * g, -0.12, -0.40 * g * sin(_t * 1.9))


## The GUESTS breaker.
func set_present(v: bool) -> void:
	if v == present:
		return
	present = v
	_zone.enabled = v
	if not v:
		if Hud.talking() and Hud._talk.get("npc") == self:
			Hud.stop_talk()
		Audio.hush()
		Fx.derender(self, Vector3(0, 0.3, 0), 0.8)
		visible = false
	else:
		visible = true
		toggles += 1
		Fx.render_in(self, 1.2)


func speak(start := "") -> void:
	if not present or Hud.talking():
		return
	if start == "":
		start = _opening()
	Hud.talk(self, _script(), start)


func _opening() -> String:
	if toggles > _said_guests:
		_said_guests = toggles
		return "ml_guests_1" if toggles == 1 else "ml_guests_3"
	if not Game.flag("met_lathe"):
		return "ml_first_1"
	if Game.flag("a1_done") and not Game.flag("ml_back"):
		return "ml_back_1" if Game.has("acq_hour") or Game.flag("acq_kind") == "acq_hour" else "ml_backsec_1"
	if Game.flag("placed_1") and not Game.flag("ml_placed"):
		return "ml_placed_1"
	return "ml_again_1"


func _script() -> Dictionary:
	var s := {}
	var m := func() -> Array:
		return [
			{"text": "Where is Room One?", "next": "ml_room_1", "if": func() -> bool: return not Game.flag("a1_done")},
			{"text": "What is this place?", "next": "ml_place_1", "if": func() -> bool: return not _asked.has("place"), "do": func() -> void: _asked["place"] = 1},
			{"text": "Why don't you have a face?", "next": "ml_face_1", "if": func() -> bool: return not _asked.has("face"), "do": func() -> void: _asked["face"] = 1},
			{"text": "What is the empty plinth for?", "next": "ml_plinth_1", "if": func() -> bool: return not _asked.has("plinth"), "do": func() -> void: _asked["plinth"] = 1},
			{"text": "Where is my reflection?", "next": "ml_refl_1", "if": func() -> bool: return not _asked.has("refl"), "do": func() -> void: _asked["refl"] = 1},
			{"text": "What's in the basement?", "next": "ml_farm_1", "if": func() -> bool: return not _asked.has("farm"), "do": func() -> void: _asked["farm"] = 1},
			{"text": "There's somebody in the washroom mirror.", "next": "ml_mirror_1", "if": func() -> bool: return Game.flag("seen_mirror") and not _asked.has("mirror"), "do": func() -> void: _asked["mirror"] = 1},
			{"text": "Goodbye.", "next": "ml_bye"},
		]
	s.merge(Lines.chain(["ml_first_1", "ml_first_2", "ml_first_3", "ml_first_4"], "", {"do": func() -> void:
		Game.set_flag("met_lathe")
		Hud.objective("There is a hand on the desk.")}))
	s.merge(Lines.chain(["ml_hand_1", "ml_room_1", "ml_room_2"], "", {"choices": m.call(), "do": func() -> void: Hud.objective(Story.objective())}))
	for q: Array in [["ml_again_1"], ["ml_place_1", "ml_place_2"], ["ml_face_1", "ml_face_2"], ["ml_plinth_1", "ml_plinth_2", "ml_plinth_3"], ["ml_refl_1", "ml_refl_2"], ["ml_farm_1", "ml_farm_2"], ["ml_guests_1", "ml_guests_2"], ["ml_guests_3"], ["ml_mirror_1", "ml_mirror_2"], ["ml_placed_1"]]:
		s.merge(Lines.chain(q, "", {"choices": m.call()}))
	s["ml_placed_1"]["do"] = func() -> void: Game.set_flag("ml_placed")
	s.merge(Lines.chain(["ml_back_1", "ml_back_2"], "", {"choices": m.call(), "do": func() -> void: Game.set_flag("ml_back")}))
	s["ml_backsec_1"] = Lines.say("ml_backsec_1", {"next": "ml_back_2"})
	s["ml_bye"] = Lines.say("ml_bye", {"next": ""})
	return s


func save_state() -> Dictionary:
	return {"asked": _asked, "toggles": toggles, "said": _said_guests}


func load_state(d: Dictionary) -> void:
	_asked = d.asked
	toggles = d.toggles
	_said_guests = d.said
