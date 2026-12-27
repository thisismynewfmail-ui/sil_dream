extends Node
## Run state: flags, inventory, stats, journal, scene changes and saving.

signal flag_changed(name: String, value: Variant)
signal inventory_changed
signal stats_changed
signal note_added(id: String)
signal message(text: String, kind: String)

const SAVE := "user://save_%s.dat"
const HUB := "res://scenes/hub/hub.tscn"
const AREA1 := "res://scenes/level1/area1.tscn"

var flags := {}
var items := {}                 # id -> count
var notes: Array[String] = []
var stats := {}
var upgrades := {}
var player: Player
var hud: Node
var scene_path := ""
var spawn_id := "start"
var level_state := {}           # scene path -> {node path: state}
var play_time := 0.0
var changing := false
var _pending_player := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset()


func reset() -> void:
	flags = {}
	items = {}
	notes = []
	upgrades = {"depth": 0, "samples": 0, "fidelity": 0, "gizmo": 0}
	stats = {"fidelity": 100.0, "samples": 0, "weapons": [], "weapon": "", "rays": 0, "rays_mag": 0, "tris": 0, "tris_mag": 0, "antialias": 0}
	level_state = {}
	play_time = 0.0
	_pending_player = {}


func _process(dt: float) -> void:
	if not get_tree().paused:
		play_time += dt


# ------------------------------------------------------------ flags, items, notes
func flag(n: String, d: Variant = false) -> Variant:
	return flags.get(n, d)


func set_flag(n: String, v: Variant = true) -> void:
	if flags.get(n) == v:
		return
	flags[n] = v
	flag_changed.emit(n, v)


func give(id: String, count := 1, quiet := false) -> void:
	items[id] = int(items.get(id, 0)) + count
	inventory_changed.emit()
	if not quiet:
		var d: Dictionary = Catalog.item(id)
		message.emit(d.get("name", id), "item")


func take(id: String, count := 1) -> bool:
	if int(items.get(id, 0)) < count:
		return false
	items[id] -= count
	if items[id] <= 0:
		items.erase(id)
	inventory_changed.emit()
	return true


func has(id: String) -> bool:
	return int(items.get(id, 0)) > 0


func add_note(id: String) -> void:
	if id in notes:
		return
	notes.append(id)
	note_added.emit(id)


func max_fidelity() -> float:
	return 100.0 + 25.0 * upgrades.fidelity


func ray_depth() -> int:
	return 2 + upgrades.depth


func add_samples(n: int) -> void:
	stats.samples += n
	stats_changed.emit()


# ------------------------------------------------------------ scenes
func goto_scene(path: String, spawn := "start", style := "fade") -> void:
	if changing:
		return
	changing = true
	store_level()
	if player:
		player.store_stats()
	scene_path = path
	spawn_id = spawn
	get_tree().paused = false
	await Curtain.close(style)
	Audio.stop_loops()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	changing = false
	Curtain.open(style)


## Called by a level once its nodes are ready.
func level_ready(root: Node) -> void:
	scene_path = root.scene_file_path
	var st: Dictionary = level_state.get(scene_path, {})
	for n in get_tree().get_nodes_in_group("persist"):
		var k := str(root.get_path_to(n))
		if st.has(k) and n.has_method("load_state"):
			n.load_state(st[k])


func store_level() -> void:
	var root := get_tree().current_scene
	if root == null or root.scene_file_path == "":
		return
	var st := {}
	for n in get_tree().get_nodes_in_group("persist"):
		if n.has_method("save_state"):
			st[str(root.get_path_to(n))] = n.save_state()
	level_state[root.scene_file_path] = st


# ------------------------------------------------------------ saving
func save_game(slot := "auto") -> bool:
	if player == null or player.dead:
		return false
	store_level()
	player.store_stats()
	var d := {"version": 1, "flags": flags, "items": items, "notes": notes, "stats": stats, "upgrades": upgrades, "level_state": level_state,
		"scene": scene_path, "spawn": spawn_id, "play_time": play_time, "player": player.save_transform(), "clock": Clock.save_state(),
		"when": Time.get_datetime_string_from_system(false, true)}
	var f := FileAccess.open(SAVE % slot, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(d)
	f.close()
	return true


func has_save(slot := "auto") -> bool:
	return FileAccess.file_exists(SAVE % slot)


func save_info(slot := "auto") -> Dictionary:
	if not has_save(slot):
		return {}
	var f := FileAccess.open(SAVE % slot, FileAccess.READ)
	var d: Variant = f.get_var()
	return d if d is Dictionary else {}


func load_game(slot := "auto") -> bool:
	var d := save_info(slot)
	if d.is_empty() or changing:
		return false
	changing = true
	flags = d.flags
	items = d.items
	notes.assign(d.notes)
	stats = d.stats
	upgrades = d.upgrades
	level_state = d.level_state
	play_time = d.play_time
	scene_path = d.scene
	spawn_id = d.spawn
	_pending_player = d.player
	get_tree().paused = false
	await Curtain.close("fade")
	Audio.stop_loops()
	Clock.load_state(d.clock)
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	changing = false
	Curtain.open("fade")
	return true


func latest_slot() -> String:
	var best := ""
	var t := 0
	for s: String in ["auto", "quick"]:
		if has_save(s):
			var m := FileAccess.get_modified_time(SAVE % s)
			if m > t:
				t = m
				best = s
	return best


## Consumed by the player on spawn when a save is being restored.
func take_pending_player() -> Dictionary:
	var p := _pending_player
	_pending_player = {}
	return p


func respawn_from_save() -> void:
	var s := latest_slot()
	if s != "":
		load_game(s)
	else:
		goto_scene(scene_path if scene_path != "" else HUB, spawn_id)
