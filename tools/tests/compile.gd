extends SceneTree
## Loads every script and shader in the project and reports anything that does not compile.
func _initialize() -> void:
	await process_frame
	var bad := 0
	var n := 0
	for dir: String in ["res://scripts", "res://assets/shaders"]:
		var stack := [dir]
		while not stack.is_empty():
			var d: String = stack.pop_back()
			for f in DirAccess.get_files_at(d):
				if f.ends_with(".gd") or f.ends_with(".gdshader"):
					n += 1
					var r: Resource = load(d + "/" + f)
					if r == null or (r is GDScript and not (r as GDScript).can_instantiate()):
						bad += 1
						print("FAILED ", d, "/", f)
			for s in DirAccess.get_directories_at(d):
				stack.append(d + "/" + s)
	print("compiled ", n - bad, "/", n)
	quit(1 if bad else 0)
