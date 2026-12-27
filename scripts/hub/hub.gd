extends Node3D
## Hotel Radiosity. Rooms, routines, and the five breakers that hold them up.

const BREAKERS := ["TEXTURES", "RADIOSITY", "SMOOTHING", "GRAVITY", "GUESTS"]
const TV := [2, 3, 5, 10, 11, 12, 0]

@onready var lathe: MrLathe = $Guests/MrLathe
@onready var ior: Ior = $Guests/Ior
@onready var nurbs: Nurbs = $Guests/Nurbs
@onready var room_screen: MeshInstance3D = $Room1/Monitor.find_child("monitor_screen", true, false)

var switches := {"TEXTURES": true, "RADIOSITY": true, "SMOOTHING": true, "GRAVITY": true, "GUESTS": true}
var _levers := {}
var _lift_at := 0                      # 0 lobby, 1 basement
var _lift_open := {0: false, 1: false}
var _lift_t := {0: 0.0, 1: 0.0}
var _lift_busy := false
var _pa := 38.0
var _pa_last := ""
var _tv := 0
var _juke := 0
var _zone := ""
var _taps := {}
var _keys: Array[Node3D] = []
var _self: Node3D                      # what the washroom mirror has instead of you
var _self_seen := 0.0
var _self_skel: Skeleton3D
var _self_walk := 0.0
var _greeted := false
var _mob := 0.0


func _ready() -> void:
	add_to_group("persist")
	Shadow.reset()
	Fx.clear()
	Clock.set_stage(3, true)
	_globals()
	Game.level_ready(self)
	for n: Node in $Use.find_children("*", "Usable", true, false):
		(n as Usable).used.connect(_on_used.bind(n))
	for i in BREAKERS.size():
		_levers[BREAKERS[i]] = $Farm.get_node("Lever%d" % i)
	for pl: Plinth in $Collection.get_children():
		pl.filled.connect(_on_filled)
	_build_synth()
	_screen(room_screen, "untitled_after" if Game.flag("a1_done") else "untitled")
	_tv_set(0)
	var pc := $Office/PC.find_child("monitor_screen", true, false) as MeshInstance3D
	_mode(pc, 4)
	(pc.material_override as ShaderMaterial).set_shader_parameter("phosphor", Color(0.35, 1.0, 0.55))
	_apply_switches(true)
	Audio.music("hotel", {}, 0.5)
	Audio.ambience("hotel", -12.0)
	_mix(true)
	var hand := $Props.get_node_or_null("Hand")
	if hand and Game.flag("has_hand"):
		hand.queue_free()
		$Use/TakeHand.enabled = false
	Game.set_flag("in_hub")
	await get_tree().physics_frame
	_place_player()


func _exit_tree() -> void:
	_globals()
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 9.8)


func _globals() -> void:
	for k: String in ["sd_textures", "sd_smooth", "sd_radiosity"]:
		RenderingServer.global_shader_parameter_set(k, 1.0)


func _place_player() -> void:
	var p := Game.player
	if p == null:
		return
	if Game.spawn_id == "room1" and not Game.flag("woke_" + str(Game.flag("a1_done"))):
		Game.set_flag("woke_" + str(Game.flag("a1_done")))
		p.teleport(Vector3(-3.0, 4.62, -13.3), deg_to_rad(102), -0.05)
		Game.spawn_id = "lobby"
		if Game.flag("a1_done"):
			await get_tree().create_timer(2.0).timeout
			Hud.objective(Story.objective())
	elif not Game.flag("arrived"):
		Game.set_flag("arrived")
		p.teleport(Vector3(0, 0.02, 8.4), 0.0, 0.06)
		await get_tree().create_timer(2.6).timeout
		Hud.objective("HOTEL RADIOSITY", 5.0)
		Hud.hint("move", 1.5)
		Hud.hint("journal", 9.0)
	Game.save_game("auto")


# ------------------------------------------------------------ using things
func _on_used(p: Player, u: Usable) -> void:
	var n := str(u.name)
	match n:
		"TakeHand": _take_hand(u)
		"Bell":
			Audio.play_at("bell_desk", u.global_position, 0.0, randf_range(0.99, 1.01))
			lathe.ring()
			if lathe.present and not Hud.talking() and not Game.flag("met_lathe"):
				lathe.speak()
		"Register": _read("ledger")
		"Rules": _read("rules")
		"Menu": _read("menu")
		"Phone": _phone()
		"OfficePad": Hud.menu.keypad("Back Office", "152", func() -> void:
			$Doors/Office.unlock()
			$Doors/Office.swing(true, p.global_position))
		"Safe":
			if Game.flag("safe_open"):
				return
			Hud.menu.keypad("Safe", "1993", _open_safe)
		"OfficePC": _read("office_mail")
		"LiftCall": _lift_doors(0, true)
		"LiftCallB": _lift_doors(1, true)
		"LiftL", "LiftL2": _ride(0)
		"LiftB", "LiftB2": _ride(1)
		"LiftUp", "LiftUp2":
			Audio.play_at("lift_no", u.global_position)
			Hud.subtitle("", "That floor has not been rendered.", 2.5)
		"Bed": _lie_down()
		"Vending": _vending()
		"Settings": _settings()
		"TV":
			_tv = (_tv + 1) % TV.size()
			_tv_set(_tv)
			Audio.play_at("tv_click", u.global_position, -4.0)
		"Jukebox": _jukebox(u)
		"Revolving":
			Audio.play_at("door_locked", u.global_position, -6.0)
			Hud.subtitle("", "There is nothing out there. Somebody checked.", 3.0)
		"Chute": _chute(p)
		"Dryer": Audio.play_at("dryer", u.global_position, -2.0)
		"Grille": pass
		_:
			if n.begins_with("Lever"):
				_throw(BREAKERS[n.trim_prefix("Lever").to_int()])
			elif n.begins_with("Tap"):
				_tap(u)
			elif n.begins_with("Toilet"):
				Audio.play_at("flush", u.global_position, 0.0, randf_range(0.95, 1.05))
			elif n.begins_with("Knock"):
				_knock(n.trim_prefix("Knock").to_int(), u)
			elif n.begins_with("Key"):
				_play_key(n.trim_prefix("Key").to_int())


func _read(id: String) -> void:
	Game.add_note(id)
	Hud.menu.page(id)


func _take_hand(u: Usable) -> void:
	u.enabled = false
	Game.set_flag("has_hand")
	Audio.play("take_hand", 0.0)
	var h := $Props.get_node_or_null("Hand") as Node3D
	if h:
		var p := Game.player
		var t := create_tween().set_parallel()
		t.tween_property(h, "global_position", p.eye_position() + p.camera.global_basis * Vector3(0.2, -0.25, -0.4), 0.5).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(h, "scale", h.scale * 1.1, 0.5)
		await t.finished
		h.queue_free()
	Hud.toast("A hand", "item")
	await get_tree().create_timer(0.5).timeout
	if lathe.present:
		Game.set_flag("met_lathe")
		lathe.speak("ml_hand_1")


func _phone() -> void:
	Audio.play_at("phone_tone", $Use/Phone.global_position, -6.0)
	Hud.subtitle("Telephone", ["The number you have dialled has not been modelled.", "You are the first caller in the queue. There is no queue.", "...and that's when I realised the reflection was half a second ahead.", "This is a recording of you hanging up."][randi() % 4], 4.0, Color(0.8, 0.9, 1.0))


func _open_safe() -> void:
	Game.set_flag("safe_open")
	var d := $Office/SafeDoor as Node3D
	Audio.play_at("safe_open", d.global_position, 0.0)
	d.create_tween().tween_property(d, "rotation:y", d.rotation.y - 1.9, 0.9).set_trans(Tween.TRANS_CUBIC)
	for q in $Office/SafeLoot.get_children():
		if q is Pickup:
			(q as Pickup).appear(0.5)


# ------------------------------------------------------------ the lift: two cars, one ride
func _lift_doors(floor_: int, open: bool) -> void:
	if _lift_open[floor_] == open:
		return
	_lift_open[floor_] = open
	Audio.play_at("lift_door", Vector3(3.9, -5.0 * floor_ + 1.0, -11.55), -2.0)
	if open:
		Audio.play_at("lift_ding", Vector3(3.9, -5.0 * floor_ + 2.2, -11.55), -6.0)
		await get_tree().create_timer(6.0).timeout
		var p := Game.player
		while p and p.global_position.distance_to(Vector3(4.2, -5.0 * floor_, -11.55)) < 1.5 and not _lift_busy:
			await get_tree().create_timer(0.5).timeout
		_lift_doors(floor_, false)


func _ride(to: int) -> void:
	var p := Game.player
	var here := 1 if p.global_position.y < -2.0 else 0
	if _lift_busy:
		return
	if to == here:
		_lift_doors(here, true)
		return
	if to == 1 and not Game.has("farm_key") and not Game.flag("been_down"):
		Audio.play_at("lift_no", p.global_position + Vector3.UP)
		Hud.subtitle("", "Staff only. It wants a service key.", 3.0)
		return
	_lift_busy = true
	Audio.play_at("lift_button", p.global_position + Vector3.UP, -4.0)
	_lift_open[here] = false
	Audio.play_at("lift_door", p.global_position, -2.0)
	await get_tree().create_timer(1.3).timeout
	Audio.play("lift_move", -3.0)
	await get_tree().create_timer(1.6).timeout
	p.global_position.y += -5.0 if to == 1 else 5.0
	p.reset_physics_interpolation()
	p._place_camera(0.0)
	await get_tree().create_timer(1.8).timeout
	if to == 1:
		Game.set_flag("been_down")
	_lift_busy = false
	_lift_doors(to, true)


func _chute(p: Player) -> void:
	p.locked = true
	Audio.play("chute", 0.0)
	await Curtain.close("fade")
	p.teleport(Vector3(-7.2, -3.4, -14.95), PI, -0.3)
	await get_tree().create_timer(0.7).timeout
	p.locked = false
	Game.set_flag("been_down")
	Curtain.open("fade")
	Audio.play("land_soft", 0.0)


# ------------------------------------------------------------ the breaker panel
func _throw(n: String) -> void:
	switches[n] = not switches[n]
	Audio.play_at("breaker_on" if switches[n] else "breaker_off", (_levers[n] as Node3D).global_position, 2.0)
	_apply_switches(false)
	if not switches[n]:
		Game.set_flag("broke_" + n.to_lower())


func _apply_switches(instant: bool) -> void:
	for n: String in BREAKERS:
		var l := _levers[n] as Node3D
		var goal := -0.55 if switches[n] else 0.55
		if instant:
			l.rotation.x = goal
		else:
			l.create_tween().tween_property(l, "rotation:x", goal, 0.12)
	for d: Array in [["TEXTURES", "sd_textures"], ["RADIOSITY", "sd_radiosity"], ["SMOOTHING", "sd_smooth"]]:
		RenderingServer.global_shader_parameter_set(d[1], 1.0 if switches[d[0]] else 0.0)
	var g: bool = switches.GRAVITY
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 9.8 if g else 0.25)
	if Game.player:
		Game.player.gravity_scale = 1.0 if g else 0.28
	if not instant:
		for pr in get_tree().get_nodes_in_group("props"):
			if pr is Prop and not (pr as Prop).held:
				(pr as Prop).sleeping = false
				if not g:
					(pr as Prop).apply_central_impulse(Vector3(randf_range(-.2, .2), randf_range(.35, .8), randf_range(-.2, .2)) * (pr as Prop).mass)
	for q in get_tree().get_nodes_in_group("guests"):
		if q.has_method("set_present"):
			q.set_present(switches.GUESTS)


# ------------------------------------------------------------ comforts
func _tap(u: Usable) -> void:
	var on: bool = not _taps.get(u.name, false)
	_taps[u.name] = on
	var w := u.get_node_or_null("Water") as MeshInstance3D
	if w:
		w.visible = on
	if on:
		u.set_meta("loop", Audio.loop_on("tap_run", u, -8.0, 2.0, 12.0))
	elif u.has_meta("loop") and is_instance_valid(u.get_meta("loop")):
		u.get_meta("loop").queue_free()
	Audio.play_at("tap_turn", u.global_position, -8.0)
	u.prompt = "Turn off the tap" if on else "Turn on the tap"


func _knock(n: int, u: Usable) -> void:
	Audio.play_at("knock", u.global_position, 0.0)
	await get_tree().create_timer(1.1).timeout
	Audio.play_at("behind_%d" % n, u.global_position - Vector3(0, 0, 0.0), -5.0, 1.0, 3.0)
	Hud.subtitle("", {2: "Somebody inside is drawing one very long curve.", 3: "Applause, for about a second. Then a cough.", 4: "The knock comes back from the other side. It comes back first.", 5: "Two people, asleep. One of them is pretending.", 6: "Nothing. The kind that is listening."}[n], 4.5)


func _tv_set(i: int) -> void:
	var s := $Lounge/TV.find_child("tv_screen", true, false) as MeshInstance3D
	var m: int = TV[i]
	if m >= 10:
		_screen(s, "picture_%d" % (m - 10))
	else:
		_mode(s, m)


func _mode(s: MeshInstance3D, m: int) -> void:
	var mat: ShaderMaterial = (load("res://assets/materials/crt_screen.tres") as ShaderMaterial).duplicate()
	mat.set_shader_parameter("mode", m)
	s.material_override = mat


func _screen(s: MeshInstance3D, tex: String) -> void:
	_mode(s, 1)
	var p := "res://assets/textures/%s.jpg" % tex
	if ResourceLoader.exists(p):
		(s.material_override as ShaderMaterial).set_shader_parameter("screen", load(p))


func _jukebox(u: Usable) -> void:
	_juke = (_juke + 1) % 3
	Audio.play_at("coin", u.global_position, -4.0)
	match _juke:
		0: Audio.music("hotel", {}, 1.5)
		1: Audio.music("hours", {"glass": 0.9, "choir": 0.6, "bass": 0.7, "pulse": 0.4}, 1.5)
		2: Audio.music("title", {"pad": 1.0, "bells": 1.0}, 1.5)
	Hud.toast(["Lobby (Bounce Light)", "Two Minutes Past Twelve", "First Render"][_juke], "note")
	_mix(true)


func _vending() -> void:
	Hud.menu.shop("Refreshments", [
		{"name": "Rays ×12", "cost": 4, "can": func() -> bool: return Game.stats.rays < 96, "buy": func() -> void: Game.stats.rays = mini(96, Game.stats.rays + 12)},
		{"name": "Triangles ×6", "cost": 5, "can": func() -> bool: return "tessellator" in Game.stats.weapons and Game.stats.tris < 36, "buy": func() -> void: Game.stats.tris = mini(36, Game.stats.tris + 6)},
		{"name": "Anti-Alias, 25 Fidelity", "cost": 4, "can": func() -> bool: return Game.player.fidelity < Game.max_fidelity(), "buy": func() -> void: Game.player.heal(25)},
	], "vend")


func _settings() -> void:
	var up := Game.upgrades
	var item := func(k: String, n: String, costs: Array, what: String) -> Dictionary:
		var lv: int = up[k]
		return {"name": "%s  %s" % [n, "■".repeat(lv) + "□".repeat(costs.size() - lv)], "note": what, "cost": costs[lv] if lv < costs.size() else -1, "can": func() -> bool: return up[k] < costs.size(), "buy": func() -> void:
			up[k] += 1
			if k == "fidelity":
				Game.player.heal(25)}
	Hud.menu.shop("Render Settings", [
		item.call("depth", "Max ray depth", [12, 20, 30], "One more bounce before a ray gives up."),
		item.call("samples", "Samples per pixel", [10, 18, 28], "Truer aim. Twenty per cent more in every hit."),
		item.call("fidelity", "Maximum Fidelity", [10, 18], "Twenty-five more of you."),
	], "upgrade")


func _build_synth() -> void:
	var root := $Lounge/Synth/Keys as Node3D
	for i in root.get_child_count():
		_keys.append(root.get_child(i))


func _play_key(i: int) -> void:
	var k := _keys[i]
	Audio.play_at("synth_note", k.global_position, -2.0, pow(2.0, (i - 12) / 12.0), 8.0)
	var y: float = k.get_meta("y")
	var t := k.create_tween()
	t.tween_property(k, "position:y", y - 0.010, 0.04)
	t.tween_property(k, "position:y", y, 0.18)


# ------------------------------------------------------------ into the picture
func _lie_down() -> void:
	var p := Game.player
	if p.locked or Game.changing:
		return
	if Game.flag("a1_done"):
		Hud.subtitle("", "The rest of the picture has not been rendered yet.", 3.5)
	p.locked = true
	p.set_physics_process(false)
	p.set_process(false)
	Hud.root.visible = false
	Audio.play("bed", -4.0)
	Audio.mix({"pad": 0.35}, 2.0)
	var cam := p.camera
	var sc := room_screen.global_transform * Vector3(0, 0.222, 0.20)
	var nrm := room_screen.global_basis.z.normalized()
	var a := cam.global_transform
	var lie := Transform3D(Basis.looking_at(sc - Vector3(-3.55, 5.62, -15.0), Vector3.UP), Vector3(-3.55, 5.62, -15.0))
	var t := create_tween()
	t.tween_method(func(x: float) -> void: cam.global_transform = a.interpolate_with(lie, x), 0.0, 1.0, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(1.1)
	var close := Transform3D(Basis.looking_at(-nrm, Vector3.UP), sc + nrm * 0.17)
	t.tween_callback(func() -> void: Audio.play("dream_in", 0.0))
	t.tween_method(func(x: float) -> void:
		cam.global_transform = lie.interpolate_with(close, x)
		cam.fov = lerpf(p._fov, 60.0, x), 0.0, 1.0, 3.6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	Game.goto_scene(Game.AREA1, "start", "render")


func _on_filled(pl: Plinth) -> void:
	Game.set_flag("placed_%d" % pl.number)
	Game.set_flag("acq_kind", pl.holding)
	Audio.play("collection_chord", 0.0)
	await get_tree().create_timer(2.4).timeout
	_mix(false)
	Hud.objective(Story.objective())
	Game.save_game("auto")
	await get_tree().create_timer(5.0).timeout
	_announce("pa_6")


func _announce(id: String) -> void:
	if Hud.talking() or not switches.GUESTS:
		return
	_pa_last = id
	Audio.play("pa_chime", -8.0)
	await get_tree().create_timer(1.5).timeout
	if Hud.talking():
		return
	Audio.say(id)
	Hud.subtitle("", Lines.say(id).text, 5.0, Color.WHITE)


# ------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	var p := Game.player
	if p == null:
		return
	for f in 2:
		_lift_t[f] = move_toward(_lift_t[f], 1.0 if _lift_open[f] else 0.0, dt * 0.9)
		var e := smoothstep(0.0, 1.0, _lift_t[f])
		var g := $Lift.get_node("Floor%d" % f)
		(g.get_node("A") as Node3D).position.z = g.get_node("A").get_meta("z") + 0.53 * e
		(g.get_node("B") as Node3D).position.z = g.get_node("B").get_meta("z") - 0.53 * e
	_mob += dt * (0.12 if switches.GRAVITY else 0.7)
	var mob := $Mobile
	mob.rotation.y = _mob
	for i in mob.get_child_count():
		var c := mob.get_child(i) as Node3D
		c.rotation += Vector3(0.10, 0.17, 0.05) * dt * (1.0 + i * 0.2)
	if not _greeted and not Game.flag("met_lathe") and p.global_position.distance_to(lathe.global_position) < 4.2 and not Hud.talking() and lathe.present:
		_greeted = true
		lathe.speak()
	_pa -= dt
	if _pa <= 0.0 and not Hud.talking() and Game.flag("met_lathe"):
		_pa = randf_range(75, 130)
		var opts := ["pa_1", "pa_2", "pa_3", "pa_5", "pa_6" if Game.flag("placed_1") else "pa_4"].filter(func(x: String) -> bool: return x != _pa_last)
		_announce(opts.pick_random())
	_mix(false)
	_mirror(p, dt)


## The band thins out as you walk away from it; each thing you bring home adds a player.
func _mix(force: bool) -> void:
	var p := Game.player
	if p == null or _juke != 0:
		return
	var q := p.global_position
	var z := "lobby"
	if q.y < -1.5:
		z = "farm"
	elif q.y > 3.5 and q.z < -9.4:
		z = "room" if q.x < -1.4 else "corridor"
	elif q.x > 9.6:
		z = "wash" if q.z > 5.7 else "lounge"
	elif q.x < -3.9 and q.z < -10.6:
		z = "office"
	if z == _zone and not force:
		return
	_zone = z
	var clock := 0.8 if Game.flag("placed_1") else 0.0
	var L: Dictionary = {
		"lobby": {"pad": 1.0, "keys": 0.75, "bass": 0.7, "clockwork": clock},
		"lounge": {"pad": 0.7, "keys": 0.9, "bass": 0.95, "drums": 0.9, "melody": 0.85, "clockwork": clock * 0.6},
		"corridor": {"pad": 0.85, "clockwork": clock * 0.5}, "room": {"pad": 0.45}, "wash": {"pad": 0.4, "bass": 0.35, "drums": 0.2},
		"farm": {"pad": 0.30, "clockwork": clock * 0.4}, "office": {"pad": 0.6, "keys": 0.25}}[z]
	Audio.mix(L, 2.2)
	Audio.ambience("farm" if z == "farm" else "hotel", -7.0 if z == "farm" else -13.0)


## After Section One, something stands in the washroom mirror exactly where you should be. It will not turn round.
func _mirror(p: Player, dt: float) -> void:
	var inside := p.global_position.x > 11.2 and p.global_position.z > 5.6 and p.global_position.y < 2.0
	if not Game.flag("a1_done") or not switches.GUESTS:
		inside = false
	if inside and _self == null:
		_self = load("res://assets/models/understudy.glb").instantiate()
		add_child(_self)
		for m: MeshInstance3D in _self.find_children("*", "MeshInstance3D", true, false):
			m.layers = PlanarMirror.LAYER_REFLECTION_ONLY
			m.set_instance_shader_parameter("use_probes", 1.0)
		_self_skel = _self.find_children("*", "Skeleton3D", true, false)[0]
	if _self == null:
		return
	_self.visible = inside
	if not inside:
		return
	_self.global_position = p.get_global_transform_interpolated().origin
	_self.rotation.y = p.yaw            # facing the glass, as you are; so what you see is its back
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	_self_walk += v * dt * 2.6
	for b: Array in [["thigh_l", 1.0], ["thigh_r", -1.0], ["arm_l", -0.8], ["arm_r", 0.8]]:
		var i := _self_skel.find_bone(b[0])
		_self_skel.set_bone_pose_rotation(i, _self_skel.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, sin(_self_walk) * 0.42 * b[1] * clampf(v / 3.0, 0.0, 1.0)))
	if p.aim().z > 0.6:
		_self_seen += dt
		if _self_seen > 0.6 and not Game.flag("seen_mirror"):
			Game.set_flag("seen_mirror")
			Audio.play("mirror_sting", -2.0)


func save_state() -> Dictionary:
	return {"switches": switches}


func load_state(d: Dictionary) -> void:
	switches = d.switches
