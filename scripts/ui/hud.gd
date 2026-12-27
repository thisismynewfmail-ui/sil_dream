extends CanvasLayer
## Everything drawn over the picture. Kept small on purpose.

signal talk_finished

var cursor: DreamCursor
var root: Control
var _stat: StatPanel
var _ammo: AmmoPanel
var _sub: RichTextLabel
var _toasts: VBoxContainer
var _hurt: ColorRect
var _hurt_mat: ShaderMaterial
var _dirs: Array = []                 # {from, t}
var _player: Player
var _talk := {}
var _choices: VBoxContainer
var _talk_box: Control
var _objective: Label
var _obj_t := 0.0
var menu: Control
var _sub_t := 0.0
var _hints: Array[Dictionary] = []
var _hint: Label
var _hint_box: PanelContainer
var _hint_t := 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.hud = self
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_hurt = ColorRect.new()
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt_mat = ShaderMaterial.new()
	_hurt_mat.shader = load("res://assets/shaders/ui_hurt.gdshader")
	_hurt.material = _hurt_mat
	root.add_child(_hurt)
	_stat = StatPanel.new()
	root.add_child(_stat)
	_ammo = AmmoPanel.new()
	root.add_child(_ammo)
	cursor = DreamCursor.new()
	root.add_child(cursor)
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toasts.offset_left = -380
	_toasts.offset_right = -28
	_toasts.offset_top = -40
	_toasts.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)
	_objective = Label.new()
	_objective.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_objective.position = Vector2(30, 26)
	_objective.add_theme_font_override("font", W95.font("Playfair-Italic"))
	_objective.add_theme_font_size_override("font_size", 25)
	_objective.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_objective.add_theme_constant_override("shadow_offset_x", 2)
	_objective.add_theme_constant_override("shadow_offset_y", 2)
	_objective.modulate.a = 0.0
	root.add_child(_objective)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -480
	_sub.offset_right = 480
	_sub.offset_top = -210
	_sub.offset_bottom = -90
	_sub.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.add_theme_font_override("normal_font", W95.font("PlexSans"))
	_sub.add_theme_font_override("italics_font", W95.font("PlexSans-Italic"))
	_sub.add_theme_font_override("bold_font", W95.font("PlexSans-Bold"))
	for n: String in ["normal_font_size", "italics_font_size", "bold_font_size"]:
		_sub.add_theme_font_size_override(n, 23)
	_sub.add_theme_color_override("default_color", Color(0.96, 0.96, 0.93))
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_sub.add_theme_constant_override("outline_size", 7)
	root.add_child(_sub)
	_choices = VBoxContainer.new()
	_choices.theme = W95.theme()
	_choices.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_choices.offset_left = -360
	_choices.offset_right = 360
	_choices.offset_top = -230
	_choices.offset_bottom = -26
	_choices.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.add_theme_constant_override("separation", 4)
	_choices.visible = false
	root.add_child(_choices)
	Game.message.connect(func(t: String, kind: String) -> void: toast(t, kind))
	Game.note_added.connect(func(id: String) -> void: toast("Note: " + str(Catalog.note(id).title), "note"))
	_hint_box = PanelContainer.new()
	_hint_box.position = Vector2(30, 76)
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_box.modulate.a = 0.0
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color8(255, 255, 225)
	hs.border_color = Color.BLACK
	hs.set_border_width_all(1)
	hs.set_content_margin_all(10)
	hs.shadow_color = Color(0, 0, 0, 0.45)
	hs.shadow_size = 3
	hs.shadow_offset = Vector2(3, 3)
	_hint_box.add_theme_stylebox_override("panel", hs)
	_hint = Label.new()
	_hint.custom_minimum_size = Vector2(400, 0)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_override("font", W95.font("PlexSans"))
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Color.BLACK)
	_hint_box.add_child(_hint)
	root.add_child(_hint_box)
	Game.flag_changed.connect(func(f: String, v: Variant) -> void:
		if v and f == "has_hand":
			hint("hand", 1.0)
		elif v and f == "a1_seen_under":
			hint("reflection"))
	menu = GameMenu.new()
	add_child(menu)


func bind(p: Player) -> void:
	_player = p
	p.hurt.connect(func(amount: float, from: Vector3) -> void:
		_dirs.append({"from": from, "t": 1.0})
		_hurt_mat.set_shader_parameter("flash", clampf(amount / 25.0, 0.25, 1.0)))


func _process(dt: float) -> void:
	var p := Game.player
	var on := p != null and is_instance_valid(p)
	root.visible = on
	if not on:
		_player = null
		_hints.clear()
		_hint_t = 0.0
		return
	if _player != p:
		bind(p)
	var hide_hud := p.locked or p.dead
	cursor.visible = not p.dead and _talk.is_empty() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not (p.locked and p.use_locked_to == null)
	_stat.visible = not hide_hud
	_ammo.visible = not hide_hud
	var f: float = _hurt_mat.get_shader_parameter("flash") if _hurt_mat.get_shader_parameter("flash") != null else 0.0
	_hurt_mat.set_shader_parameter("flash", maxf(0.0, f - dt * 2.2))
	_hurt_mat.set_shader_parameter("low", clampf(1.0 - p.fidelity / 45.0, 0.0, 1.0))
	_hurt_mat.set_shader_parameter("sand", 1.0 - (p.slow - 0.45) / 0.55)
	for d: Dictionary in _dirs:
		d.t -= dt * 1.1
	_dirs = _dirs.filter(func(d: Dictionary) -> bool: return d.t > 0.0)
	var ang := 0.0
	var a := 0.0
	if not _dirs.is_empty():
		var to: Vector3 = _dirs[-1].from - p.eye_position()
		var l := p.camera.global_basis.inverse() * to
		ang = atan2(l.x, -l.z)
		a = _dirs[-1].t
	_hurt_mat.set_shader_parameter("dir_angle", ang)
	_hurt_mat.set_shader_parameter("dir_amount", a)
	_obj_t -= dt
	_objective.modulate.a = move_toward(_objective.modulate.a, 1.0 if _obj_t > 0.0 else 0.0, dt * 1.4)
	if _sub_t > 0.0 and _talk.is_empty():
		_sub_t -= dt
		if _sub_t <= 0.0:
			_sub.text = ""
	_update_cursor(p)
	_run_hints(dt)
	if not _talk.is_empty():
		_run_talk(dt)


func _update_cursor(p: Player) -> void:
	var s := "arrow"
	var tip := ""
	var w := p.rig.current if not p.rig.lowered else null
	if p.use_locked_to:
		s = "rotate"
	elif p.hands.held:
		s = "rotate" if Input.is_action_pressed("rotate_held") and p.hands.by_gizmo else "grab"
	elif p.focus and p.focus_text != "":
		s = p.focus.cursor_shape() if p.focus.has_method("cursor_shape") else "hand"
		tip = p.focus_text
	elif w and w.id == "gizmo":
		s = "rotate" if w.device else ("move" if w.target else "arrow")
		if w.target and w.target.has_method("gizmo_text"):
			tip = w.target.gizmo_text()
	elif w:
		s = "cross"
		if w.id == "raytracer" and w.reloading > 0.0:
			s = "busy"
	elif Clock.stopped():
		s = "arrow"
	cursor.shape = s
	cursor.tip = tip
	cursor.tick_ring = Game.scene_path.contains("area1") and w != null


# ------------------------------------------------------------ small messages
func toast(t: String, kind := "info") -> void:
	var l := Label.new()
	l.text = {"item": "+ ", "note": "", "save": "", "info": "", "secret": ""}.get(kind, "") + t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_override("font", W95.font("PlexSans-Bold" if kind in ["item", "secret"] else "PlexSans"))
	l.add_theme_font_size_override("font_size", 21)
	l.add_theme_color_override("font_color", {"item": Color(1, 0.90, 0.55), "note": Color(0.75, 0.92, 1), "secret": Color(1.0, 0.6, 0.95)}.get(kind, Color.WHITE))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	_toasts.add_child(l)
	while _toasts.get_child_count() > 6:
		_toasts.get_child(0).free()
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func objective(t: String, seconds := 7.0) -> void:
	_objective.text = t
	_obj_t = seconds


## A tooltip in the corner, the first time something matters and never again.
func hint(id: String, delay := 0.0) -> void:
	if not Settings.v.get("hints", true) or Game.flag("hint_" + id) or OS.has_environment("SD_BOT"):
		return
	Game.flags["hint_" + id] = true
	_hints.append({"text": Story.HINTS[id], "wait": delay})


func _run_hints(dt: float) -> void:
	if _hint_t > 0.0:
		_hint_t -= dt
		_hint_box.modulate.a = move_toward(_hint_box.modulate.a, 1.0 if _hint_t > 0.5 else 0.0, dt * 3.0)
		return
	_hint_box.modulate.a = move_toward(_hint_box.modulate.a, 0.0, dt * 3.0)
	if _hints.is_empty() or not _talk.is_empty() or Game.player.locked:
		return
	_hints[0].wait -= dt
	if _hints[0].wait > 0.0:
		return
	var h: Dictionary = _hints.pop_front()
	_hint.text = h.text
	_hint_box.reset_size()
	_hint_t = 4.5 + str(h.text).length() * 0.055
	Audio.play("ui_open", -14.0, 1.2, &"UI")


func subtitle(who: String, t: String, seconds := 4.0, col := Color(1, 0.88, 0.6)) -> void:
	if not Settings.v.subtitles or not _talk.is_empty():
		return
	_sub.text = "[center]%s%s[/center]" % ["[color=#%s]%s:[/color]  " % [col.to_html(false), who] if who != "" else "", t]
	_sub.visible_ratio = 1.0
	_sub_t = seconds


# ------------------------------------------------------------ conversation
## script: {node: {who, text, voice, next, choices: [{text, next, if, do}], do, color}}
func talk(npc: Node3D, script: Dictionary, start := "start") -> void:
	if not _talk.is_empty():
		return
	_talk = {"npc": npc, "script": script, "node": "", "t": 0.0, "len": 0.0, "await": false}
	var p := Game.player
	p.locked = true
	p.velocity = Vector3.ZERO
	p.rig.lower(true)
	_go(start)


func talking() -> bool:
	return not _talk.is_empty()


func _go(n: String) -> void:
	for c in _choices.get_children():
		c.queue_free()
	_choices.visible = false
	var s: Dictionary = _talk.script
	if n == "" or not s.has(n):
		_end_talk()
		return
	var d: Dictionary = s[n]
	_talk.node = n
	_talk.t = 0.0
	_talk["await"] = false
	if d.has("do"):
		(d.do as Callable).call()
		if _talk.is_empty():
			return
	if d.has("branch"):
		_go((d.branch as Callable).call())
		return
	var txt: String = d.get("text", "")
	var L := Audio.say(d.get("voice", ""), _talk.npc) if d.has("voice") else 0.0
	_talk.len = maxf(L + 0.35, 1.3 + txt.length() * 0.052) if L <= 0.0 else L + 0.4
	_talk["vo"] = L
	var col: Color = d.get("color", Color(1, 0.88, 0.6))
	_sub.text = "[center][color=#%s]%s[/color]\n%s[/center]" % [col.to_html(false), d.get("who", ""), txt]
	_sub.visible_ratio = 0.0
	if _talk.npc and _talk.npc.has_method("on_line"):
		_talk.npc.on_line(d)


func _run_talk(dt: float) -> void:
	_talk.t += dt
	var p := Game.player
	var npc: Node3D = _talk.npc
	if npc and is_instance_valid(npc):
		var at: Vector3 = npc.look_point() if npc.has_method("look_point") else npc.global_position + Vector3(0, 1.6, 0)
		var d := (at - p.eye_position()).normalized()
		p.yaw = lerp_angle(p.yaw, atan2(-d.x, -d.z), 1.0 - exp(-4.5 * dt))
		p.pitch = lerpf(p.pitch, asin(d.y), 1.0 - exp(-4.5 * dt))
	var d2: Dictionary = _talk.script[_talk.node]
	var speak: float = _talk.vo if _talk.vo > 0.0 else str(d2.get("text", "")).length() * 0.034
	_sub.visible_ratio = clampf(_talk.t / maxf(speak * 0.86, 0.01), 0.0, 1.0)
	if _talk["await"]:
		return
	if _talk.t >= _talk.len:
		_advance()


func _advance() -> void:
	var d: Dictionary = _talk.script[_talk.node]
	if d.has("choices"):
		_talk["await"] = true
		_sub.visible_ratio = 1.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var i := 1
		for c: Dictionary in d.choices:
			if c.has("if") and not (c["if"] as Callable).call():
				continue
			var b := W95.button("%d.  %s" % [i, c.text], func() -> void:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				if c.has("do"):
					(c.do as Callable).call()
				if not _talk.is_empty():
					_go(c.get("next", "")))
			b.set_meta("key", i)
			b.add_theme_font_size_override("font_size", 20)
			_choices.add_child(b)
			i += 1
		_choices.visible = true
	else:
		_go(d.get("next", ""))


func _end_talk() -> void:
	var npc: Node = _talk.get("npc")
	_talk = {}
	_sub.text = ""
	_choices.visible = false
	Audio.hush()
	var p := Game.player
	if p:
		p.locked = false
		p.rig.lower(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if npc and is_instance_valid(npc) and npc.has_method("on_talk_end"):
		npc.on_talk_end()
	talk_finished.emit()


func stop_talk() -> void:
	if not _talk.is_empty():
		_end_talk()


func _input(e: InputEvent) -> void:
	if _talk.is_empty() or get_tree().paused:
		return
	if _talk["await"]:
		if e is InputEventKey and e.pressed and not e.echo:
			var k: int = e.physical_keycode - KEY_0
			for b in _choices.get_children():
				if b.has_meta("key") and b.get_meta("key") == k and not b.is_queued_for_deletion():
					(b as Button).pressed.emit()
					get_viewport().set_input_as_handled()
					return
	elif _talk.t > 0.18 and (e.is_action_pressed("use") or e.is_action_pressed("fire") or e.is_action_pressed("jump")):
		get_viewport().set_input_as_handled()
		if _sub.visible_ratio < 0.98:
			_talk.t = maxf(_talk.t, _talk.len - 0.35)
			_talk.vo = minf(_talk.vo, 0.01)
			_sub.visible_ratio = 1.0
		else:
			Audio.hush()
			_advance()


# ------------------------------------------------------------ readouts
class StatPanel extends Control:
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var p := Game.player
		if p == null:
			return
		var f := W95.font("Michroma")
		var o := Vector2(34, size.y - 40)
		var v := ceili(p.fidelity)
		var low := p.fidelity < 30.0
		var col := Color(1.0, 0.45, 0.35) if low else Color(0.92, 0.95, 1.0)
		var sh := Color(0, 0, 0, 0.7)
		draw_string(f, o + Vector2(2, 2), str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, sh)
		draw_string(f, o, str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, col)
		draw_string(f, o + Vector2(1, -45), "FIDELITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, sh)
		draw_string(f, o + Vector2(0, -46), "FIDELITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 0.75))
		var n := int(Game.max_fidelity() / 5.0)
		for i in n:           # one pixel per five points; they go grey, then they go
			var on := p.fidelity > i * 5.0
			var r := Rect2(o + Vector2(i * 9, 12), Vector2(7, 7))
			draw_rect(Rect2(r.position + Vector2(1, 1), r.size), Color(0, 0, 0, 0.6))
			draw_rect(r, col if on else Color(1, 1, 1, 0.12))
		if Game.stats.samples > 0:
			var x := o + Vector2(0, -74)
			draw_string(f, x + Vector2(1, 1), "%d SAMPLES" % Game.stats.samples, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, sh)
			draw_string(f, x, "%d SAMPLES" % Game.stats.samples, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.90, 0.55, 0.9))


class AmmoPanel extends Control:
	var _pop := 0.0
	var _last := -1

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_pop = maxf(0.0, _pop - dt * 6.0)
		queue_redraw()

	func _draw() -> void:
		var p := Game.player
		if p == null or p.rig == null or p.rig.current == null:
			return
		var f := W95.font("Michroma")
		var a := p.rig.current.ammo()
		var o := Vector2(size.x - 34, size.y - 40)
		var sh := Color(0, 0, 0, 0.7)
		var name := p.rig.current.title.to_upper()
		var nw := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(f, o + Vector2(-nw + 1, -45), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, sh)
		draw_string(f, o + Vector2(-nw, -46), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.92, 0.95, 1.0, 0.75))
		if a.is_empty():
			return
		if a[0] != _last:
			_last = a[0]
			_pop = 1.0
		var s := "%d" % a[0]
		var r := "/ %d" % a[1]
		var rw := f.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var sz := int(40 + 5 * _pop)
		var sw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var col := Color(1.0, 0.45, 0.35) if a[0] == 0 else Color(0.92, 0.95, 1.0)
		draw_string(f, o + Vector2(-rw + 2, 2), r, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, sh)
		draw_string(f, o + Vector2(-rw, 0), r, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(col, 0.7))
		draw_string(f, o + Vector2(-rw - sw - 12, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, sh)
		draw_string(f, o + Vector2(-rw - sw - 14, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
