class_name Pickup
extends Node3D
## An item, hovering over a small brass pad the way items used to. When it appears it is rendered
## in: wire, then facets, then the finished thing. Walk through it, or press use.

signal taken(p: Pickup)

const KINDS := {
	"rays": {"mesh": "pk_rays", "name": "Rays", "give": 12, "sound": "pickup_ammo"},
	"tris": {"mesh": "pk_tris", "name": "Triangles", "give": 6, "sound": "pickup_ammo"},
	"antialias": {"mesh": "pk_antialias", "name": "Anti-Alias", "give": 25, "sound": "pickup_heal"},
	"antialias_small": {"mesh": "pk_antialias_small", "name": "Anti-Alias, sample size", "give": 10, "sound": "pickup_heal"},
}

@export var kind := "rays"              # one of KINDS, "item" or "weapon"
@export var item := ""                  # catalog id or weapon id
@export var mesh_file := "pickups"
@export var mesh_node := ""
@export var show_pad := true
@export var auto := true                # taken by touch
@export var hidden_until := ""          # flag that makes it appear
@export var spin := 1.0
@export var lift := 0.75
@export var size := 1.0
@export var glow := Color(1.0, 0.86, 0.5)

var gone := false
var _obj: Node3D
var _t := 0.0
var _area: Area3D
var _wait := 0.0
var _light: OmniLight3D
var _shown := true
var _beam: MeshInstance3D
var _called := false


func _ready() -> void:
	add_to_group("persist")
	add_to_group("pickups")
	_obj = Node3D.new()
	add_child(_obj)
	var n := mesh_node if mesh_node != "" else str(KINDS.get(kind, {}).get("mesh", ""))
	if n != "":
		var s: Node3D = load("res://assets/models/%s.glb" % mesh_file).instantiate()
		for c in s.get_children():
			if c.name in n.split(","):
				s.remove_child(c)
				c.owner = null
				_obj.add_child(c)
				if not "," in n:
					(c as Node3D).position = Vector3.ZERO
		s.free()
	_obj.scale = Vector3.ONE * size
	_obj.position.y = lift
	if show_pad:
		var s2: Node3D = load("res://assets/models/pickups.glb").instantiate()
		var pad := s2.find_child("pk_pad", true, false)
		if pad:
			pad.get_parent().remove_child(pad)
			pad.owner = null
			add_child(pad)
			(pad as Node3D).position = Vector3.ZERO
		s2.free()
		_beam = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.26
		cm.bottom_radius = 0.17
		cm.height = 1.15
		cm.cap_top = false
		cm.cap_bottom = false
		cm.radial_segments = 24
		_beam.mesh = cm
		_beam.position.y = 0.62
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bm := ShaderMaterial.new()
		bm.shader = load("res://assets/shaders/fx_column.gdshader")
		bm.set_shader_parameter("color", glow)
		_beam.material_override = bm
		add_child(_beam)
	_light = OmniLight3D.new()
	_light.light_color = glow
	_light.light_energy = 0.55
	_light.omni_range = 2.4
	_light.position.y = lift
	_light.shadow_enabled = false
	add_child(_light)
	_area = Area3D.new()
	_area.collision_layer = 1 << 4
	_area.collision_mask = 1 << 2
	var c2 := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	c2.shape = sh
	c2.position.y = lift
	_area.add_child(c2)
	add_child(_area)
	_area.body_entered.connect(func(b: Node) -> void:
		if auto and b is Player:
			_take(b))
	if hidden_until != "" and not Game.flag(hidden_until):
		_shown = false
		visible = false
		_area.collision_layer = 0
		_area.collision_mask = 0
		Game.flag_changed.connect(func(f: String, v: Variant) -> void:
			if f == hidden_until and v and not gone:
				appear())


func appear(delay := 0.0) -> void:
	if _shown:
		return
	_shown = true
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	visible = true
	Fx.render_in(_obj, 1.5)
	await get_tree().create_timer(0.6).timeout
	if gone:
		return
	_area.collision_layer = 1 << 4
	_area.collision_mask = 1 << 2


func _process(dt: float) -> void:
	_t += dt
	_wait = maxf(0.0, _wait - dt)
	_obj.rotation.y += dt * 1.1 * spin
	if not _called:
		_obj.position.y = lift + sin(_t * 1.7) * 0.045
	if auto and _wait <= 0.0 and _shown and Game.player and Game.player.global_position.distance_to(global_position) < 0.75:
		_wait = 0.5
		_take(Game.player)


## Called over by the Gizmo.
func come_to(p: Player) -> void:
	if gone or _called:
		return
	_called = true
	var from := _obj.global_position
	var t := create_tween()
	t.tween_method(func(x: float) -> void:
		if is_instance_valid(p) and not gone:
			_obj.global_position = from.lerp(p.eye_position() - Vector3(0, 0.5, 0), x), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		_called = false
		if not gone:
			_take(p)
			if not gone:
				_obj.global_position = from)


func gizmo_text() -> String:
	return "Call it over"


func gizmo_bounds() -> AABB:
	return AABB(Vector3(-0.22, lift - 0.22, -0.22), Vector3(0.44, 0.44, 0.44))


func use_text(_p: Player) -> String:
	if gone or not _shown:
		return ""
	return "Take " + label()


func use(p: Player) -> void:
	_take(p)


func label() -> String:
	if kind == "item":
		return Catalog.item(item).name
	if kind == "weapon":
		return {"raytracer": "the Raytracer", "gizmo": "the Gizmo", "tessellator": "the Tessellator"}.get(item, item)
	return KINDS[kind].name


func _take(p: Player) -> void:
	if gone or not _shown:
		return
	match kind:
		"rays":
			if Game.stats.rays >= 96:
				return
			Game.stats.rays = mini(96, Game.stats.rays + KINDS.rays.give)
			Game.message.emit("Rays ×%d" % KINDS.rays.give, "item")
		"tris":
			if Game.stats.tris >= 36:
				return
			Game.stats.tris = mini(36, Game.stats.tris + KINDS.tris.give)
			Game.message.emit("Triangles ×%d" % KINDS.tris.give, "item")
		"antialias", "antialias_small":
			if not p.heal(KINDS[kind].give):
				return
		"item":
			Game.give(item)
			if item.begins_with("prim_"):
				Game.message.emit("Primitive %d of 5" % ["prim_sphere", "prim_cube", "prim_cone", "prim_cylinder", "prim_torus"].filter(func(x: String) -> bool: return Game.has(x)).size(), "secret")
		"weapon":
			if item == "raytracer":
				Game.stats.rays_mag = 12
				Game.stats.rays += 24
			elif item == "tessellator":
				Game.stats.tris_mag = 6
				Game.stats.tris += 6
			p.rig.add(item)
			Game.message.emit(label().trim_prefix("the ").capitalize(), "item")
	Game.stats_changed.emit()
	gone = true
	Audio.play(KINDS.get(kind, {}).get("sound", "pickup_item" if kind == "item" else "pickup_weapon"), -4.0)
	taken.emit(self)
	Fx.ring(global_position + Vector3(0, lift, 0), 0.9, glow, 0.45, 1.4)
	_area.queue_free()
	_light.queue_free()
	var t := create_tween().set_parallel()
	t.tween_property(_obj, "scale", Vector3.ONE * 0.01, 0.22).set_ease(Tween.EASE_IN)
	if _beam:
		t.tween_property(_beam, "scale", Vector3(0.01, 1, 0.01), 0.3)
	await t.finished
	_obj.visible = false
	if _beam:
		_beam.visible = false
	set_process(false)


func save_state() -> Dictionary:
	return {"gone": gone, "shown": _shown}


func load_state(d: Dictionary) -> void:
	if d.gone:
		gone = true
		_obj.visible = false
		if _beam:
			_beam.visible = false
		_light.visible = false
		_area.queue_free()
		set_process(false)
	elif d.shown and not _shown:
		_shown = true
		visible = true
		_area.collision_layer = 1 << 4
		_area.collision_mask = 1 << 2
