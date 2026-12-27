class_name Catalog
## Names and words for everything that can be owned or read.

const ITEMS := {
	"winding_key": {"name": "Winding Key", "text": "Brass, two-lobed, cold. It fits something that would rather it didn't."},
	"pendulum": {"name": "Pendulum", "text": "A gold disc on a metre and a half of rod. It leans very slightly toward the place it was taken from."},
	"missing_second": {"name": "The Missing Second", "text": "A red hand no thicker than a hair. It is not moving. Neither, while you hold it, is anything else."},
	"egg_timer": {"name": "Egg Timer", "text": "Three minutes, bottled. Throw it."},
	"antialias": {"name": "Anti-Alias", "text": "Ointment for the edges. Smooths 25 Fidelity."},
	"room_key_1": {"name": "Room Key 1", "text": "Hotel Radiosity. Please leave at desk on waking."},
	"farm_key": {"name": "Service Key", "text": "Stamped RENDER FARM. DO NOT DUPLICATE. There are two."},
	"acq_hour": {"name": "An Hour", "text": "Freely given, by a clock that had been keeping it."},
	"acq_second": {"name": "The Missing Second", "text": "Returned, spent, and kept."},
	"prim_sphere": {"name": "Sphere", "text": "The first thing anyone ever renders."},
	"prim_cube": {"name": "Cube", "text": "It was here when you opened the file."},
	"prim_cone": {"name": "Cone", "text": "Points at nothing. Always has."},
	"prim_cylinder": {"name": "Cylinder", "text": "A column that never got the job."},
	"prim_torus": {"name": "Torus", "text": "There is a hole in it. That is the point of it."},
}


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {"name": id.capitalize(), "text": ""})


static func note(id: String) -> Dictionary:
	return Notes.ALL.get(id, {"title": id.capitalize(), "from": "", "text": ""})
