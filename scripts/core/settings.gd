extends Node
## Player options, saved to user://settings.cfg and applied live.

signal changed

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"sensitivity": 0.22, "invert_y": false, "fov": 80.0, "head_bob": 1.0, "subtitles": true, "hints": true,
	"master": 0.9, "music": 0.8, "sfx": 0.9, "voice": 1.0,
	"fullscreen": true, "vsync": true, "mirror": 0.8, "shadows": 2, "msaa": 2, "ssao": true, "render_scale": 1.0,
	"difficulty": 1,
}
var v: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k: String in DEFAULTS:
			v[k] = c.get_value("options", k, DEFAULTS[k])
	apply()


func put(k: String, value: Variant) -> void:
	v[k] = value
	apply()
	save()


func save() -> void:
	var c := ConfigFile.new()
	for k: String in v:
		c.set_value("options", k, v[k])
	c.save(PATH)


func apply() -> void:
	for pair: Array in [["Master", "master", 0.0], ["Music", "music", -3.0], ["SFX", "sfx", -8.0], ["Ambience", "sfx", -4.0], ["Voice", "voice", -1.5], ["UI", "sfx", -7.0]]:      # bus, slider, place in the mix
		var i := AudioServer.get_bus_index(pair[0])
		if i >= 0:
			var g: float = v[pair[1]]
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(g, 0.0001)) + float(pair[2]))
	if DisplayServer.get_name() != "headless" and not OS.has_environment("SHOT"):
		var full: bool = v.fullscreen
		var mode := DisplayServer.window_get_mode()
		if full and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not full and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport()
	if vp:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][clampi(v.msaa, 0, 3)]
		vp.scaling_3d_scale = v.render_scale
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][clampi(v.shadows, 0, 2)], true)
	changed.emit()
