extends RefCounted
signal done
func run(tree: SceneTree, args: Array) -> Signal:
	_go(tree, args)
	return done
func _go(tree: SceneTree, args: Array) -> void:
	var g: Node = tree.root.get_node("Game")
	for f in ["a1_arrived", "has_hand"]: g.flags[f] = true
	tree.change_scene_to_file(args[0])
	for i in 30: await tree.process_frame
	var p: Node3D = g.player
	print("player ", p, " at ", p.global_position if p else null, " cam ", tree.root.get_camera_3d(), " ", tree.root.get_camera_3d().global_transform if tree.root.get_camera_3d() else null)
	print("mask ", tree.root.get_camera_3d().cull_mask, " meshes ", tree.current_scene.find_children("*", "MeshInstance3D", true, false).size())
	done.emit()
