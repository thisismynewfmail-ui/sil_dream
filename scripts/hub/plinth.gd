class_name Plinth
extends Node3D
## One place in The Collection. Knows what it is waiting for.

signal filled(p: Plinth)

@export var number := 1
@export var title := ""
@export var accepts: PackedStringArray = []

var holding := ""
var _obj: Node3D
var _t := 0.0
var _zone: Usable
var _ghost: MeshInstance3D
var _light: SpotLight3D


func _ready() -> void:
	add_to_group("persist")
	_zone = Usable.box(Vector3(0.8, 1.7, 0.8), Vector3(0, -0.2, 0), "")
	add_child(_zone)
	_zone.used.connect(_on_use)
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.145, 0.026)
	plate.mesh = bm
	plate.material_override = load("res://assets/materials/brass.tres")
	plate.layers = 1 << 1
	plate.set_instance_shader_parameter("use_probes", 1.0)
	plate.position = Vector3(0, -0.42, 0.230)
	add_child(plate)
	_text(["", "I", "II", "III", "IV", "V", "VI"][number], 0.058, Vector3(0, 0.026, 0.0136), "Cinzel-Bold", plate)
	_text((title.get_slice(". ", 0) if title != "" else "Reserved").to_upper(), 0.0125, Vector3(0, -0.040, 0.0136), "PlexSans-Bold", plate)
	_refresh()


func _text(t: String, h: float, pos: Vector3, font: String, on: Node) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/%s.ttf" % font)
	l.font_size = 72
	l.pixel_size = h / 52.0
	l.width = 0.215 / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.line_spacing = -12.0
	l.modulate = Color(0.13, 0.08, 0.03)
	l.outline_size = 0
	l.shaded = true
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = pos
	on.add_child(l)


func _refresh() -> void:
	_zone.prompt = "Look" if holding != "" else ("Place " + Catalog.item(_have()).name if _have() != "" else "Read the plate")


func _have() -> String:
	for a in accepts:
		if Game.has(a):
			return a
	return ""


func _on_use(_p: Player) -> void:
	if holding != "":
		var d := Catalog.item(holding)
		Hud.subtitle(d.name, d.text, 6.0)
		return
	var it := _have()
	if it == "":
		Hud.subtitle("", "%s. %s" % [["", "One", "Two", "Three", "Four", "Five", "Six"][number], title if title != "" else "Reserved."], 3.5)
		return
	Game.take(it)
	put(it, false)
	filled.emit(self)


func put(id: String, quiet: bool) -> void:
	holding = id
	var s: Node3D = load("res://assets/models/pickups.glb").instantiate()
	var n := s.find_child(id, true, false) as Node3D
	n.get_parent().remove_child(n)
	n.owner = null
	s.free()
	_obj = Node3D.new()
	add_child(_obj)
	_obj.add_child(n)
	n.position = Vector3.ZERO
	for m: MeshInstance3D in _obj.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1 << 1
		m.set_instance_shader_parameter("use_probes", 1.0)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 2.6, 0)
	_light.rotation_degrees.x = -90
	_light.spot_angle = 13
	_light.spot_range = 4.0
	_light.light_energy = 3.0
	_light.light_color = Color(1.0, 0.92, 0.76)
	add_child(_light)
	if not quiet:
		Fx.render_in(_obj, 2.2)
		Audio.play_at("acquire", global_position, 2.0)
		Fx.ring(global_position + Vector3(0, 0.04, 0), 1.6, Color(1.0, 0.86, 0.5), 1.4, 1.2)
	_refresh()


func _process(dt: float) -> void:
	_t += dt
	if _obj:
		_obj.rotation.y += dt * 0.35
	if holding == "":
		_refresh()


func save_state() -> Dictionary:
	return {"holding": holding}


func load_state(d: Dictionary) -> void:
	if d.holding != "" and holding == "":
		put(d.holding, true)
