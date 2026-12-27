extends "res://tools/tests/bot.gd"
## The whole of Section One, start to finish, by the critical path.
signal done(code: int)
var code := 0

func run(t: SceneTree, args: Array) -> Signal:
	_go(t, args)
	return done


func _go(t: SceneTree, args: Array) -> void:
	setup(t)
	var peaceful := "quiet" in args
	game.flags["has_hand"] = true
	tree.change_scene_to_file("res://scenes/level1/area1.tscn")
	await tick(10)
	var L: Node = tree.current_scene
	check(p() != null and clock.stage == 0, "arrives in a stopped picture")
	await until(func() -> bool: return game.flag("a1_arrived") and not p().locked, 10)
	await wait(4.0)
	say("down the blocks")
	var steps: Node = L.get_node("Steps")
	for s: Node3D in steps.get_children():
		await go(s.global_position, 0.35, 4, false)
	check(await go(Vector3(-6.5, 0, -2.5), 0.5, 6), "steps down onto the west walk")
	check(await until(func() -> bool: return game.flag("a1_down"), 2), "the floor notices")
	check(await go(Vector3(-6.5, 0, -5.0), 0.4, 6) and "raytracer" in game.stats.weapons, "takes the Raytracer")
	var frozen := true
	for e in tree.get_nodes_in_group("enemies"):
		if e is Tock and e._move_t < 1.0:
			frozen = false
	check(frozen, "nothing moves while time is stopped")

	say("the statue trick")
	var victim: Tock = L.get_node("Enemies/TockWalk")
	await go(victim.global_position + Vector3(4.5, 0, 0.8), 0.5, 10)
	await until(func() -> bool: return p().rig.current and p().rig.current.id == "raytracer" and p().rig._raise > 0.95, 3)
	for i in 4:
		face(victim.global_position + Vector3(0, 1.3, 0))
		await tick(2)
		p().rig.current.primary(true)
		await tick(16)
	check(is_instance_valid(victim) and not victim.dead and victim.pending >= victim.hp, "damage to a statue is owed, not paid (%.0f)" % victim.pending)

	say("a thing let go of in stopped time stays there")
	var prop: Prop = null
	for n in tree.get_nodes_in_group("props"):
		if n.name.begins_with("EggTimer"):
			prop = n
			break
	await go(prop.global_position + Vector3(1.3, 0, 0.4), 0.4, 14)
	await use_at(prop.global_position)
	check(p().hands.held == prop, "picks up the egg timer")
	p().pitch = 0.3
	await tick(30)
	p().hands.drop()
	await tick(20)
	var y := prop.global_position.y
	await tick(60)
	check(prop.freeze and y > 1.0 and absf(prop.global_position.y - y) < 0.01, "it hangs in the air at %.2f m" % y)

	say("the Grandfather")
	await path([Vector3(-1.5, 0, -2.6), Vector3(2.8, 0, -3.1)])
	check(await use_at(L.old_man.look_point() - Vector3(0, 1.4, 0)) and hud.talking(), "speaks to the clock")
	await converse(["Who are you", "How do I leave", "Goodbye"])
	check(game.flag("a1_met") and not p().locked, "conversation ends and lets go")

	say("the sundial")
	await path([Vector3(2.0, 0, 1.0), Vector3(3.4, 0, 2.2), Vector3(4.5, 0.45, 5.2)], 0.4, 8)
	check("gizmo" in game.stats.weapons, "steps up onto the dial and takes the Gizmo")
	await go(Vector3(1.4, 0, 3.0), 0.4, 6)
	check(await gizmo_drag(Vector3(3.4, 0.4, 4.0), Vector2(-9, 0), func() -> bool: return L.dial._target <= -58.0), "turns the sun to nine o'clock")
	await wait(1.5)
	check(L.dial.hour_name() == "IX", "the dial settles on IX (%s)" % L.dial.hour_name())
	check(game.flag("a1_sun") and clock.stage == 1, "time starts")
	var ref: WeakRef = weakref(victim)
	var dead := await until(func() -> bool: return ref.get_ref() == null or ref.get_ref().dead, 5)
	check(dead, "the statue's debt is paid on the first tick")
	check(not is_instance_valid(prop) or prop.global_position.y < 0.5, "and the egg timer falls")

	say("west, along the great Hand's shadow")
	await path([Vector3(-1, 0, -2), Vector3(-12, 0, -4.0)], 0.6, 14)
	var ft := await fight(15.0, 60)
	say("cleared the walk in %.0f s, %d rays left" % [ft, game.stats.rays + game.stats.rays_mag])
	game.stats.rays = 60
	await path([Vector3(-26, 0, -6.2)], 0.6, 14)
	ft = await fight(16.0, 90)
	say("cleared the court in %.0f s" % ft)
	var hand := Vector3(-34, 0, -5)
	var dir := Vector3(sin(deg_to_rad(-60)), 0, -cos(deg_to_rad(-60)))
	await path([Vector3(-31.0, 0, -10.6), Vector3(-36.0, 0, -9.0), hand + dir * 6.5], 0.5, 10)
	shadow_steps = 0
	check(await go(hand + dir * 27.5, 0.6, 16), "walks a shadow to nine o'clock")
	check(shadow_steps > 60, "with nothing under it but the shadow (%d frames)" % shadow_steps)
	await fight(9.0, 40)
	await go(hand + dir * 30.2, 0.35, 5)
	check(game.has("winding_key"), "takes the Winding Key")
	check(await path([hand + dir * 27, hand + dir * 6.8, Vector3(-36, 0, -9.5), Vector3(-31.0, 0, -10.6), Vector3(-26, 0, -6), Vector3(-1, 0, -6.6)], 0.6, 20), "and gets back")

	say("the hourglass")
	await path([Vector3(1.6, 0, -8.6), Vector3(1.8, 0, -13.0)], 0.5, 14)
	check(await gizmo_drag(Vector3(4.6, 2.0, -14.4), Vector2(9, 0), func() -> bool: return L.glass.turning, 5), "turns the glass over")
	await until(func() -> bool: return L.glass.left > 0, 3)
	check(clock.stage == 2, "time quickens")
	await path([Vector3(1.8, 0, -17.6)], 0.5, 6)
	await wait(5.0)
	var ups := 0
	for q in L.unfall.pieces:
		if q.t >= 1.0:
			ups += 1
	check(ups == L.unfall.pieces.size(), "the north arcade un-falls (%d of %d pieces)" % [ups, L.unfall.pieces.size()])
	check(await path([Vector3(5, 0, -30), Vector3(5, 0, -44), Vector3(5, 0, -57.5)], 0.6, 12), "crosses it")
	await go(Vector3(5, 0, -61.5), 0.4, 6)
	check(game.has("pendulum"), "takes the Pendulum")
	say("look up")
	p().rig.select("gizmo")
	await until(func() -> bool: return p().rig.current and p().rig.current.id == "gizmo" and p().rig._raise > 0.95, 3)
	await go(Vector3(5, 0, -56.9), 0.4, 5)
	await tick(20)
	face(Vector3(5, 9.85, -59.5))
	await tick(4)
	p().rig.current.secondary(true)
	await wait(1.5)
	check(game.has("missing_second"), "pulls down the Missing Second")
	await until(func() -> bool: return L.glass.left <= 0.0, 60)
	await wait(6)
	ups = 0
	for q in L.unfall.pieces:
		if q.t >= 1.0:
			ups += 1
	check(ups == 0, "the sand runs out and it falls again")
	await fight(12.0, 40)
	var twin: Node3D = L.get_node("Beyond/Ledge/Twin")
	await go(twin.global_position + Vector3(-1.5, 0, 0.6), 0.4, 6)
	check(await gizmo_drag(twin.global_position + Vector3(0, 0.9, 0), Vector2(9, 0), func() -> bool: return twin.turning, 5), "the small glass works too")
	await wait(8.5)
	check(await path([Vector3(5, 0, -54), Vector3(5, 0, -36), Vector3(6.8, 0, -20.5), Vector3(8, 0, -15), Vector3(8, 0, -8)], 0.6, 12), "and comes home")
	await fight(14.0, 60)

	say("the Grandfather, again")
	await path([Vector3(2.0, 0, -7.6), Vector3(2.4, 0, -2.8)], 0.5, 8)
	await use_at(L.old_man.look_point() - Vector3(0, 1.4, 0))
	await converse(["only a second", "Just the one"] if peaceful else ["Wind the clock"])
	check(game.flag("a1_key_in") and game.flag("a1_pend_in"), "gives back the key and the pendulum")
	if peaceful:
		check(await until(func() -> bool: return game.flag("a1_quiet"), 5) and game.has("acq_second"), "one second passes quietly")
		check(clock.stage == 0, "and the picture stays still")
	else:
		await until(func() -> bool: return game.flag("a1_striking"), 8)
		check(clock.stage == 3, "he begins to strike")
		var worst := 0
		var t0: float = game.play_time
		while not game.flag("a1_struck") and game.play_time - t0 < 90:
			game.stats.rays = 40
			worst = maxi(worst, tree.get_nodes_in_group("enemies").size())
			await fight(16.0, 1.5)
			await tick(3)
		check(game.flag("a1_struck"), "twelve strokes in %.0f s (up to %d enemies)" % [game.play_time - t0, worst])
		await converse([])
		await wait(0.5)
		check(game.has("acq_hour"), "is given an hour")
	say("the arcade has an end now")
	check(L.exit_door.visible and not L.loop.looping, "a door is standing in it")
	check(await path([Vector3(9, 0, -3), Vector3(40, 0, -5), Vector3(80, 0, -5), Vector3(98.6, 0, -5)], 0.6, 16), "walks to it")
	check(await use_at(L.exit_door.global_position + Vector3(0, 1.2, 0)), "opens it")
	await until(func() -> bool: return game.scene_path.contains("hub"), 6)
	check(game.flag("a1_done") and game.scene_path.contains("hub"), "and is back in the hotel")
	code = report("Section One" + (" (quiet)" if peaceful else ""))
	done.emit(code)
