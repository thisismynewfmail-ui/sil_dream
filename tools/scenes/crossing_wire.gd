extends RefCounted
## Section Two as a line drawing, after reference image 3. +Z faces the viewer. Metres, before scaling.

var v := PackedVector3Array()
var o := PackedFloat32Array()
var _n := 0.0


func l(a: Vector3, b: Vector3) -> void:
	v.append_array([a, b])
	o.append_array([_n, _n])


func poly(p: Array, close := true) -> void:
	for i in p.size() - (0 if close else 1):
		l(p[i], p[(i + 1) % p.size()])


func ring(c: Vector3, u: Vector3, w: Vector3, n := 28, a0 := 0.0, a1 := TAU) -> void:
	var p := []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + u * cos(a) + w * sin(a))
	poly(p, false)


func box(x: float, y0: float, y1: float, z0: float, z1: float) -> void:
	for y: float in [y0, y1]:
		poly([Vector3(-x, y, z0), Vector3(x, y, z0), Vector3(x, y, z1), Vector3(-x, y, z1)])
	for q: Vector2 in [Vector2(-x, z0), Vector2(x, z0), Vector2(x, z1), Vector2(-x, z1)]:
		l(Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y))


func column(t: Transform3D, r: float, h: float) -> void:
	for y: float in [0.0, 0.25, h * 0.33, h * 0.66, h - 0.25, h]:
		ring(t * Vector3(0, y, 0), t.basis.x * r, t.basis.z * r, 14)
	for i in 14:
		var a := TAU * i / 14.0
		l(t * Vector3(cos(a) * r, 0, sin(a) * r), t * Vector3(cos(a) * r, h, sin(a) * r))


func arm(yaw: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	for i in 6:
		l(t * Vector3(-5 + 2 * i, 0, 7), t * Vector3(-5 + 2 * i, 0, -64))
	for i in 36:
		l(t * Vector3(-5, 0, 7 - 2 * i), t * Vector3(5, 0, 7 - 2 * i))
	for x: float in [-5.0, 5.0]:
		l(t * Vector3(x, -1, 7), t * Vector3(x, -1, -64))
		for i in 36:
			l(t * Vector3(x, 0, 7 - 2 * i), t * Vector3(x, -1, 7 - 2 * i))
	_n += 0.10
	for i in 12:
		var z := -9.0 - 4.8 * i
		for x: float in [-4.2, 4.2]:
			for d: float in [-0.25, 0.25]:
				l(t * Vector3(x + d, 0, z), t * Vector3(x + d, 4.2, z))
		for r: float in [3.95, 4.45]:
			ring(t * Vector3(0, 4.2, z), t.basis.x * r, Vector3.UP * r, 18, 0.0, PI)


func build() -> ArrayMesh:
	arm(deg_to_rad(52))
	_n = 0.05
	arm(deg_to_rad(-52))
	_n = 0.30
	for i in 10:                                   # the stairs to the globe
		box(1.9 - 0.045 * i, 0.55 * i, 0.55 * (i + 1), 5.0 - 0.95 * i, 5.0 - 0.95 * (i + 1))
	_n = 0.45
	var c := Vector3(0, 9.2, -6.0)
	for i in 8:
		var a := PI * i / 8.0
		ring(c, Vector3(cos(a), 0, sin(a)) * 3.4, Vector3.UP * 3.4, 36)
	for i in range(1, 8):
		var y := cos(PI * i / 8.0) * 3.4
		ring(c + Vector3(0, y, 0), Vector3.RIGHT * sin(PI * i / 8.0) * 3.4, Vector3.BACK * sin(PI * i / 8.0) * 3.4, 36)
	_n = 0.60
	column(Transform3D(Basis(), Vector3(-9.5, 0, 0)), 0.75, 8.6)
	c = Vector3(-9.5, 12.0, 0)
	ring(c, Vector3.RIGHT * 2.1, Vector3.UP * 2.1, 40)
	ring(c, Vector3.RIGHT * 1.9, Vector3.UP * 1.9, 40)
	for i in 24:                                   # flames, each leaning the way the wind would, if there were any
		var a := TAU * i / 24.0
		var p := func(r: float, da: float) -> Vector3: return c + Vector3(cos(a + da) * r, sin(a + da) * r, 0)
		poly([p.call(2.1, -0.12), p.call(2.9, -0.10), p.call(3.9 if i % 2 else 3.4, 0.10), p.call(2.9, 0.06), p.call(2.1, 0.12)], false)
	for s: float in [-1.0, 1.0]:                   # it is already awake
		ring(c + Vector3(0.72 * s, 0.42, 0.25), Vector3.RIGHT * 0.42, Vector3.UP * 0.17, 14)
		ring(c + Vector3(0.72 * s, 0.42, 0.28), Vector3.RIGHT * 0.12, Vector3.UP * 0.12, 8)
		ring(c + Vector3(0.70 * s, 0.52, 0.2), Vector3.RIGHT * 0.58, Vector3.UP * 0.30, 10, 0.3, PI - 0.3)
	poly([c + Vector3(-0.12, 0.45, 0.3), c + Vector3(-0.34, -0.42, 0.5), c + Vector3(0, -0.55, 0.6), c + Vector3(0.34, -0.42, 0.5), c + Vector3(0.12, 0.45, 0.3)], false)
	ring(c + Vector3(0, -0.98, 0.25), Vector3.RIGHT * 0.52, Vector3.UP * 0.14, 14)
	l(c + Vector3(-0.56, -0.95, 0.25), c + Vector3(0.56, -1.02, 0.25))
	_n = 0.80
	var t := Transform3D(Basis(Vector3.BACK, deg_to_rad(-13)), Vector3(8.6, 0, 0))
	column(t, 0.75, 8.2)
	c = t * Vector3(0, 10.5, 0)
	var u := t.basis.x * 2.4
	var w := t.basis.y * 2.4
	ring(c, u, w, 34, deg_to_rad(78), deg_to_rad(380))      # a bite out of the rim, where the hour got loose
	ring(c, u * 0.86, w * 0.86, 34, deg_to_rad(66), deg_to_rad(392))
	var runes := [[0, 1, .5, .8], [0, 1, 1, .5], [0, .5, 1, 1], [0, 0, 1, 1], [.5, 0, .5, 1], [0, .7, .8, .3]]
	for i in 12:
		var a := TAU * i / 12.0
		var rc := c + (u * cos(a) + w * sin(a)) * 0.68
		var q := func(x: float, y: float) -> Vector3: return rc + t.basis.x * (x - 0.5) * 0.36 + t.basis.y * (y - 0.5) * 0.46
		l(q.call(.2, 0), q.call(.2, 1))
		var r: Array = runes[i % 6]
		l(q.call(r[0] * .8 + .2, r[1]), q.call(r[2] * .8 + .2, r[3]))
		var r2: Array = runes[(i * 5 + 2) % 6]
		l(q.call(r2[2] * .8, r2[1]), q.call(r2[0] * .8 + .2, r2[3]))
	for h: Vector2 in [Vector2(1.9, 0.55), Vector2(0.35, 0.42), Vector2(-0.12, 0.62)]:
		l(c, c + (u * cos(h.x) + w * sin(h.x)) * h.y)
	_n = 0.95
	for k: Vector3 in [Vector3(-15.5, 1.6, 3.0), Vector3(-14.9, 1.9, 3.0)]:      # two keys, still falling
		ring(k, Vector3.RIGHT * 0.34, Vector3.UP * 0.34, 12)
		l(k + Vector3(-0.34, 0.05, 0), k + Vector3(-1.5, 0.35, 0))
		l(k + Vector3(-1.4, 0.32, 0), k + Vector3(-1.45, 0.0, 0))
	var col := PackedColorArray()
	for x in o:
		col.append(Color(1, 1, 1, x))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	return m
