@tool
extends EditorScenePostImport
## Swaps every material imported from Blender for the project material of the same name.

const DIR := "res://assets/materials/"

func _post_import(scene: Node) -> Object:
	_walk(scene)
	return scene

func _walk(n: Node) -> void:
	if n is MeshInstance3D or n is ImporterMeshInstance3D:
		var mesh: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else null
		if mesh:
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i)
				if m and m.resource_name != "":
					var p := DIR + m.resource_name + ".tres"
					if ResourceLoader.exists(p):
						mesh.surface_set_material(i, load(p))
					else:
						push_warning("%s: no project material '%s'" % [get_source_file(), m.resource_name])
	for c in n.get_children():
		_walk(c)
