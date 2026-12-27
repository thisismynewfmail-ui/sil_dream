class_name Enemy
extends CharacterBody3D
## Shared bookkeeping for things that would like you to stop.

signal killed(who: Enemy)

@export var max_hp := 60.0
@export var worth := 4                 # samples dropped
@export var awake := false

var hp := 60.0
var dead := false


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("persist")
	hp = max_hp
	collision_layer = 1 << 3
	collision_mask = 0b1011


func use_text(_p: Player) -> String:
	return ""


func sees_player(limit := 45.0) -> bool:
	var p := Game.player
	if p == null or p.dead:
		return false
	var a := global_position + Vector3(0, 1.2, 0)
	var b := p.eye_position()
	if a.distance_to(b) > limit:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


func hit_marker(kill: bool) -> void:
	if Game.hud:
		Game.hud.cursor.hit(kill)


func die(dir := Vector3.UP) -> void:
	if dead:
		return
	dead = true
	killed.emit(self)
	Fx.derender(self, dir * 1.6)
	Fx.samples(global_position + Vector3(0, 0.9, 0), worth)
	queue_free()


func save_state() -> Dictionary:
	return {"dead": dead, "t": global_transform, "hp": hp, "awake": awake}


func load_state(d: Dictionary) -> void:
	if d.dead:
		queue_free()
		return
	global_transform = d.t
	hp = d.hp
	awake = d.awake
