class_name LoopArcade
extends Node3D
## "I only modelled one arch. The rest is just the computer being kind."
## While `looping`, walking east never gets you anywhere: you are set back one bay at a time,
## and only while you are not looking behind you.

signal lap(n: int)

const BAY := 9.0

@export var from_x := 82.0              # past this line the floor starts to repeat
@export var looping := true

var bays := 0                           # bays walked beyond the line
var best := 0


func _physics_process(_dt: float) -> void:
	var p := Game.player
	if not looping or p == null or p.locked:
		return
	if p.global_position.x > from_x + BAY and p.global_position.z < 0.5 and p.global_position.z > -10.5 and p.aim().x > -0.25:
		p.global_position.x -= BAY
		p.reset_physics_interpolation()
		p._place_camera(0.0)
		bays += 1
		if p.hands.held:
			p.hands.held.global_position.x -= BAY
			p.hands.held.reset_physics_interpolation()
		if bays > best:
			best = bays
			lap.emit(bays)
	elif p.global_position.x < from_x - 30.0:
		bays = 0
