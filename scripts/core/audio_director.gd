extends Node
## Sound. One-shot effects with automatic variations, adaptive stem music, ambience beds and voice.
##   Audio.play("ray_fire")            interface / first person
##   Audio.play_at("marble_hit", pos)  in the world
## Files named foo_1.ogg, foo_2.ogg ... are picked at random as "foo".

const SFX := "res://assets/audio/sfx/"
const MUS := "res://assets/audio/music/"
const AMB := "res://assets/audio/ambience/"
const VOX := "res://assets/audio/voice/"

## Every stem in a set is the same length and starts together.
const SETS := {
	"hotel": ["pad", "keys", "bass", "drums", "melody", "clockwork"],
	"hours": ["still", "pulse", "choir", "glass", "bass", "drums", "strings", "bells"],
	"title": ["pad", "bells"],
}

var _bank := {}
var _flat: Array[AudioStreamPlayer] = []
var _space: Array[AudioStreamPlayer3D] = []
var _music: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var _set := ""
var _gain: Array[float] = []
var _goal: Array[float] = []
var _rate: Array[float] = []
var _amb: Array[AudioStreamPlayer] = []
var _amb_name := ""
var _voice: AudioStreamPlayer
var _voice3: AudioStreamPlayer3D
var _last_pick := {}
var _old_music: AudioStreamPlayer
var _duck := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_flat.append(p)
	for i in 36:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 6.0
		p.max_distance = 90.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_space.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.bus = &"Ambience"
		a.volume_db = -80
		add_child(a)
		_amb.append(a)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice"
	add_child(_voice)
	_voice3 = AudioStreamPlayer3D.new()
	_voice3.bus = &"Voice"
	_voice3.unit_size = 9.0
	_voice3.max_distance = 60.0
	add_child(_voice3)


func _streams(n: String) -> Array:
	if _bank.has(n):
		return _bank[n]
	var out := []
	if ResourceLoader.exists(SFX + n + ".ogg"):
		out.append(load(SFX + n + ".ogg"))
	var i := 1
	while ResourceLoader.exists("%s%s_%d.ogg" % [SFX, n, i]):
		out.append(load("%s%s_%d.ogg" % [SFX, n, i]))
		i += 1
	if out.is_empty() and OS.is_debug_build():
		push_warning("sound missing: " + n)
	_bank[n] = out
	return out


func _pick(n: String) -> AudioStream:
	var s := _streams(n)
	if s.is_empty():
		return null
	if s.size() == 1:
		return s[0]
	var i := randi() % s.size()
	if i == _last_pick.get(n, -1):
		i = (i + 1) % s.size()
	_last_pick[n] = i
	return s[i]


func play(n: String, db := 0.0, pitch := 1.0, bus := &"SFX") -> AudioStreamPlayer:
	var s := _pick(n)
	if s == null:
		return null
	for p in _flat:
		if not p.playing:
			p.stream = s
			p.volume_db = db
			p.pitch_scale = maxf(pitch, 0.01)
			p.bus = bus
			p.play()
			return p
	return null


func play_at(n: String, pos: Vector3, db := 0.0, pitch := 1.0, size := 6.0) -> AudioStreamPlayer3D:
	var s := _pick(n)
	if s == null:
		return null
	var far: AudioStreamPlayer3D = null
	for p in _space:
		if not p.playing:
			far = p
			break
	if far == null:
		far = _space[randi() % _space.size()]
	far.stream = s
	far.global_position = pos
	far.volume_db = db
	far.unit_size = size
	far.pitch_scale = maxf(pitch, 0.01)
	far.play()
	return far


## A looping emitter parented to a node. The caller owns it.
func loop_on(n: String, parent: Node3D, db := 0.0, size := 4.0, max_d := 40.0) -> AudioStreamPlayer3D:
	var s := _pick(n)
	if s == null:
		return null
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		(s as AudioStreamOggVorbis).loop = true
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = size
	p.max_distance = max_d
	parent.add_child(p)
	p.play(randf() * maxf(s.get_length() - 0.1, 0.0))
	return p


# ------------------------------------------------------------ music
func music(set_name: String, layers := {}, fade := 2.0) -> void:
	if set_name == _set:
		mix(layers, fade)
		return
	if _old_music:
		_old_music.queue_free()
	_old_music = _music
	if _old_music:
		var t := create_tween()
		t.tween_property(_old_music, "volume_db", -60.0, fade)
		t.tween_callback(_old_music.queue_free)
	_old_music = null
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)
	_set = set_name
	_gain.clear()
	_goal.clear()
	_rate.clear()
	if not SETS.has(set_name):
		return
	_sync = AudioStreamSynchronized.new()
	var stems: Array = SETS[set_name]
	_sync.stream_count = stems.size()
	for i in stems.size():
		var path := "%s%s_%s.ogg" % [MUS, set_name, stems[i]]
		if ResourceLoader.exists(path):
			var s: AudioStreamOggVorbis = load(path)
			s.loop = true
			_sync.set_sync_stream(i, s)
		_sync.set_sync_stream_volume(i, -60.0)
		_gain.append(0.0)
		_goal.append(0.0)
		_rate.append(1.0)
	_music.stream = _sync
	_music.play()
	mix(layers, fade)


## Layer volumes 0..1. Anything not named fades out.
func mix(layers: Dictionary, fade := 2.0) -> void:
	if not SETS.has(_set):
		return
	var stems: Array = SETS[_set]
	for i in stems.size():
		_goal[i] = float(layers.get(stems[i], 0.0))
		_rate[i] = 1.0 / maxf(fade, 0.02)


func set_layer(stem: String, g: float, fade := 1.0) -> void:
	if SETS.has(_set):
		var i: int = SETS[_set].find(stem)
		if i >= 0:
			_goal[i] = g
			_rate[i] = 1.0 / maxf(fade, 0.02)


func music_time() -> float:
	if _music == null or not _music.playing:
		return -1.0
	return maxf(_music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency(), 0.0)


func current_set() -> String:
	return _set


func _process(dt: float) -> void:
	_duck = move_toward(_duck, 1.0 if speaking() else 0.0, dt * (3.5 if speaking() else 0.9))      # people first
	if _music:
		_music.volume_db = -6.0 * _duck
	if _sync:
		for i in _gain.size():
			if _gain[i] != _goal[i]:
				_gain[i] = move_toward(_gain[i], _goal[i], dt * _rate[i])
				_sync.set_sync_stream_volume(i, linear_to_db(maxf(_gain[i], 0.001)))


# ------------------------------------------------------------ ambience, voice
func ambience(n: String, db := -6.0, fade := 2.5) -> void:
	if n == _amb_name:
		return
	_amb_name = n
	var a := _amb[0]
	_amb.reverse()
	var b := _amb[0]
	create_tween().tween_property(a, "volume_db", -80.0, fade)
	if n == "" or not ResourceLoader.exists(AMB + n + ".ogg"):
		return
	var s: AudioStreamOggVorbis = load(AMB + n + ".ogg")
	s.loop = true
	b.stream = s
	b.volume_db = -50
	b.play()
	create_tween().tween_property(b, "volume_db", db, fade)


## Returns the length of the clip, or 0 when there is none.
func say(id: String, at: Node3D = null) -> float:
	hush()
	var path := VOX + id + ".ogg"
	if not ResourceLoader.exists(path):
		return 0.0
	var s: AudioStream = load(path)
	if at:
		_voice3.global_position = at.global_position
		_voice3.stream = s
		_voice3.play()
	else:
		_voice.stream = s
		_voice.play()
	return s.get_length()


func hush() -> void:
	_voice.stop()
	_voice3.stop()


func speaking() -> bool:
	return _voice.playing or _voice3.playing


## Rough loudness of the current voice, for mouths and hands that move with speech.
func voice_level() -> float:
	var i := AudioServer.get_bus_index(&"Voice")
	if i < 0 or not speaking():
		return 0.0
	return clampf((AudioServer.get_bus_peak_volume_left_db(i, 0) + 36.0) / 30.0, 0.0, 1.0)


func stop_loops() -> void:
	ambience("")
	hush()
