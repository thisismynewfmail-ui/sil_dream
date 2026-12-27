extends Prop
## Loud, then louder. Tocks cannot resist it: it is the only thing here that agrees with them.

var ringing := -1.0
var _loop: AudioStreamPlayer3D
var _rung := 0.0


func let_go(v: Vector3) -> void:
	super(v)
	if v.length() > 4.0 and ringing < 0.0:
		ringing = 3.4


func take_hit(h: Dictionary) -> void:
	if ringing < 0.0:
		ringing = 0.9 if h.kind != "push" else 3.4
	super(h)


func smash(_d := Vector3.UP) -> void:
	_blast()


func _process(dt: float) -> void:
	if ringing < 0.0 or Clock.stopped():
		return
	ringing -= dt * Clock.flow
	if _loop == null:
		_loop = Audio.loop_on("alarm_ring", self, 0.0, 8.0, 60.0)
	_rung -= dt
	if _rung <= 0.0:
		_rung = 0.4
		Fx.ring(global_position, 1.8, Color(1.0, 0.35, 0.25), 0.4, 0.8)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Tock and e.global_position.distance_to(global_position) < 24.0:
				e.hear(global_position, 2.2)
	for c in get_children():
		if c is MeshInstance3D:
			c.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.006
	if ringing <= 0.0:
		_blast()


func _blast() -> void:
	if is_queued_for_deletion():
		return
	var pos := global_position
	Audio.play_at("alarm_blast", pos, 5.0, randf_range(0.95, 1.05), 14.0)
	Fx.flash(pos + Vector3(0, 0.4, 0), Color(1.0, 0.75, 0.4), 9.0, 10.0, 0.25)
	Fx.ring(pos, 4.6, Color(1.0, 0.75, 0.4), 0.45, 3.0)
	Fx.burst(pos, Vector3.UP, Color(1.0, 0.7, 0.35), 40, 10.0, 0.07, 0.8, 90.0, true, -12.0, 2.0)
	for g: String in ["enemies", "props", "player"]:
		for n in get_tree().get_nodes_in_group(g):
			if n == self or not n is Node3D:
				continue
			var d: float = (n as Node3D).global_position.distance_to(pos)
			if d > 4.6:
				continue
			var f := 1.0 - d / 4.6
			var dir := ((n as Node3D).global_position + Vector3(0, 0.6, 0) - pos).normalized()
			if n is Player:
				(n as Player).damage(42.0 * f, pos)
				(n as Player).velocity += dir * 7.0 * f
			elif n.has_method("take_hit"):
				n.take_hit({"damage": 120.0 * f, "pos": (n as Node3D).global_position + Vector3(0, 0.8, 0), "dir": dir, "kind": "blast", "force": 9.0 * f, "bounces": 0})
	broken.emit(self)
	if held and Game.player:
		Game.player.hands.held = null
	queue_free()
