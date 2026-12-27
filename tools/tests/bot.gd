extends RefCounted
## A player made of waypoints. Drives the real controller with real input actions.

var tree: SceneTree
var game: Node
var hud: Node
var clock: Node
var fails := 0
var checks := 0
var god := true
var hurt := 0.0                          # what god mode has been forgiving
var hits := 0
var _on: Player
var log_moves := false
var shadow_steps := 0
var t_start := 0


func setup(t: SceneTree) -> void:
	tree = t
	game = tree.root.get_node("Game")
	hud = tree.root.get_node("Hud")
	clock = tree.root.get_node("Clock")
	t_start = Time.get_ticks_msec()


func p() -> Player:
	return game.player


func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
	print(("  ok    " if ok else "  FAIL  ") + what)
	return ok


func say(s: String) -> void:
	if hurt > 0.0:
		print("         took %.0f in %d hits" % [hurt, hits])
		hurt = 0.0
		hits = 0
	print("[%5.1fs] %s" % [game.play_time, s])


func tick(n := 1) -> void:
	for i in n:
		await tree.physics_frame
		if p() and is_instance_valid(p()):
			if _on != p():
				_on = p()
				_on.hurt.connect(func(a: float, _f: Vector3) -> void:
					hurt += a
					hits += 1)
			if god:
				p().fidelity = maxf(p().fidelity, 100.0)
			if p().on_shadow:
				shadow_steps += 1


func wait(s: float) -> void:
	await tick(int(s * 60))


func until(c: Callable, limit: float) -> bool:
	var n := int(limit * 60)
	while n > 0:
		if c.call():
			return true
		await tick()
		n -= 1
	return c.call()


func face(at: Vector3) -> void:
	var d := (at - p().eye_position()).normalized()
	p().yaw = atan2(-d.x, -d.z)
	p().pitch = asin(clampf(d.y, -0.99, 0.99))


## Walk to a point on the ground. Returns false if it could not get there.
func go(at: Vector3, tol := 0.45, limit := 20.0, run := true, look_ahead := true) -> bool:
	var n := int(limit * 60)
	var stuck := 0
	var last := p().global_position
	Input.action_press("move_forward")
	if run:
		Input.action_press("sprint")
	var ok := false
	while n > 0:
		if p() == null:
			break
		var d := at - p().global_position
		d.y = 0
		if d.length() < tol:
			ok = true
			break
		p().yaw = atan2(-d.x, -d.z)
		if look_ahead:
			p().pitch = 0.0
		if n % 20 == 0:
			if p().global_position.distance_to(last) < 0.12:
				stuck += 1
				if stuck > 1:
					Input.action_press("jump")
			else:
				stuck = 0
				Input.action_release("jump")
			last = p().global_position
		await tick()
		n -= 1
	for a in ["move_forward", "sprint", "jump"]:
		Input.action_release(a)
	if not ok and p():
		print("        (stopped at ", p().global_position.snappedf(0.01), " wanting ", at, ")")
	return ok


func path(pts: Array, tol := 0.45, limit := 12.0, run := true) -> bool:
	for q: Vector3 in pts:
		if not await go(q, tol, limit, run):
			return false
	return true


func jump() -> void:
	var e := InputEventAction.new()
	e.action = "jump"
	e.pressed = true
	Input.parse_input_event(e)
	await tick(2)
	e = InputEventAction.new()
	e.action = "jump"
	Input.parse_input_event(e)


## Look at something and press use, as a player would.
func use_at(at: Vector3) -> bool:
	face(at)
	await tick(3)
	var f: Node = p().focus
	if f == null:
		var q := PhysicsRayQueryParameters3D.create(p().eye_position(), p().eye_position() + p().aim() * 6.0, 0b11011)
		q.collide_with_areas = true
		var h := p().get_world_3d().direct_space_state.intersect_ray(q)
		print("        (nothing to use: d=%.2f hit=%s locked=%s held=%s use_locked=%s talking=%s)" % [p().eye_position().distance_to(at), h.get("collider"), p().locked, p().hands.held, p().use_locked_to, hud.talking()])
		return false
	p()._use()
	await tick(2)
	return true


## Sit through a conversation. `picks` are pieces of choice text, taken in order.
func converse(picks: Array, limit := 90.0) -> void:
	var n := int(limit * 60)
	var i := 0
	while hud.talking() and n > 0:
		if hud._talk["await"]:
			var done := false
			if i < picks.size():
				for b in hud._choices.get_children():
					if not b.is_queued_for_deletion() and str(picks[i]).to_lower() in (b as Button).text.to_lower():
						(b as Button).pressed.emit()
						done = true
						break
			if not done:
				var all: Array = hud._choices.get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
				(all[-1] as Button).pressed.emit()
			i += 1
			await tick(3)
		else:
			hud._talk.t = maxf(hud._talk.t, hud._talk.len)
		await tick()
		n -= 1


## Turn a device with the Gizmo, using the same calls the mouse makes.
func gizmo_drag(at: Vector3, rel: Vector2, stop: Callable, limit := 6.0) -> bool:
	p().rig.select("gizmo")
	await until(func() -> bool: return p().rig.current and p().rig.current.id == "gizmo" and p().rig._raise > 0.95, 3.0)
	face(at)
	await tick(3)
	var w: Weapon = p().rig.current
	w.secondary(true)
	if w.device == null:
		print("        (the Gizmo found nothing to hold)")
		return false
	var n := int(limit * 60)
	while n > 0 and w.device != null and not stop.call():
		w.wants_mouse(rel)
		await tick()
		n -= 1
	w.secondary(false)
	return stop.call()


## Fight whatever is close until it is quiet. Returns seconds taken.
func fight(radius: float, limit := 40.0, weapon := "raytracer") -> float:
	var t := 0.0
	p().rig.select(weapon)
	while t < limit:
		var best = null
		var bd := radius
		for e in tree.get_nodes_in_group("enemies"):
			if e is Enemy and not e.dead and e.visible and e.awake and e.can_process():
				if e is Understudy and e.passive or e is Tock and e._falling:
					continue
				var d: float = e.global_position.distance_to(p().global_position)
				if d < bd:
					bd = d
					best = e
		if best == null:
			break
		var w: Weapon = p().rig.current
		if w and w.cooldown <= 0.0:
			if best is Understudy:                     # shoot the reflection
				var m: Vector3 = best.global_position
				face(Vector3(m.x, -1.0, m.z))
			else:
				face(best.global_position + Vector3(0, 0.0 if best is Fugit else 1.25, 0))
			await tick()
			if is_instance_valid(best) and not (best is Tock and best.pending >= best.hp):
				w.primary(true)
				w.primary(false)
		if is_instance_valid(best) and best is Tock and bd < 3.4:
			var away: Vector3 = (p().global_position - best.global_position).normalized()
			Input.action_press("move_back")
			await tick(4)
			Input.action_release("move_back")
		await tick(6)
		t += 8.0 / 60.0
	return t


func report(name: String) -> int:
	print("%s: %d/%d checks passed, %.0f s of game time in %.1f s" % [name, checks - fails, checks, game.play_time, (Time.get_ticks_msec() - t_start) / 1000.0])
	return 1 if fails else 0
