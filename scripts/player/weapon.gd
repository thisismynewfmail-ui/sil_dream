class_name Weapon
extends Node3D
## Base for anything that lives in the bottom right of the view.

var id := ""
var title := ""
var player: Player
var rig: WeaponRig
var model: Node3D
var cooldown := 0.0
var rest := Vector3(0.17, -0.17, -0.40)
var rest_rot := Vector3.ZERO


func setup() -> void: pass
func on_draw() -> void: pass
func on_holster() -> void: pass
func primary(_down: bool) -> void: pass
func secondary(_down: bool) -> void: pass
func reload() -> void: pass
func wheel(_dir: int) -> bool: return false
func wants_mouse(_rel: Vector2) -> bool: return false
func ammo() -> Array: return []           # [in magazine, reserve]
func update(_dt: float) -> void: pass


func load_model(glb: String, parts := PackedStringArray()) -> void:
	var s: Node3D = load(glb).instantiate()
	model = Node3D.new()
	add_child(model)
	for c in s.get_children():
		if parts.is_empty() or c.name in parts:
			s.remove_child(c)
			c.owner = null
			model.add_child(c)
	s.free()
	as_viewmodel(model)


static func as_viewmodel(n: Node) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1 << 4
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_instance_shader_parameter("viewmodel", 1.0)
		m.set_instance_shader_parameter("use_probes", 1.0 if Game.scene_path.contains("hub") else 0.0)
		m.extra_cull_margin = 2.0


func part(n: String) -> Node3D:
	return model.find_child(n, true, false) as Node3D
