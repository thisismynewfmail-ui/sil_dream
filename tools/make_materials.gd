extends SceneTree
## Builds the material library in assets/materials.  godot --headless --path . -s tools/make_materials.gd

const T := "res://assets/textures/"
const S := "res://assets/shaders/"
const OUT := "res://assets/materials/"
var made := 0

func tex(n: String) -> Texture2D:
	for e: String in [".jpg", ".png"]:
		if ResourceLoader.exists(T + n + e):
			return load(T + n + e)
	push_error("missing texture " + n)
	return null

func shader(n: String, sh: String, p: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load(S + sh + ".gdshader")
	for k: String in p:
		var v: Variant = p[k]
		if v is String:
			v = tex(v)
		m.set_shader_parameter(k, v)
	m.resource_name = n
	if ResourceSaver.save(m, OUT + n + ".tres") == OK:
		made += 1

## Everyday surface. o: color, tex, normal, ns, rough, metal, uv, mode, wear, env, coat, em, em_e, em_tex, spec, rim, double
func surf(n: String, o: Dictionary) -> void:
	var p := {}
	if o.has("color"): p["albedo"] = o.color
	if o.has("tex"): p["albedo_tex"] = o.tex
	if o.has("normal"):
		p["normal_tex"] = o.normal
		p["normal_strength"] = o.get("ns", 1.0)
	p["roughness"] = o.get("rough", 0.5)
	p["metallic"] = o.get("metal", 0.0)
	p["specular"] = o.get("spec", 0.5)
	if o.has("uv"): p["uv_scale"] = Vector2.ONE * float(o.uv) if not o.uv is Vector2 else o.uv
	if o.has("mode"): p["uv_mode"] = o.mode
	if o.has("wear"):
		p["wear"] = o.wear
		p["polish_tex"] = "polish"
	if o.has("env"):
		p["env_tex"] = o.get("env_tex", "metal_env")
		p["env_strength"] = o.env
		p["clearcoat_amount"] = o.get("coat", 0.0)
	if o.has("em"):
		p["emission"] = o.em
		p["emission_energy"] = o.get("em_e", 1.0)
	if o.has("em_tex"): p["emission_tex"] = o.em_tex
	if o.has("rim"): p["rim"] = o.rim
	shader(n, "sd_surface_double" if o.get("double", false) else "sd_surface", p)

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var C := func(r: int, g: int, b: int, a := 255) -> Color: return Color8(r, g, b, a)
	var chk := {"grey_tex": "marble_grey", "rust_tex": "marble_rust", "polish_tex": "polish"}
	shader("checker", "sd_checker", chk)
	for k: String in ["grey", "rust"]:
		surf("block_" + k, {tex = "marble_" + k, uv = 0.42, mode = 2, rough = 0.16, wear = 0.4, env = 0.35, coat = 0.9})
	shader("shadowfloor", "sd_shadowfloor", chk)
	# --- stone
	surf("granite_cream", {color = C.call(226, 216, 214), tex = "granite_cream", normal = "granite_cream_n", ns = 0.35, rough = 0.34, wear = 0.35, env = 0.5, coat = 0.7})
	surf("granite_cream_raw", {tex = "granite_cream", normal = "granite_cream_n", ns = 1.6, rough = 0.92, color = C.call(205, 190, 180)})
	surf("granite_rose", {color = C.call(180, 174, 176), uv = 1.3, tex = "granite_rose", normal = "granite_rose_n", ns = 0.30, rough = 0.46, spec = 0.30, wear = 0.30, env = 0.35, coat = 0.6})
	surf("granite_rose_raw", {tex = "granite_rose", normal = "granite_rose_n", ns = 1.6, rough = 0.92})
	surf("marble_dial", {tex = "marble_grey", rough = 0.30, uv = 0.42, wear = 0.4, env = 0.35, coat = 0.8})
	# --- metal
	surf("gold", {color = C.call(248, 226, 98), metal = 0.80, rough = 0.21, wear = 0.30, env = 1.0})
	surf("brass", {color = C.call(196, 146, 78), metal = 1.0, rough = 0.30, wear = 0.5, env = 0.9})
	surf("chrome", {color = C.call(222, 224, 232), metal = 1.0, rough = 0.06, wear = 0.15, env = 1.0})
	surf("iron", {color = C.call(24, 23, 26), metal = 0.6, rough = 0.42, wear = 0.4, env = 0.5})
	surf("steel_blue", {color = C.call(38, 46, 84), metal = 0.9, rough = 0.25, wear = 0.2, env = 1.1})
	surf("gilt", {color = C.call(214, 176, 72), metal = 0.55, rough = 0.36, wear = 0.5, env = 0.55})
	# --- wood, lacquer, cloth
	surf("oak_gold", {color = C.call(248, 208, 184), tex = "oak_gold", normal = "oak_gold_n", ns = 0.5, rough = 0.36, uv = 0.9, wear = 0.3, env = 0.35, coat = 0.8})
	surf("walnut", {tex = "walnut", normal = "walnut_n", ns = 0.5, rough = 0.38, uv = 1.1, wear = 0.3, env = 0.35, coat = 0.8})
	surf("red_lacquer", {color = C.call(176, 26, 24), rough = 0.25, env = 0.5, coat = 1.0})
	surf("velvet_dark", {color = C.call(30, 18, 22), rough = 1.0, spec = 0.1, rim = 0.8, double = true})
	surf("dial_grandfather", {color = Color(0.60, 0.60, 0.60), tex = "dial_grandfather", rough = 0.18, env = 0.30, coat = 1.0})
	surf("dial_tock", {color = Color(0.72, 0.72, 0.72), tex = "dial_tock", rough = 0.16, env = 0.30, coat = 1.0})
	surf("sand", {tex = "sand", normal = "sand_n", ns = 0.8, rough = 0.96, uv = 0.8, mode = 1, spec = 0.2})
	shader("sand_flow", "sd_sand", {"sand_tex": "sand", "sand_n": "sand_n"})
	shader("sand_stream", "sd_sandstream", {"sand_tex": "sand"})
	shader("glass_clear", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.8, 0.94, 0.95, 0.03), "env_strength": 0.7, "edge": 0.5})
	shader("understudy_skin", "sd_understudy", {})
	shader("glass_hourglass", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.62, 0.84, 0.88, 0.07), "edge": 1.1, "env_strength": 1.1})
	# --- tools, creatures, items
	surf("gold_old", {color = C.call(206, 164, 72), metal = 0.85, rough = 0.36, wear = 0.8, env = 0.85})
	surf("copper", {color = C.call(214, 122, 82), metal = 1.0, rough = 0.28, env = 0.9})
	surf("gunmetal", {color = C.call(66, 70, 80), metal = 0.9, rough = 0.34, wear = 0.5, env = 0.8})
	surf("teal_metal", {color = C.call(28, 128, 122), metal = 0.35, rough = 0.32, wear = 0.4, env = 0.55, coat = 0.9})
	surf("rubber", {color = C.call(30, 30, 34), rough = 0.82, spec = 0.3})
	surf("beige", {color = C.call(214, 205, 180), rough = 0.46, wear = 0.5, env = 0.12, coat = 0.6})
	surf("beige_dark", {color = C.call(170, 160, 138), rough = 0.50, wear = 0.5, env = 0.10, coat = 0.6})
	surf("silicone_hand", {color = C.call(236, 188, 174), rough = 0.30, spec = 0.5, rim = 0.38, env = 0.22, coat = 0.8})
	surf("silicone_pale", {color = C.call(232, 206, 198), rough = 0.22, rim = 0.50, env = 0.50, coat = 1.0})
	surf("eye_red", {color = C.call(90, 6, 6), rough = 0.08, env = 0.6, coat = 1.0, em = C.call(255, 40, 24), em_e = 1.6})
	surf("glow_ray", {color = C.call(20, 60, 70), rough = 0.4, em = C.call(110, 240, 255), em_e = 1.7})
	surf("glow_tri", {color = C.call(20, 90, 76), rough = 0.3, em = C.call(70, 255, 205), em_e = 0.55})
	surf("glow_warm", {color = C.call(90, 70, 30), rough = 0.4, em = C.call(255, 214, 130), em_e = 1.8})
	surf("red_glow", {color = C.call(190, 16, 14), rough = 0.2, em = C.call(255, 30, 20), em_e = 1.2, env = 0.4, coat = 1.0})
	surf("lamp", {color = C.call(255, 255, 255), rough = 0.2, em = C.call(255, 255, 255), em_e = 1.3})
	surf("axis_x", {color = C.call(226, 44, 40), rough = 0.30, em = C.call(226, 44, 40), em_e = 0.55, env = 0.3, coat = 1.0})
	surf("axis_y", {color = C.call(64, 196, 60), rough = 0.30, em = C.call(64, 196, 60), em_e = 0.50, env = 0.3, coat = 1.0})
	surf("axis_z", {color = C.call(48, 100, 240), rough = 0.30, em = C.call(48, 100, 240), em_e = 0.65, env = 0.3, coat = 1.0})
	surf("axis_w", {color = C.call(244, 236, 200), rough = 0.30, em = C.call(244, 226, 170), em_e = 0.5})
	surf("screen_green", {color = C.call(8, 26, 16), rough = 0.1, em = C.call(70, 255, 140), em_e = 0.6, env = 0.3, coat = 1.0})
	for k: Array in [["red", 208, 44, 38], ["yellow", 240, 196, 44], ["blue", 44, 88, 210], ["green", 48, 168, 84]]:
		surf("prim_" + k[0], {color = C.call(k[1], k[2], k[3]), rough = 0.22, env = 0.35, coat = 1.0})
	surf("cream_smooth", {color = C.call(250, 240, 222), rough = 0.35, rim = 0.3})
	surf("label_antialias", {tex = "label_antialias", rough = 0.7}) if ResourceLoader.exists(T + "label_antialias.jpg") else surf("label_antialias", {color = C.call(120, 200, 196), rough = 0.7})
	surf("door_cream", {color = C.call(238, 226, 200), rough = 0.42, wear = 0.3, env = 0.12, coat = 0.8})
	surf("door_teal", {color = C.call(34, 104, 104), rough = 0.36, wear = 0.35, env = 0.18, coat = 0.9})
	surf("sign_box", {color = C.call(24, 26, 28), rough = 0.4})
	surf("sign_red", {color = C.call(120, 10, 8), em = C.call(255, 46, 30), em_e = 3.0})
	shader("glass_cream", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.9, 0.95, 0.95, 0.10), "env_strength": 0.7})
	shader("glass_lens", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.4, 0.8, 1.0, 0.30), "env_strength": 1.6})
	shader("glass_prism", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.80, 0.95, 1.0, 0.16), "env_strength": 2.0, "edge": 1.6})
	shader("earth", "sd_earth", {"day_tex": "earth_day", "mask_tex": "earth_masks", "grade": Color(0.74, 0.85, 0.98)})
	shader("atmosphere", "sd_atmosphere", {})
	if ResourceLoader.exists("res://tools/make_materials_hub.gd"):
		load("res://tools/make_materials_hub.gd").new().build(self)
	print("materials: ", made)
	quit()
