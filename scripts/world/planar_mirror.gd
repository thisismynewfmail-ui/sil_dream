class_name PlanarMirror
extends Node3D
## A true mirror. Renders the world from the reflected eye and hands the result to the
## surfaces that need it. The mirror plane is this node's XZ plane; +Y is the reflective side.
## Things on the ReflectionOnly layer exist here and nowhere else.

const LAYER_REFLECTION_ONLY := 1 << 3
const LAYER_MIRROR_PASS := [1 << 19, 1 << 18, 1 << 17]
const PLANES := ["sd_mirror_plane", "sd_mirror_plane_b", "sd_mirror_plane_c"]

## Share of the main view's resolution.
@export_range(0.1, 1.0) var resolution_scale := 0.6
## Shader materials that sample `refl_tex`.
@export var materials: Array[ShaderMaterial] = []
## Half-size of the mirror in metres. Zero means an endless floor.
@export var half_extents := Vector2.ZERO
## Beyond this distance the mirror stops updating.
@export var max_distance := 400.0
## World layers a mirror can see.
@export_flags_3d_render var visible_layers := 0b100011
@export var enabled := true
## Up to three mirrors can be live in one view; give each its own slot.
@export_range(0, 2) var slot := 0

var viewport: SubViewport
var eye: Camera3D
var _env: Environment
var _live := false


func _ready() -> void:
	process_priority = 1000
	viewport = SubViewport.new()
	viewport.name = "Reflection"
	viewport.use_hdr_2d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.positional_shadow_atlas_size = 2048
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.audio_listener_enable_3d = false
	viewport.handle_input_locally = false
	viewport.mesh_lod_threshold = 2.0
	add_child(viewport)
	eye = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.cull_mask = visible_layers | LAYER_REFLECTION_ONLY | LAYER_MIRROR_PASS[slot]
	viewport.add_child(eye)
	get_viewport().size_changed.connect(_resize)
	_resize()
	for m in materials:
		m.set_shader_parameter("refl_tex", viewport.get_texture())
		m.set_shader_parameter("refl_y", global_position.y)


func _exit_tree() -> void:
	_set_live(false)


func set_quality(s: float) -> void:
	resolution_scale = s
	if viewport:
		_resize()


func _resize() -> void:
	var s := Vector2(get_viewport().get_visible_rect().size)
	var w := get_window()
	if w:
		s = Vector2(w.size)
	viewport.size = Vector2i((s * resolution_scale).max(Vector2(64, 64)))


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not enabled or not is_visible_in_tree():
		_set_live(false)
		return
	var plane_n := global_basis.y.normalized()
	var to := cam.global_position - global_position
	var h := to.dot(plane_n)
	if h <= 0.01 or not _in_reach(cam, to):
		_set_live(false)
		return
	_set_live(true)
	var env := cam.environment
	if env == null and cam.get_world_3d():
		env = cam.get_world_3d().environment
	if env and eye.environment == null:
		_env = env.duplicate()
		_env.ssao_enabled = false
		_env.ssil_enabled = false
		_env.glow_enabled = false
		_env.ssr_enabled = false
		_env.adjustment_enabled = false
		_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_env.tonemap_exposure = 1.0
		eye.environment = _env
	var b := cam.global_basis
	eye.global_transform = Transform3D(Basis(_flip(b.x, plane_n), -_flip(b.y, plane_n), _flip(b.z, plane_n)), cam.global_position - plane_n * 2.0 * h)
	eye.fov = cam.fov
	eye.near = cam.near
	eye.far = cam.far
	eye.keep_aspect = cam.keep_aspect
	RenderingServer.global_shader_parameter_set(PLANES[slot], Vector4(plane_n.x, plane_n.y, plane_n.z, plane_n.dot(global_position)))


func _flip(v: Vector3, n: Vector3) -> Vector3:
	return v - n * 2.0 * v.dot(n)


func _in_reach(cam: Camera3D, to: Vector3) -> bool:
	if half_extents == Vector2.ZERO:
		return true
	if to.length() > max_distance:
		return false
	var x := global_basis.x.normalized() * half_extents.x
	var z := global_basis.z.normalized() * half_extents.y
	var planes := cam.get_frustum()
	for p: Plane in planes:
		var out := 0
		for c: Vector3 in [x + z, x - z, -x + z, -x - z]:
			if p.is_point_over(global_position + c):
				out += 1
		if out == 4:
			return false
	return true


func _set_live(v: bool) -> void:
	if v == _live and viewport:
		return
	_live = v
	if viewport:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if v else SubViewport.UPDATE_DISABLED
	for m in materials:
		m.set_shader_parameter("refl_on", 1.0 if v else 0.0)
