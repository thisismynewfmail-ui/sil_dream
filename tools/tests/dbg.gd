extends "res://tools/tests/bot.gd"
signal done(c: int)
func run(t: SceneTree, _a: Array) -> Signal:
	_go(t); return done
func _go(t: SceneTree) -> void:
	setup(t)
	game.flags["has_hand"] = true; game.flags["a1_arrived"] = true
	tree.change_scene_to_file("res://scenes/level1/area1.tscn")
	await tick(20)
	var L: Node = tree.current_scene
	for n in tree.get_nodes_in_group("props"):
		if n.name.begins_with("EggTimer"):
			p().teleport(n.global_position + Vector3(1.3, 0.02, 0.4)); await tick(10)
			face(n.global_position); await tick(5)
			var q := PhysicsRayQueryParameters3D.create(p().eye_position(), p().eye_position() + p().aim() * 2.8, 0b11011)
			q.collide_with_areas = true
			var h := p().get_world_3d().direct_space_state.intersect_ray(q)
			print(n.name, n.global_position, " focus ", p().focus, " text '", p().focus_text, "' hit ", h.get("collider"), " mass ", n.mass, " layer ", n.collision_layer, " lift ", n.liftable, " frozen ", n.freeze, " d ", p().eye_position().distance_to(n.global_position))
	done.emit(0)
