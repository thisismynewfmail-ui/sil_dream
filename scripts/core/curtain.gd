extends CanvasLayer
## Scene transitions. The next place is delivered the way pictures used to be: in tiles, from the top.

var rect: ColorRect
var mat: ShaderMaterial
var label: Label


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/ui_curtain.gdshader")
	rect.material = mat
	add_child(rect)
	label = Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.add_theme_font_override("font", load("res://assets/fonts/VT323.ttf"))
	label.add_theme_font_size_override("font_size", 30)
	label.modulate = Color(0.75, 0.95, 1.0, 0.0)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(label)
	rect.visible = false


func close(style := "fade") -> void:
	rect.visible = true
	mat.set_shader_parameter("tiles", 1.0 if style == "render" else 0.0)
	mat.set_shader_parameter("tint", Color.WHITE if style == "white" else Color.BLACK)
	var t := create_tween()
	t.tween_method(func(x: float) -> void: mat.set_shader_parameter("cover", x), 0.0, 1.0, 0.9 if style == "white" else 0.45)
	await t.finished


func open(style := "fade") -> void:
	rect.visible = true
	mat.set_shader_parameter("tiles", 1.0 if style == "render" else 0.0)
	mat.set_shader_parameter("tint", Color.WHITE if style == "white" else Color.BLACK)
	var t := create_tween()
	t.tween_method(func(x: float) -> void: mat.set_shader_parameter("cover", x), 1.0, 0.0, 2.6 if style == "render" else (1.6 if style == "white" else 0.7))
	await t.finished
	rect.visible = false


func black() -> void:
	rect.visible = true
	mat.set_shader_parameter("tint", Color.BLACK)
	mat.set_shader_parameter("tiles", 0.0)
	mat.set_shader_parameter("cover", 1.0)


func caption(s: String, hold := 1.6) -> void:
	label.text = s
	var t := create_tween()
	t.tween_property(label, "modulate:a", 1.0, 0.25)
	t.tween_interval(hold)
	t.tween_property(label, "modulate:a", 0.0, 0.5)
	await t.finished
