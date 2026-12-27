extends Prop
## Three minutes, bottled. Break it and they get out.

func smash(dir := Vector3.UP) -> void:
	SandPatch.pour(get_parent(), global_position + Vector3(0, 0.2, 0), 2.7)
	super(dir)


func use_text(p: Player) -> String:
	return "Pick up the egg timer" if not held else ""
