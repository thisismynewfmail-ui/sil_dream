extends SceneTree
## Launcher: waits for autoloads, then runs a tool script.
##   godot --headless --path . -s tools/run.gd -- res://tools/scenes/build_area1.gd [args]
func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sc := load(a[0]) as GDScript
	if sc == null or not sc.can_instantiate():
		printerr("cannot run ", a[0])
		quit(2)
		return
	var o: Object = sc.new()
	var r: Variant = o.run(self, a.slice(1))
	if r is Signal:
		await r
		if "code" in o:
			r = o.code
	quit(int(r) if r is int else 0)
