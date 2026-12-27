extends RefCounted
## Real-scene screenshots.  tools/shoot.sh tools/run.gd - -- res://tools/shots/shot.gd shots.json
## shots.json: {scene, flags, stats, setup, shots: [{out, pos, yaw, pitch, look, fov, hud, wait, eval}]}

func run(tree: SceneTree, args: Array) -> Signal:
	_go(tree, args)
	return done

signal done

func _go(tree: SceneTree, args: Array) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var game: Node = tree.root.get_node("Game")
	var hud: CanvasLayer = tree.root.get_node("Hud")
	for f: String in j.get("flags", []):
		game.flags[f] = true
	for k: String in j.get("stats", {}):
		game.stats[k] = j.stats[k]
	for i: String in j.get("items", []):
		game.items[i] = 1
	game.scene_path = j.scene
	tree.change_scene_to_file(j.scene)
	for i in 6:
		await tree.process_frame
	await tree.physics_frame
	var player: Node3D = game.player
	for s: Dictionary in j.shots:
		player = game.player
		if s.has("eval"):
			var e := Expression.new()
			var err := e.parse(s.eval, ["scene", "player", "game", "tree", "clock", "fx"])
			if err != OK:
				print("eval parse: ", e.get_error_text())
			else:
				e.execute([tree.current_scene, player, game, tree, tree.root.get_node("Clock"), tree.root.get_node("Fx")])
				if e.has_execute_failed():
					print("eval: ", e.get_error_text())
		if s.has("pos") and player:
			player.locked = not s.get("free", false)
			player.can_fall_out = false
			player.set_physics_process(s.get("physics", false))
			var p := Vector3(s.pos[0], s.pos[1], s.pos[2])
			player.teleport(p - Vector3(0, 1.65, 0), deg_to_rad(s.get("yaw", 0.0)), deg_to_rad(s.get("pitch", 0.0)))
			if s.has("look"):
				var d := (Vector3(s.look[0], s.look[1], s.look[2]) - p).normalized()
				player.yaw = atan2(-d.x, -d.z)
				player.pitch = asin(d.y)
			if s.has("fov"):
				tree.root.get_node("Settings").v.fov = s.fov
				player._fov = s.fov
		hud.visible = s.get("hud", false)
		if player:
			player.rig.visible = s.get("hud", false)
		if s.has("seconds"):
			var t0 := 0.0
			while t0 < s.seconds:
				await tree.process_frame
				t0 += tree.root.get_process_delta_time()
		for i in int(s.get("wait", 4)):
			await tree.process_frame
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png(s.out)
		print("shot ", s.out)
		if j.get("info", false):
			var R := RenderingServer
			print("   %d draw calls, %.2f M triangles, %d objects, %.0f MB textures, %.0f MB buffers" % [R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, R.get_rendering_info(R.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, R.get_rendering_info(R.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0])
	done.emit()
