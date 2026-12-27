class_name Surf
extends RefCounted
## What a thing is made of: decides its sound, its sparks, and whether a ray bounces off it.

const SHINY := {"marble": 0.95, "metal": 0.9, "glass": 0.85, "enamel": 0.9, "chrome": 1.0, "shadow": 0.8}


static func of(n: Object) -> String:
	var o := n as Node
	while o:
		if o.has_meta("surf"):
			return o.get_meta("surf")
		if o is Prop:
			return (o as Prop).surf
		if o is Slab:
			return "marble"
		o = o.get_parent()
	return "plaster"


static func shiny(n: Object) -> bool:
	var o := n as Node
	while o:
		if o.has_meta("shiny"):
			return o.get_meta("shiny")
		o = o.get_parent()
	return SHINY.has(of(n))
