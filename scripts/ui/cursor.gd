class_name DreamCursor
extends Control
## The crosshair is a mouse cursor. It always was.

const NAMES := ["arrow", "hand", "grab", "busy", "rotate", "move", "cross", "text", "no"]
const HOT := {"arrow": Vector2(0, 0), "hand": Vector2(5, 0), "grab": Vector2(7, 8), "busy": Vector2(5, 8), "rotate": Vector2(8, 8), "move": Vector2(7, 7), "cross": Vector2(8, 8), "text": Vector2(5, 8), "no": Vector2(7, 7)}

var shape := "arrow"
var k := 2.0
var tip := ""
var tick_ring := false
var hit_t := 0.0
var hit_kill := false
var _tex: Texture2D
var _beat := 0.0


func _ready() -> void:
	_tex = load("res://assets/ui/cursors.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Clock.tick.connect(func(_c: int) -> void: _beat = 1.0)


func hit(kill: bool) -> void:
	hit_t = 1.0
	hit_kill = kill


func _process(dt: float) -> void:
	_beat = maxf(0.0, _beat - dt * 5.0)
	hit_t = maxf(0.0, hit_t - dt * 4.5)
	queue_redraw()


func _draw() -> void:
	var c := (size * 0.5).round()
	var i := NAMES.find(shape)
	if i < 0:
		return
	if tick_ring and Clock.stage > 0:
		var n := Clock.count % 12
		for j in 12:
			var a := TAU * j / 12.0 - PI / 2
			var p := c + Vector2(cos(a), sin(a)) * 26.0
			var on := j == n
			var s := 2.0 + (1.5 * _beat if on else 0.0)
			draw_rect(Rect2(p - Vector2.ONE * s, Vector2.ONE * s * 2), Color(1, 0.86, 0.45, 0.95) if on else Color(1, 1, 1, 0.16))
	var o: Vector2 = c - (HOT[shape] as Vector2) * k
	draw_texture_rect_region(_tex, Rect2(o, Vector2(16, 16) * k), Rect2(i * 16, 0, 16, 16))
	if hit_t > 0.0:
		var hc := Color(1.0, 0.35, 0.25, hit_t) if hit_kill else Color(1, 1, 1, hit_t)
		var r := 10.0 + 8.0 * (1.0 - hit_t)
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * r, c + d * (r + 8), hc, 3.0)
	if tip != "":
		var f := W95.font("PlexSans")
		var fs := 18
		var w := f.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var r := Rect2(c + Vector2(26, 26), w + Vector2(14, 6)).abs()
		r.position = r.position.round()
		draw_rect(r.grow(1), Color.BLACK)
		draw_rect(r, Color8(255, 255, 225))
		draw_string(f, r.position + Vector2(7, fs + 1), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.BLACK)
