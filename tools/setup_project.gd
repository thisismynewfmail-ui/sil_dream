extends SceneTree
## Writes project settings. Run: godot --headless --path . -s tools/setup_project.gd

func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func mouse(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e

func joy(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e

func axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e

func action(n: String, ev: Array, dz := 0.2) -> void:
	ProjectSettings.set_setting("input/" + n, {"deadzone": dz, "events": ev})

func _initialize() -> void:
	var s := func(k: String, v: Variant) -> void: ProjectSettings.set_setting(k, v)
	s.call("application/config/name", "Silicone Dreams")
	s.call("application/config/description", "Silicon thinks. Silicone feels.")
	s.call("application/config/version", "0.1.0")
	s.call("application/run/main_scene", "res://scenes/main.tscn")
	s.call("application/config/icon", "res://assets/ui/icon.png")
	s.call("application/boot_splash/bg_color", Color(0, 0, 0))
	s.call("application/boot_splash/show_image", false)
	s.call("display/window/size/viewport_width", 1600)
	s.call("display/window/size/viewport_height", 900)
	s.call("display/window/stretch/mode", "canvas_items")
	s.call("display/window/stretch/aspect", "expand")
	s.call("physics/3d/physics_engine", "Jolt Physics")
	s.call("physics/common/physics_ticks_per_second", 60)
	s.call("physics/common/physics_interpolation", true)
	s.call("rendering/renderer/rendering_method", "forward_plus")
	s.call("rendering/lights_and_shadows/directional_shadow/size", 8192)
	s.call("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", 2)
	s.call("rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality", 2)
	s.call("rendering/anti_aliasing/quality/msaa_3d", 2)
	s.call("rendering/textures/default_filters/anisotropic_filtering_level", 4)
	s.call("rendering/reflections/reflection_atlas/reflection_size", 256)
	s.call("rendering/reflections/reflection_atlas/reflection_count", 24)
	s.call("rendering/environment/ssao/quality", 2)
	s.call("audio/buses/default_bus_layout", "res://assets/audio/bus_layout.tres")
	s.call("audio/general/3d_panning_strength", 0.7)
	var rl := ["World", "Dynamic", "MirrorSurface", "ReflectionOnly", "ViewModel", "Sky"]
	for i in rl.size():
		s.call("layer_names/3d_render/layer_%d" % (i + 1), rl[i])
	var pl := ["World", "Props", "Player", "Enemies", "Interact", "Understudy", "PlayerOnlyFloor", "Debris"]
	for i in pl.size():
		s.call("layer_names/3d_physics/layer_%d" % (i + 1), pl[i])

	action("move_forward", [key(KEY_W), axis(JOY_AXIS_LEFT_Y, -1)])
	action("move_back", [key(KEY_S), axis(JOY_AXIS_LEFT_Y, 1)])
	action("move_left", [key(KEY_A), axis(JOY_AXIS_LEFT_X, -1)])
	action("move_right", [key(KEY_D), axis(JOY_AXIS_LEFT_X, 1)])
	action("look_left", [axis(JOY_AXIS_RIGHT_X, -1)], 0.12)
	action("look_right", [axis(JOY_AXIS_RIGHT_X, 1)], 0.12)
	action("look_up", [axis(JOY_AXIS_RIGHT_Y, -1)], 0.12)
	action("look_down", [axis(JOY_AXIS_RIGHT_Y, 1)], 0.12)
	action("jump", [key(KEY_SPACE), joy(JOY_BUTTON_A)])
	action("sprint", [key(KEY_SHIFT), joy(JOY_BUTTON_LEFT_STICK)])
	action("crouch", [key(KEY_CTRL), key(KEY_C), joy(JOY_BUTTON_B)])
	action("use", [key(KEY_E), joy(JOY_BUTTON_X)])
	action("fire", [mouse(MOUSE_BUTTON_LEFT), axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	action("alt_fire", [mouse(MOUSE_BUTTON_RIGHT), axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	action("reload", [key(KEY_R), joy(JOY_BUTTON_Y)])
	action("rotate_held", [key(KEY_R), joy(JOY_BUTTON_Y)])
	action("torch", [key(KEY_F), joy(JOY_BUTTON_DPAD_UP)])
	action("zoom", [key(KEY_Z), mouse(MOUSE_BUTTON_MIDDLE)])
	action("lean_left", [key(KEY_Q)])
	action("lean_right", [key(KEY_T)])
	action("weapon_next", [mouse(MOUSE_BUTTON_WHEEL_DOWN), joy(JOY_BUTTON_RIGHT_SHOULDER)])
	action("weapon_prev", [mouse(MOUSE_BUTTON_WHEEL_UP), joy(JOY_BUTTON_LEFT_SHOULDER)])
	for i in range(1, 6):
		action("weapon_%d" % i, [key((KEY_0 + i) as Key)])
	action("journal", [key(KEY_TAB), key(KEY_J), joy(JOY_BUTTON_BACK)])
	action("pause", [key(KEY_ESCAPE), joy(JOY_BUTTON_START)])
	action("quick_save", [key(KEY_F5)])
	action("quick_load", [key(KEY_F9)])

	var g := func(n: String, t: String, v: Variant) -> void: ProjectSettings.set_setting("shader_globals/" + n, {"type": t, "value": v})
	g.call("sd_sun_dir", "vec3", Vector3(0.944, -0.199, -0.263))
	g.call("sd_time", "float", 0.0)
	g.call("sd_textures", "float", 1.0)
	g.call("sd_smooth", "float", 1.0)
	g.call("sd_radiosity", "float", 1.0)
	g.call("sd_probe_min", "vec3", Vector3.ZERO)
	g.call("sd_probe_inv", "vec3", Vector3.ZERO)
	for k: String in ["", "_b", "_c"]:
		g.call("sd_mirror_plane" + k, "vec4", Vector4(0, 1, 0, -1e6))
	g.call("sd_lightmaps", "sampler2DArray", "")
	g.call("sd_probe_px", "sampler3D", "")
	g.call("sd_probe_nx", "sampler3D", "")
	g.call("sd_ambient", "color", Color(0.05, 0.055, 0.075))

	for a: Array in [["Settings", "core/settings"], ["Audio", "core/audio_director"], ["Clock", "core/dream_clock"], ["Curtain", "core/curtain"], ["Game", "core/game"], ["Fx", "core/fx"], ["Hud", "ui/hud"]]:
		ProjectSettings.set_setting("autoload/" + a[0], "*res://scripts/%s.gd" % a[1])
	_buses()

	ProjectSettings.set_setting("importer_defaults/scene", {
		"import_script/path": "res://tools/post_import.gd",
		"meshes/generate_lods": true,
		"meshes/create_shadow_meshes": true,
		"meshes/light_baking": 0,
		"animation/import": true,
	})
	ProjectSettings.set_setting("importer_defaults/texture", {
		"compress/mode": 2,
		"compress/high_quality": false,
		"mipmaps/generate": true,
		"detect_3d/compress_to": 0,
	})
	print("save: ", ProjectSettings.save())
	quit()


func _buses() -> void:
	while AudioServer.bus_count > 1:
		AudioServer.remove_bus(1)
	for n: String in ["Music", "SFX", "Ambience", "Voice", "UI"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var r := AudioEffectReverb.new()
	r.room_size = 0.62
	r.damping = 0.45
	r.wet = 0.14
	r.dry = 1.0
	r.hipass = 0.12
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), r)
	var v := AudioEffectReverb.new()
	v.room_size = 0.45
	v.wet = 0.09
	v.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Voice"), v)
	while AudioServer.get_bus_effect_count(0) > 0:
		AudioServer.remove_bus_effect(0, 0)
	var l := AudioEffectHardLimiter.new()      # catches the very top and adds nothing; the older Limiter turns everything up
	l.ceiling_db = -0.6
	l.pre_gain_db = 0.0
	l.release = 0.12
	AudioServer.add_bus_effect(0, l)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/audio"))
	ResourceSaver.save(AudioServer.generate_bus_layout(), "res://assets/audio/bus_layout.tres")
