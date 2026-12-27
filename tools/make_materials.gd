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
	shader("checker_cube", "sd_checker_object", chk) if ResourceLoader.exists(S + "sd_checker_object.gdshader") else null
	shader("shadowfloor", "sd_shadowfloor", chk)
	# --- stone
	surf("granite_cream", {tex = "granite_cream", normal = "granite_cream_n", ns = 0.35, rough = 0.34, wear = 0.35, env = 0.5, coat = 0.7})
	surf("granite_cream_raw", {tex = "granite_cream", normal = "granite_cream_n", ns = 1.6, rough = 0.92, color = C.call(205, 190, 180)})
	surf("granite_rose", {tex = "granite_rose", normal = "granite_rose_n", ns = 0.30, rough = 0.30, wear = 0.30, env = 0.5, coat = 0.8})
	surf("granite_rose_raw", {tex = "granite_rose", normal = "granite_rose_n", ns = 1.6, rough = 0.92})
	surf("marble_dial", {tex = "marble_grey", rough = 0.30, uv = 0.42, wear = 0.4, env = 0.35, coat = 0.8})
	# --- metal
	surf("gold", {color = C.call(240, 212, 78), metal = 0.80, rough = 0.24, wear = 0.30, env = 1.0})
	surf("brass", {color = C.call(196, 146, 78), metal = 1.0, rough = 0.30, wear = 0.5, env = 0.9})
	surf("chrome", {color = C.call(222, 224, 232), metal = 1.0, rough = 0.06, wear = 0.15, env = 1.0})
	surf("iron", {color = C.call(24, 23, 26), metal = 0.6, rough = 0.42, wear = 0.4, env = 0.5})
	surf("steel_blue", {color = C.call(38, 46, 84), metal = 0.9, rough = 0.25, wear = 0.2, env = 1.1})
	surf("gilt", {color = C.call(214, 176, 72), metal = 0.55, rough = 0.36, wear = 0.5, env = 0.55})
	# --- wood, lacquer, cloth
	surf("oak_gold", {tex = "oak_gold", normal = "oak_gold_n", ns = 0.5, rough = 0.36, uv = 0.9, wear = 0.3, env = 0.35, coat = 0.8})
	surf("walnut", {tex = "walnut", normal = "walnut_n", ns = 0.5, rough = 0.38, uv = 1.1, wear = 0.3, env = 0.35, coat = 0.8})
	surf("red_lacquer", {color = C.call(176, 26, 24), rough = 0.25, env = 0.5, coat = 1.0})
	surf("velvet_dark", {color = C.call(30, 18, 22), rough = 1.0, spec = 0.1, rim = 0.8, double = true})
	surf("dial_grandfather", {tex = "dial_grandfather", rough = 0.18, env = 0.30, coat = 1.0})
	surf("dial_tock", {tex = "dial_tock", rough = 0.16, env = 0.30, coat = 1.0})
	surf("sand", {tex = "sand", normal = "sand_n", ns = 0.8, rough = 0.96, uv = 0.8, mode = 1, spec = 0.2})
	shader("sand_flow", "sd_sand", {"sand_tex": "sand", "sand_n": "sand_n"})
	shader("sand_stream", "sd_sandstream", {"sand_tex": "sand"})
	shader("glass_clear", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.8, 0.94, 0.95, 0.03), "env_strength": 0.45, "edge": 0.3})
	shader("glass_hourglass", "sd_glass", {"env_tex": "metal_env", "tint_color": Color(0.72, 0.90, 0.92, 0.07), "edge": 0.9})
	shader("earth", "sd_earth", {"day_tex": "earth_day", "mask_tex": "earth_masks"})
	shader("atmosphere", "sd_atmosphere", {})
	if ResourceLoader.exists("res://tools/make_materials_hub.gd"):
		load("res://tools/make_materials_hub.gd").new().build(self)
	print("materials: ", made)
	quit()
