@tool
class_name Building
extends Node3D
## The hotel itself. Each lightmap group is one mesh; collision is cut from the same triangles,
## one body per kind of surface, so a step on carpet sounds like carpet.

const SURF := {
	"ht_terrazzo": "marble", "ht_terrazzo_teal": "marble", "brass_floor": "metal", "marble_bar": "marble", "ht_pool": "marble",
	"ht_carpet": "carpet", "ht_carpet_lounge": "carpet", "ht_carpet_plain": "carpet", "ht_velvet_mustard": "cloth", "ht_velvet_coral": "cloth", "velvet_dark": "cloth",
	"walnut": "wood", "ht_boxwhite": "wood", "ht_tile": "tile", "ht_tilefloor": "tile", "ht_porcelain": "enamel",
	"brass": "metal", "gold": "metal", "iron": "metal", "chrome": "metal", "chrome_dull": "metal", "copper": "metal", "ht_duct": "duct",
	"ht_concrete": "concrete", "ht_machine_green": "concrete", "glass_clear": "glass"}

@export var scene: PackedScene


func _ready() -> void:
	for c in get_children():
		if c.has_meta("built"):
			c.free()
	if scene == null:
		return
	var s := scene.instantiate()
	s.set_meta("built", true)
	add_child(s)
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var g := str(m.name)
		m.layers = 1
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if g.trim_prefix("hotel_").is_valid_int():
			m.set_instance_shader_parameter("lm_layer", g.trim_prefix("hotel_").to_int())
		if not Engine.is_editor_hint():
			_collide(m)


func _collide(m: MeshInstance3D) -> void:
	var by := {}
	for i in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i)
		var k: String = SURF.get(mat.resource_name if mat else "", "plaster")
		var arr := m.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var f: PackedVector3Array = by.get(k, PackedVector3Array())
		var at := f.size()
		f.resize(at + idx.size())
		for j in idx.size():
			f[at + j] = v[idx[j]]
		by[k] = f
	for k: String in by:
		var b := StaticBody3D.new()
		b.name = "%s_%s" % [m.name, k]
		b.set_meta("surf", k)
		b.set_meta("shiny", k in ["metal", "enamel", "glass"])
		var c := CollisionShape3D.new()
		var s := ConcavePolygonShape3D.new()
		s.set_faces(by[k])
		s.backface_collision = k == "glass"          # a pane has two sides
		c.shape = s
		b.add_child(c)
		m.add_child(b)
