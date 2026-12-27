extends RefCounted
func run(_t: SceneTree, args: Array) -> int:
	for a: String in args:
		var s := load(a) as GDScript
		print(a, " ", s != null and s.can_instantiate())
	return 0
