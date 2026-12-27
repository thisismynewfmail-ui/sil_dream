class_name Grid
extends Node
## The checkerboard as the Tocks understand it: which tiles exist, which are taken, and how far
## each one is from you. Shadow tiles count, for exactly as long as the shadow is there.

const REACH := 70

var solid := {}                 # Vector2i -> true: marble you can stand on
var blocked := {}               # columns, clocks and other furniture
var claims := {}                # Vector2i -> Node
var dist := {}                  # Vector2i -> steps to the goal
var goal := Vector2i.ZERO
var _shadow := {}
var _built_at := -1


static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))


static func centre(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, 0.0, c.y + 0.5)


func build() -> void:
	solid.clear()
	blocked.clear()
	for s: Slab in get_tree().get_nodes_in_group("slabs"):
		if absf(s.global_position.y) > 0.1:
			continue
		var o := Vector2i(roundi(s.global_position.x), roundi(s.global_position.z))
		for c in s.cells:
			solid[c + o] = true
	var space := (get_viewport() as Viewport).find_world_3d().direct_space_state
	var b := BoxShape3D.new()
	b.size = Vector3(0.7, 1.2, 0.7)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = b
	q.collision_mask = 1
	for c: Vector2i in solid:
		q.transform = Transform3D(Basis(), centre(c) + Vector3(0, 0.75, 0))
		if not space.intersect_shape(q, 1).is_empty():
			blocked[c] = true


func walkable(c: Vector2i, for_who: Node = null) -> bool:
	if blocked.has(c):
		return false
	if claims.has(c) and claims[c] != for_who and is_instance_valid(claims[c]):
		return false
	return stands(c)


func stands(c: Vector2i) -> bool:
	if solid.has(c):
		return true
	if not Shadow.enabled:
		return false
	if not _shadow.has(c):
		_shadow[c] = Shadow.at((get_viewport() as Viewport).find_world_3d().direct_space_state, c.x + 0.5, c.y + 0.5)
	return _shadow[c]


func claim(c: Vector2i, who: Node) -> void:
	release(who)
	claims[c] = who


func release(who: Node) -> void:
	for k: Vector2i in claims.keys():
		if claims[k] == who or not is_instance_valid(claims[k]):
			claims.erase(k)


## Flood outward from the target once per tick; every Tock then just walks downhill.
func flood(target: Vector3, stamp: int) -> void:
	if stamp == _built_at:
		return
	_built_at = stamp
	_shadow.clear()
	dist.clear()
	goal = cell(target)
	if not stands(goal):
		var best := INF
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var c := goal + Vector2i(dx, dz)
				if stands(c) and not blocked.has(c):
					var d := centre(c).distance_squared_to(Vector3(target.x, 0, target.z))
					if d < best:
						best = d
						goal = c
		if best == INF:
			return
	var q: Array[Vector2i] = [goal]
	dist[goal] = 0
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		var d: int = dist[c]
		if d >= REACH:
			continue
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n := c + o
			if dist.has(n) or blocked.has(n) or not stands(n):
				continue
			if o.x != 0 and o.y != 0 and (blocked.has(c + Vector2i(o.x, 0)) or blocked.has(c + Vector2i(0, o.y)) or not stands(c + Vector2i(o.x, 0)) or not stands(c + Vector2i(0, o.y))):
				continue
			dist[n] = d + 1
			q.append(n)


## Best tile to step to from `from`, moving at most `steps` tiles.
func next(from: Vector2i, steps: int, who: Node) -> Vector2i:
	var c := from
	for s in steps:
		var best := c
		var bd: int = dist.get(c, 9999)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var n := c + Vector2i(dx, dz)
				if n == c or not dist.has(n) or not walkable(n, who):
					continue
				if dist[n] < bd or (dist[n] == bd and best != c and centre(n).distance_squared_to(centre(goal)) < centre(best).distance_squared_to(centre(goal))):
					bd = dist[n]
					best = n
		if best == c:
			break
		c = best
	return c
