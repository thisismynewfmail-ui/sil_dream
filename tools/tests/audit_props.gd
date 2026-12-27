extends "res://tools/tests/bot.gd"
## Does everything stay where it was put?   tools/test.sh res://tools/tests/audit_props.gd hub|area1
signal done
var code := 0


func run(t: SceneTree, args: Array) -> Signal:
	_audit(t, args)
	return done


func _audit(t: SceneTree, args: Array) -> void:
	setup(t)
	var hub: bool = args.is_empty() or args[0] == "hub"
	for f: String in ["arrived", "met_lathe"] if hub else ["a1_arrived", "a1_down", "a1_sun", "a1_glass"]:
		game.flags[f] = true
	game.scene_path = game.HUB if hub else game.AREA1
	var ps: PackedScene = load(game.scene_path)
	var ref := ps.instantiate()
	var home := {}
	for n in ref.find_children("*", "RigidBody3D", true, false):
		var x: Node3D = n
		var tr := Transform3D()
		while x and x != ref:
			tr = x.transform * tr
			x = x.get_parent() as Node3D
		home[str(ref.get_path_to(n))] = tr
	ref.free()
	tree.change_scene_to_packed(ps)
	for i in 60 * 5:
		await tree.physics_frame
	var bad := 0
	for k: String in home:
		var n := tree.current_scene.get_node_or_null(k) as RigidBody3D
		if n == null:
			print("   gone      ", k)
			bad += 1
			continue
		var d: float = n.global_position.distance_to((home[k] as Transform3D).origin)
		var a: float = (home[k] as Transform3D).basis.get_rotation_quaternion().angle_to(n.global_basis.get_rotation_quaternion())
		if d > 0.05 or a > 0.12 or (n as Prop).last_speed > 0.05:
			print("   moved     %-28s %.2f m  %3.0f deg  now %s turned %s at %.2f m/s" % [k, d, rad_to_deg(a), n.global_position.snapped(Vector3.ONE * 0.001), n.rotation_degrees.snapped(Vector3.ONE), n.linear_velocity.length()])
			bad += 1
	print("%d loose things, %d out of place after five seconds" % [home.size(), bad])
	done.emit()
