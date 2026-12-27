class_name W95
extends RefCounted
## The interface look: grey, bevelled, certain of itself.

const U := "res://assets/ui/"
static var _theme: Theme


static func box(n: String, pad := 6, k := 2.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(U + n + ".png")
	s.set_texture_margin_all(4 if n != "titlebar" else 0)
	s.set_content_margin_all(pad)
	s.set_meta("k", k)
	return s


static var _fonts := {}


## Kept for good: a font nobody holds is freed between draw calls and takes its letters with it.
static func font(n: String) -> Font:
	if not _fonts.has(n):
		_fonts[n] = load("res://assets/fonts/%s.ttf" % n)
	return _fonts[n]


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("PlexSans")
	t.default_font_size = 18
	for ty: String in ["Button", "OptionButton", "CheckBox"]:
		t.set_stylebox("normal", ty, box("raised", 8))
		t.set_stylebox("hover", ty, box("hover", 8))
		t.set_stylebox("pressed", ty, box("pressed", 8))
		t.set_stylebox("disabled", ty, box("raised", 8))
		t.set_stylebox("focus", ty, StyleBoxEmpty.new())
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, ty, Color.BLACK)
		t.set_color("font_disabled_color", ty, Color(0.5, 0.5, 0.5))
	t.set_stylebox("panel", "PanelContainer", box("raised", 6))
	t.set_stylebox("panel", "Panel", box("raised", 6))
	t.set_color("font_color", "Label", Color.BLACK)
	t.set_color("default_color", "RichTextLabel", Color.BLACK)
	t.set_font("normal_font", "RichTextLabel", font("PlexSans"))
	t.set_font("italics_font", "RichTextLabel", font("PlexSans-Italic"))
	t.set_font("bold_font", "RichTextLabel", font("PlexSans-Bold"))
	t.set_stylebox("panel", "ItemList", box("sunken", 6))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_color("font_color", "ItemList", Color.BLACK)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_color("font_hovered_color", "ItemList", Color(0, 0, 0.5))
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color8(0, 0, 128)
	for n: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		t.set_stylebox(n, "ItemList", sel)
	t.set_stylebox("slider", "HSlider", box("sunken_grey", 3))
	var grab: Texture2D = load(U + "raised.png")
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", grab)
	t.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new())
	t.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	_theme = t
	return t


## A titled window. Returns [window, content VBox].
static func window(title: String, size := Vector2(520, 380)) -> Array:
	var w := PanelContainer.new()
	w.theme = theme()
	w.custom_minimum_size = size
	w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	w.add_child(v)
	var bar := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = load(U + "titlebar.png")
	sb.content_margin_left = 8
	sb.content_margin_right = 4
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = title
	l.add_theme_font_override("font", font("PlexSans-Bold"))
	l.add_theme_color_override("font_color", Color.WHITE)
	bar.add_child(l)
	v.add_child(bar)
	var body := MarginContainer.new()
	for m: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		body.add_theme_constant_override(m, 6)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	body.add_child(inner)
	return [w, inner]


static func button(text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme = theme()
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void:
		Audio.play("ui_click", -8.0, 1.0, &"UI")
		f.call())
	b.mouse_entered.connect(func() -> void: Audio.play("ui_hover", -22.0, 1.0, &"UI"))
	return b
