class_name GameMenu
extends Control
## Pause menu, journal, options and the page reader. One window at a time.

var _shade: ColorRect
var _center: CenterContainer
var _open := ""
var _page := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = W95.theme()
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.02, 0.05, 0.55)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)


func is_open() -> bool:
	return _open != ""


func _input(e: InputEvent) -> void:
	if Game.changing:
		return
	if e.is_action_pressed("pause"):
		if is_open():
			shut()
		elif Game.player and not Hud.talking():
			pause()
		else:
			return
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("journal"):
		if _open == "journal" or _open == "page":
			shut()
			get_viewport().set_input_as_handled()
		elif not is_open() and Game.player and not Hud.talking() and not Game.player.dead:
			journal()
			get_viewport().set_input_as_handled()
	elif _open == "keypad" and e is InputEventKey and e.pressed and not e.echo:
		var n: int = e.physical_keycode - KEY_0
		if n < 0 or n > 9:
			n = e.physical_keycode - KEY_KP_0
		if n >= 0 and n <= 9:
			_digit(str(n))
			get_viewport().set_input_as_handled()
	elif _open == "page" and (e.is_action_pressed("use") or e.is_action_pressed("fire")):
		if e.is_action_pressed("use"):
			shut()
			get_viewport().set_input_as_handled()
	elif not is_open() and Game.player and not Game.player.dead:
		if e.is_action_pressed("quick_save"):
			if Game.save_game("quick"):
				Hud.toast("Saved", "save")
		elif e.is_action_pressed("quick_load") and Game.has_save("quick"):
			Game.load_game("quick")


func _begin(n: String, win: Control, dark := true) -> void:
	for c in _center.get_children():
		c.queue_free()
	_open = n
	_center.add_child(win)
	_shade.visible = dark
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	win.pivot_offset = win.custom_minimum_size / 2
	win.scale = Vector2.ONE * 0.96
	win.create_tween().tween_property(win, "scale", Vector2.ONE, 0.08)


func shut() -> void:
	for c in _center.get_children():
		c.queue_free()
	_open = ""
	_shade.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().paused = false
	if Game.player:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Audio.play("ui_close", -12.0, 1.0, &"UI")


func pause() -> void:
	Audio.play("ui_open", -10.0, 1.0, &"UI")
	var w := W95.window("Silicone Dreams", Vector2(360, 0))
	var v: VBoxContainer = w[1]
	v.add_child(W95.button("Resume", shut))
	v.add_child(W95.button("Journal", journal))
	v.add_child(W95.button("Save", func() -> void:
		var ok := Game.save_game("quick")
		shut()
		Hud.toast("Saved" if ok else "Cannot save here", "save")))
	if Game.latest_slot() != "":
		v.add_child(W95.button("Load last save", func() -> void:
			shut()
			Game.load_game(Game.latest_slot())))
	v.add_child(W95.button("Options", func() -> void: options(pause)))
	v.add_child(W95.button("Quit to title", func() -> void:
		Game.save_game("auto")
		shut()
		Game.goto_scene("res://scenes/main.tscn")))
	_begin("pause", w[0])


func options(back: Callable) -> void:
	var w := W95.window("Preferences", Vector2(640, 0))
	var v: VBoxContainer = w[1]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 9)
	v.add_child(g)
	var slider := func(label: String, key: String, lo: float, hi: float, step: float) -> void:
		var l := Label.new()
		l.text = label
		l.custom_minimum_size.x = 210
		g.add_child(l)
		var h := HBoxContainer.new()
		var s := HSlider.new()
		s.min_value = lo
		s.max_value = hi
		s.step = step
		s.value = Settings.v[key]
		s.custom_minimum_size = Vector2(290, 26)
		var n := Label.new()
		n.custom_minimum_size.x = 60
		n.text = str(snappedf(s.value, step))
		s.value_changed.connect(func(x: float) -> void:
			n.text = str(snappedf(x, step))
			Settings.put(key, x))
		h.add_child(s)
		h.add_child(n)
		g.add_child(h)
	var pick := func(label: String, key: String, names: Array, vals: Array) -> void:
		var l := Label.new()
		l.text = label
		g.add_child(l)
		var o := OptionButton.new()
		o.custom_minimum_size.x = 290
		for i in names.size():
			o.add_item(names[i])
			if vals[i] == Settings.v[key]:
				o.select(i)
		o.item_selected.connect(func(i: int) -> void: Settings.put(key, vals[i]))
		g.add_child(o)
	slider.call("Mouse sensitivity", "sensitivity", 0.03, 0.8, 0.01)
	pick.call("Invert look", "invert_y", ["No", "Yes"], [false, true])
	slider.call("Field of view", "fov", 65.0, 110.0, 1.0)
	slider.call("View bob", "head_bob", 0.0, 1.0, 0.1)
	slider.call("Master volume", "master", 0.0, 1.0, 0.05)
	slider.call("Music", "music", 0.0, 1.0, 0.05)
	slider.call("Effects", "sfx", 0.0, 1.0, 0.05)
	slider.call("Voices", "voice", 0.0, 1.0, 0.05)
	pick.call("Subtitles", "subtitles", ["On", "Off"], [true, false])
	pick.call("Hints", "hints", ["On", "Off"], [true, false])
	pick.call("Difficulty", "difficulty", ["Draft", "Production", "Final"], [0, 1, 2])
	pick.call("Window", "fullscreen", ["Full screen", "Windowed"], [true, false])
	pick.call("Vertical sync", "vsync", ["On", "Off"], [true, false])
	pick.call("Mirror quality", "mirror", ["Low", "Medium", "High", "Full"], [0.35, 0.6, 0.8, 1.0])
	pick.call("Shadows", "shadows", ["Low", "Medium", "High"], [0, 1, 2])
	pick.call("Anti-aliasing", "msaa", ["Off", "2x", "4x", "8x"], [0, 1, 2, 3])
	pick.call("Render scale", "render_scale", ["60%", "75%", "100%"], [0.6, 0.75, 1.0])
	v.add_child(W95.button("Back", func() -> void: back.call()))
	_begin("options", w[0])


# ------------------------------------------------------------ journal
func journal() -> void:
	Audio.play("ui_open", -10.0, 1.0, &"UI")
	var w := W95.window("My Dream", Vector2(980, 600))
	var v: VBoxContainer = w[1]
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(300, 480)
	list.theme = theme
	h.add_child(list)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", W95.box("sunken", 16))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(pc)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_child(t)
	var pages: Array[String] = []
	var add := func(n: String, body: String, sel := true) -> void:
		var i := list.add_item(n, null, sel)
		if not sel:
			list.set_item_custom_fg_color(i, Color(0.45, 0.45, 0.5))
			list.set_item_disabled(i, true)
		pages.append(body)
	add.call("Now", Story.current())
	if not Game.items.is_empty():
		add.call("— Carrying —", "", false)
		for id: String in Game.items:
			var d := Catalog.item(id)
			add.call(d.name + (" ×%d" % Game.items[id] if Game.items[id] > 1 else ""), "[b]%s[/b]\n\n%s" % [d.name, d.text])
	if not Game.notes.is_empty():
		add.call("— Found —", "", false)
		for i in range(Game.notes.size() - 1, -1, -1):
			var d := Catalog.note(Game.notes[i])
			add.call(d.title, "[b]%s[/b]\n[i]%s[/i]\n\n%s" % [d.title, d.get("from", ""), d.text])
	add.call("— Reference —", "", false)
	add.call("Controls", Story.CONTROLS)
	list.item_selected.connect(func(i: int) -> void:
		t.text = pages[i]
		Audio.play("ui_click", -14.0, 1.0, &"UI"))
	list.select(0)
	t.text = pages[0]
	v.add_child(W95.button("Close", shut))
	_begin("journal", w[0])


## A single found page, shown as the thing itself.
func page(id: String) -> void:
	var d := Catalog.note(id)
	Audio.play("paper", -6.0, randf_range(0.95, 1.05), &"UI")
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	var kind: String = d.get("kind", "paper")
	sb.bg_color = {"paper": Color8(243, 238, 222), "postit": Color8(250, 232, 128), "screen": Color8(8, 20, 14), "card": Color8(236, 226, 206)}.get(kind, Color8(243, 238, 222))
	sb.set_content_margin_all(44)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 22
	sb.shadow_offset = Vector2(5, 9)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(560 if kind != "postit" else 440, 0)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	var ink := Color8(120, 255, 170) if kind == "screen" else Color8(38, 32, 44)
	t.add_theme_color_override("default_color", ink)
	var fn := {"screen": "VT323", "postit": "Playfair-Italic", "card": "Playfair-Italic"}.get(kind, "PlexMono") as String
	t.add_theme_font_override("normal_font", W95.font(fn))
	t.add_theme_font_override("italics_font", W95.font("Playfair-Italic"))
	t.add_theme_font_size_override("normal_font_size", {"screen": 27, "postit": 27, "card": 24}.get(kind, 19))
	t.text = "%s%s" % ["[font_size=28]%s[/font_size]\n%s\n\n" % [d.title, "[i]%s[/i]" % d.from if d.get("from", "") != "" else ""] if kind != "postit" else "", d.text]
	p.add_child(t)
	p.rotation_degrees = randf_range(-1.6, 1.6) if kind != "screen" else 0.0
	_begin("page", p)


## Digits on a plate. The keyboard works too.
func keypad(title: String, code: String, ok: Callable) -> void:
	Audio.play("ui_open", -10.0, 1.0, &"UI")
	var w := W95.window(title, Vector2(270, 0))
	var v: VBoxContainer = w[1]
	var out := Label.new()
	out.add_theme_font_override("font", W95.font("VT323"))
	out.add_theme_font_size_override("font_size", 46)
	out.add_theme_color_override("font_color", Color8(60, 255, 130))
	out.add_theme_stylebox_override("normal", _dark())
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.text = "_".repeat(code.length())
	v.add_child(out)
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	_pad = {"code": code, "in": "", "out": out, "ok": ok}
	for k: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "×"]:
		var b := W95.button(k, func() -> void: _digit(k))
		b.custom_minimum_size = Vector2(74, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(b)
	_begin("keypad", w[0])


var _pad := {}


func _dark() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color8(6, 26, 14)
	s.set_content_margin_all(6)
	return s


func _digit(k: String) -> void:
	if _pad.is_empty():
		return
	if k == "×":
		shut()
		return
	if k == "C":
		_pad.in = ""
	else:
		_pad.in += k
	Audio.play("key_beep", -10.0, 1.0 + 0.04 * k.to_int(), &"UI")
	(_pad.out as Label).text = _pad.in + "_".repeat(maxi(0, _pad.code.length() - _pad.in.length()))
	if _pad.in.length() >= _pad.code.length():
		if _pad.in == _pad.code:
			var f: Callable = _pad.ok
			_pad = {}
			Audio.play("key_ok", -4.0, 1.0, &"UI")
			shut()
			f.call()
		else:
			Audio.play("key_bad", -4.0, 1.0, &"UI")
			_pad.in = ""
			(_pad.out as Label).text = "NO"


func shop(title: String, entries: Array, sound := "vend") -> void:
	Audio.play("ui_open", -10.0, 1.0, &"UI")
	var w := W95.window(title, Vector2(560, 0))
	var v: VBoxContainer = w[1]
	var have := Label.new()
	have.text = "Samples: %d" % Game.stats.samples
	v.add_child(have)
	for e: Dictionary in entries:
		var max_ed: bool = e.cost < 0
		var b := W95.button("%s%s" % [e.name, "    —    %d samples" % e.cost if not max_ed else "    —    complete"], func() -> void:
			if Game.stats.samples < e.cost:
				Audio.play("key_bad", -6.0, 1.0, &"UI")
				return
			Game.stats.samples -= e.cost
			(e.buy as Callable).call()
			Game.stats_changed.emit()
			Audio.play(sound, -3.0, 1.0, &"UI")
			shut())
		b.disabled = max_ed or Game.stats.samples < e.cost or not (e.can as Callable).call()
		v.add_child(b)
		if e.has("note"):
			var l := Label.new()
			l.text = e.note
			l.add_theme_font_override("font", W95.font("PlexSans-Italic"))
			l.add_theme_color_override("font_color", Color(0.25, 0.25, 0.3))
			v.add_child(l)
	v.add_child(W95.button("Close", shut))
	_begin("shop", w[0])
