class_name Usable
extends Area3D
## A thing with a use. Give it a shape, a prompt, and listen for `used`.

signal used(by: Player)

@export var prompt := "Use"
@export var cursor := "hand"
@export var enabled := true
@export var once := false
@export var sound := ""


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	monitoring = false


static func box(size: Vector3, pos := Vector3.ZERO, text := "Use") -> Usable:
	var u := Usable.new()
	u.prompt = text
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = pos
	u.add_child(c)
	return u


func use_text(_p: Player) -> String:
	return prompt if enabled else ""


func cursor_shape() -> String:
	return cursor


func use(p: Player) -> void:
	if not enabled:
		return
	if once:
		enabled = false
	if sound != "":
		Audio.play_at(sound, global_position)
	used.emit(p)
