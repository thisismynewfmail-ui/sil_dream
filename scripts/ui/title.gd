extends Node3D
## The title. Thirteen letters thinking, and one letter feeling.

const VERSION := "PLAYTEST 1  ·  LEVEL ONE, SECTION 1 OF 6"

@export var sun_dir := Vector3(0.5, -0.6, -0.6)

@onready var letters: Node3D = $Letters
@onready var cam: Camera3D = $Camera
@onready var soft: MeshInstance3D = $Letters/sil_7

var _home := {}
var _t := 0.0
var _ui: CanvasLayer
var _menu: PanelContainer
var _press := 0.0
var _press_v := 0.0
var _look := Vector2.ZERO
var _ready_t := 0.0


func _ready() -> void:
	Game.player = null
	Shadow.reset()
	Clock.set_stage(3, true)
	RenderingServer.global_shader_parameter_set("sd_sun_dir", sun_dir)
	for k: String in ["sd_textures", "sd_smooth", "sd_radiosity"]:
		RenderingServer.global_shader_parameter_set(k, 1.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.music("title", {"pad": 1.0}, 2.0)
	Audio.ambience("void", -14.0)
	for l: Node3D in letters.get_children():
		_home[l] = l.position
	_ui = CanvasLayer.new()
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	var v := Label.new()
	v.text = VERSION
	v.add_theme_font_override("font", W95.font("VT323"))
	v.add_theme_font_size_override("font_size", 22)
	v.modulate = Color(0.75, 0.95, 1.0, 0.55)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	v.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(v)
	_menu = _start_menu()
	root.add_child(_menu)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_render()


## One letter after another, a scanline at a time.
func _render() -> void:
	_menu.modulate.a = 0.0
	_menu.visible = false
	var i := 0
	for l: MeshInstance3D in letters.get_children():
		var bb := l.mesh.get_aabb()
		l.set_instance_shader_parameter("reveal_y", Vector2(bb.position.y, bb.end.y))
		l.set_instance_shader_parameter("reveal", 0.0)
	await get_tree().create_timer(0.5).timeout
	for l: MeshInstance3D in letters.get_children():
		_one(l, 0.10 * i)
		i += 1
	Audio.play("render_world", -9.0)
	await get_tree().create_timer(3.0).timeout
	Audio.mix({"pad": 1.0, "bells": 1.0}, 3.0)
	_show_menu()


## Appears once the title has been drawn, or as soon as anybody touches anything.
func _show_menu() -> void:
	if _shown:
		return
	_shown = true
	_menu.visible = true
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.5)


func _input(e: InputEvent) -> void:
	if not _shown and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		_show_menu()
		get_viewport().set_input_as_handled()


func _one(l: MeshInstance3D, wait: float) -> void:
	var w := MeshInstance3D.new()
	w.mesh = l.mesh
	w.material_override = Fx.wire_material(Color(0.35, 0.95, 1.0), 0.0)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.layers = l.layers
	l.add_child(w)
	var t := l.create_tween()
	t.tween_interval(wait)
	t.tween_method(func(x: float) -> void: (w.material_override as ShaderMaterial).set_shader_parameter("energy", x), 0.0, 1.0, 0.5)
	t.tween_method(func(x: float) -> void: l.set_instance_shader_parameter("reveal", x), 0.0, 1.0, 1.7)
	t.tween_method(func(x: float) -> void: (w.material_override as ShaderMaterial).set_shader_parameter("energy", x), 1.0, 0.0, 0.4)
	t.tween_callback(w.queue_free)


func _process(dt: float) -> void:
	_t += dt
	var vp := get_viewport().get_visible_rect().size
	var m := (get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.5)).clampf(-0.5, 0.5) if DisplayServer.get_name() != "headless" else Vector2.ZERO
	_look = _look.lerp(m, 1.0 - exp(-2.0 * dt))
	var a := sin(_t * 0.11) * 0.055 - _look.x * 0.10
	var r := 13.2
	cam.position = Vector3(sin(a) * r, 1.42 + 0.10 * sin(_t * 0.17) + _look.y * 0.45, cos(a) * r)
	cam.look_at(Vector3(0, 1.62, 0))
	for l: Node3D in letters.get_children():
		if l.name.begins_with("sil"):
			var h: Vector3 = _home[l]
			l.position.y = h.y + 0.022 * sin(_t * 0.8 + h.x * 0.55)
	# the last letter breathes, and leans towards whatever you are thinking of
	for i in 2:
		_press_v += ((_wants() - _press) * 90.0 - _press_v * 6.5) * dt * 0.5
		_press += _press_v * dt * 0.5
	var b := 0.018 * sin(_t * 1.35) + 0.05 * _press
	soft.scale = Vector3(1.0 + b * 0.8, 1.0 - b, 1.0 + b * 1.6)
	soft.rotation = Vector3(0.0, -0.10 * _press, 0.035 * sin(_t * 0.67) + 0.05 * _press)


var _hot := false
var _shown := false


func _wants() -> float:
	return 1.0 if _hot else 0.0


# ------------------------------------------------------------ the menu
func _start_menu() -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = W95.theme()
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	h.add_child(Banner.new())
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 300
	v.add_theme_constant_override("separation", 3)
	h.add_child(v)
	var s := Game.latest_slot()
	if s != "":
		var d := Game.save_info(s)
		var secs := int(d.get("play_time", 0.0))
		v.add_child(_item("Continue", "%s, %d:%02d" % ["Hotel Radiosity" if d.get("scene", "") == Game.HUB else "The Colonnade of Hours", secs / 60, secs % 60], func() -> void:
			Audio.play("dream_in", -4.0)
			Game.load_game(s)))
	v.add_child(_item("New dream", "", _new_dream))
	v.add_child(_item("Preferences", "", func() -> void: _window(func() -> void: Hud.menu.options(_back))))
	v.add_child(_item("Credits", "", func() -> void: _window(_credits)))
	v.add_child(_item("Shut down", "", func() -> void: get_tree().quit()))
	return p


func _item(t: String, sub: String, f: Callable) -> Button:
	var b := W95.button(t if sub == "" else "%s     " % t, f)
	b.custom_minimum_size.y = 44
	b.add_theme_font_size_override("font_size", 20)
	if sub != "":
		var l := Label.new()
		l.text = sub
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color(0.3, 0.3, 0.36))
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.add_child(l)
	b.mouse_entered.connect(func() -> void: _hot = true)
	b.mouse_exited.connect(func() -> void: _hot = false)
	return b


func _new_dream() -> void:
	if Game.latest_slot() == "":
		_begin()
		return
	_window(func() -> void:
		var w := W95.window("New dream", Vector2(460, 0))
		var l := Label.new()
		l.text = "Starting again replaces the automatic save.\nYour quick save is kept."
		(w[1] as VBoxContainer).add_child(l)
		(w[1] as VBoxContainer).add_child(W95.button("Start again", _begin))
		(w[1] as VBoxContainer).add_child(W95.button("Go back", _back))
		Hud.menu._begin("title", w[0]))


func _begin() -> void:
	_back()
	_menu.visible = false
	Game.reset()
	Audio.play("dream_in", 0.0)
	Game.goto_scene(Game.HUB, "start", "render")


func _window(f: Callable) -> void:
	_menu.visible = false
	f.call()


func _back() -> void:
	if Hud.menu.is_open():
		Hud.menu.shut()
	_menu.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not _menu.visible and not Game.changing:
		_back()


func _credits() -> void:
	var w := W95.window("Credits", Vector2(720, 0))
	var v: VBoxContainer = w[1]
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", W95.box("sunken", 16))
	v.add_child(pc)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.custom_minimum_size = Vector2(0, 360)
	t.text = FileAccess.get_file_as_string("res://assets/story/credits.txt")
	pc.add_child(t)
	v.add_child(W95.button("Close", _back))
	Hud.menu._begin("title", w[0])


## The strip down the side of the menu.
class Banner extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(38, 0)
		clip_contents = true
		var l := Label.new()
		l.text = "Silicone Dreams"
		l.add_theme_font_override("font", W95.font("Cinzel-Bold"))
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.rotation = -PI / 2
		add_child(l)
		resized.connect(func() -> void: l.position = Vector2(8, size.y - 9))

	func _draw() -> void:
		var n := 24
		for i in n:
			var y := size.y * i / n
			draw_rect(Rect2(0, y, size.x, size.y / n + 1), Color8(236, 170, 158).lerp(Color8(30, 40, 110), float(i) / n))
