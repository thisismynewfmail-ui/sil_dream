@tool
class_name BakedLight
extends Node
## Hands the hotel's baked radiosity to the shaders: a lightmap array for the building, and an
## ambient cube volume (Half-Life 2's trick) for everything that moves.

const DIR := "res://assets/light/"

@export var lightmap: TextureLayered
var info := {}


func _enter_tree() -> void:
	apply()


func apply() -> void:
	if lightmap:
		RenderingServer.global_shader_parameter_set("sd_lightmaps", lightmap)
	if not FileAccess.file_exists(DIR + "probes.json"):
		return
	info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "probes.json"))
	var n: Array = info.size
	for d: Array in [["probe_p", "sd_probe_px"], ["probe_n", "sd_probe_nx"]]:
		var raw := FileAccess.get_file_as_bytes(DIR + d[0] + ".bin")
		var w := int(n[0])
		var h := int(n[1])
		var z := int(n[2]) * 3
		var row := w * h * 6
		var im: Array[Image] = []
		for i in z:
			im.append(Image.create_from_data(w, h, false, Image.FORMAT_RGBH, raw.slice(i * row, (i + 1) * row)))
		var t := ImageTexture3D.new()
		t.create(Image.FORMAT_RGBH, w, h, z, false, im)
		RenderingServer.global_shader_parameter_set(d[1], t)
		set_meta(d[1], t)
	var e: Array = info.extent
	RenderingServer.global_shader_parameter_set("sd_probe_min", Vector3(info.min[0], info.min[1], info.min[2]))
	RenderingServer.global_shader_parameter_set("sd_probe_inv", Vector3(1.0 / e[0], 1.0 / e[1], 1.0 / e[2]))
