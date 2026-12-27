extends Node
## The dream's clock. Stage 0 is a stopped instant. After that it ticks, and the ticks are read
## from the soundtrack's own playback position, so the music does not accompany time: it is time.

signal tick(count: int)
signal stage_changed(stage: int)

const BEAT := 0.5                             # 120 BPM
const BEATS := {0: 0, 1: 4, 2: 2, 3: 1}       # beats between ticks at each stage

var stage := 3
var flow := 1.0          # 0 stopped .. 1 running; drives gravity, sand, clouds and every ambient motion
var count := 0
var time := 0.0
var use_music := true
var _acc := 0.0
var _last := -1


func _ready() -> void:
	process_priority = -100
	if DisplayServer.get_name() == "headless":
		use_music = false


func stopped() -> bool:
	return stage == 0


func interval() -> float:
	return BEATS[stage] * BEAT if stage > 0 else INF


func set_stage(s: int, instant := false) -> void:
	if s == stage and not instant:
		return
	stage = s
	_acc = 0.0
	_last = -1
	var goal := 0.0 if s == 0 else 1.0
	if instant:
		flow = goal
	else:
		create_tween().tween_property(self, "flow", goal, 1.2 if s > 0 else 0.1)
	stage_changed.emit(s)


func save_state() -> Dictionary:
	return {"stage": stage, "time": time}


func load_state(d: Dictionary) -> void:
	time = d.get("time", 0.0)
	set_stage(d.get("stage", 3), true)


## 0..1 position inside the current tick. Enemies use it to anticipate.
func phase() -> float:
	return clampf(_acc / interval(), 0.0, 1.0) if stage > 0 else 0.0


func _process(dt: float) -> void:
	if get_tree().paused:
		return
	time += dt * flow
	RenderingServer.global_shader_parameter_set("sd_time", time)
	if stage == 0:
		return
	var iv := interval()
	var mt := Audio.music_time() if use_music else -1.0
	if mt >= 0.0:
		var k := int(floor(mt / iv))
		_acc = fmod(mt, iv)
		if _last == -1:
			_last = k
		elif k != _last:
			_last = k
			_tick()
	else:
		_acc += dt
		if _acc >= iv:
			_acc = fmod(_acc, iv)
			_tick()


func _tick() -> void:
	count += 1
	tick.emit(count)
