extends Prop
## A vent cover. It comes off if you ask it firmly.

var fitted := true


func use_text(p: Player) -> String:
	return "Pull off the grille" if fitted else super(p)


func use(p: Player) -> void:
	if fitted:
		_free_it(p.aim() * -2.0)
	else:
		super(p)


func take_hit(h: Dictionary) -> void:
	if fitted:
		_free_it(h.dir * -1.5)
	super(h)


func _free_it(v: Vector3) -> void:
	fitted = false
	freeze = false
	linear_velocity = Vector3(1.6, 1.0, 0) + v * 0.2
	angular_velocity = Vector3(0, 0, -4)
	Audio.play_at("vent_off", global_position, 0.0)
	Game.set_flag("vent_open")


func save_state() -> Dictionary:
	var d := super()
	d["fitted"] = fitted
	return d


func load_state(d: Dictionary) -> void:
	super(d)
	fitted = d.fitted
	freeze = fitted
