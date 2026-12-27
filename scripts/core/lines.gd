class_name Lines
extends RefCounted
## Spoken lines, read from assets/story/lines.json. The voice pipeline reads the same file.

static var _d := {}


static func _load() -> void:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/story/lines.json"))


## say("gf_first_1", {...}) -> a dialogue node with speaker, colour, text and voice filled in.
static func say(id: String, extra := {}) -> Dictionary:
	_load()
	var i := id.find("_")
	var who: Dictionary = _d.get(id.substr(0, i), {})
	var n := {"who": who.get("who", ""), "color": Color.html(who.get("color", "ffffff")), "text": who.get("lines", {}).get(id.substr(i + 1), id), "voice": id}
	n.merge(extra, true)
	return n


## chain(["gf_a", "gf_b"], "next") -> {gf_a: ..., gf_b: ...} linked in order.
static func chain(ids: Array, next := "", last := {}) -> Dictionary:
	var out := {}
	for k in ids.size():
		var n := say(ids[k], {"next": ids[k + 1] if k + 1 < ids.size() else next})
		if k == ids.size() - 1:
			n.merge(last, true)
		out[ids[k]] = n
	return out
