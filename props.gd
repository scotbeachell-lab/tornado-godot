class_name Props
## Everything solid is built from primitives here; no model files.
static var mats := {}

static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var k := [c, glow]
	if not mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		mats[k] = m
	return mats[k]

static func put(to: Node3D, mesh: Mesh, at: Vector3, c: Color, turn := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = at
	i.rotation_degrees = turn
	i.material_override = mat(c, glow)
	to.add_child(i)
	return i

static func box(to: Node3D, s: Vector3, at: Vector3, c: Color, turn := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = s
	return put(to, m, at, c, turn, glow)

static func tube(to: Node3D, r0: float, r1: float, h: float, at: Vector3, c: Color, turn := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = 20
	return put(to, m, at, c, turn)

static func ball(to: Node3D, r: float, at: Vector3, c: Color, squash := 1.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = 2.0 * r * squash
	m.radial_segments = 14
	m.rings = 7
	return put(to, m, at, c)

static func roof(to: Node3D, s: Vector3, at: Vector3, c: Color) -> void:
	var m := PrismMesh.new()
	m.size = s
	put(to, m, at, c)

static func cow() -> Node3D:
	var n := Node3D.new()
	var w := Color(0.95, 0.93, 0.9)
	var b := Color(0.05, 0.05, 0.06)
	var pink := Color(0.9, 0.55, 0.55)
	box(n, Vector3(3.0, 1.5, 1.3), Vector3.ZERO, w)
	box(n, Vector3(1.0, 0.9, 1.34), Vector3(-0.5, 0.2, 0), b)
	box(n, Vector3(0.6, 0.7, 1.34), Vector3(0.9, -0.2, 0), b)
	box(n, Vector3(0.7, 0.05, 0.8), Vector3(0.6, 0.76, 0.1), b)
	box(n, Vector3(1.1, 0.8, 0.8), Vector3(1.9, 0.75, 0), w)
	box(n, Vector3(0.35, 0.55, 0.84), Vector3(2.45, 0.65, 0), pink)
	for z in [-1, 1]:
		box(n, Vector3(0.12, 0.35, 0.12), Vector3(1.65, 1.3, z * 0.28), Color(0.8, 0.75, 0.6))
		box(n, Vector3(0.2, 0.2, 0.4), Vector3(1.55, 0.95, z * 0.55), b)
		box(n, Vector3(0.14, 0.16, 0.06), Vector3(2.1, 0.9, z * 0.41), b)
		for x in [-1.2, 1.15]:
			box(n, Vector3(0.35, 1.2, 0.35), Vector3(x, -1.2, z * 0.42), w)
			box(n, Vector3(0.38, 0.25, 0.38), Vector3(x, -1.8, z * 0.42), b)
	box(n, Vector3(0.6, 0.35, 0.6), Vector3(-0.6, -0.9, 0), pink)
	box(n, Vector3(0.1, 1.2, 0.1), Vector3(-1.65, 0.1, 0), w, Vector3(0, 0, -20))
	return n

static func legs(n: Node3D, x: float, z: float, top: float, h: float, w: float, c: Color, hoof: Color) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(n, Vector3(w, h, w), Vector3(sx * x, top - h / 2.0, sz * z), c)
			box(n, Vector3(w * 1.1, 0.2, w * 1.1), Vector3(sx * x, top - h + 0.1, sz * z), hoof)

static func pig() -> Node3D:
	var n := Node3D.new()
	var p := Color(0.95, 0.55, 0.56)
	var d := Color(0.75, 0.33, 0.36)
	box(n, Vector3(2.3, 1.25, 1.2), Vector3.ZERO, p)
	box(n, Vector3(0.9, 0.95, 0.95), Vector3(1.4, 0.2, 0), p)
	box(n, Vector3(0.3, 0.4, 0.5), Vector3(1.95, 0.05, 0), d)
	box(n, Vector3(0.12, 0.35, 0.12), Vector3(-1.2, 0.45, 0), d, Vector3(0, 0, 35))
	for z in [-1, 1]:
		box(n, Vector3(0.15, 0.4, 0.3), Vector3(1.2, 0.8, z * 0.32), d, Vector3(0, 0, -20))
		box(n, Vector3(0.12, 0.14, 0.05), Vector3(1.6, 0.4, z * 0.48), Color(0.04, 0.03, 0.03))
	legs(n, 0.8, 0.38, -0.5, 0.75, 0.32, p, d)
	return n

static func sheep() -> Node3D:
	var n := Node3D.new()
	var w := Color(0.92, 0.9, 0.84)
	var b := Color(0.08, 0.07, 0.07)
	for q in [[0, 0.1, 0, 1.0], [-0.75, 0.1, 0.2, 0.8], [0.75, 0.15, -0.1, 0.82], [-0.3, 0.45, -0.3, 0.75], [0.35, 0.45, 0.3, 0.75], [-1.3, 0.2, 0, 0.35]]:
		ball(n, q[3], Vector3(q[0], q[1], q[2]), w, 0.9)
	box(n, Vector3(0.85, 0.6, 0.55), Vector3(1.6, 0.55, 0), b, Vector3(0, 0, -15))
	ball(n, 0.38, Vector3(1.35, 0.95, 0), w)
	for z in [-1, 1]:
		box(n, Vector3(0.2, 0.15, 0.4), Vector3(1.35, 0.7, z * 0.42), b)
		box(n, Vector3(0.12, 0.12, 0.05), Vector3(1.75, 0.68, z * 0.29), Color(0.95, 0.9, 0.6))
	legs(n, 0.6, 0.4, -0.5, 0.95, 0.26, b, b)
	return n

static func horse() -> Node3D:
	var n := Node3D.new()
	var c: Color = [Color(0.38, 0.17, 0.07), Color(0.62, 0.42, 0.2), Color(0.8, 0.78, 0.74)].pick_random()
	var m := Color(0.08, 0.05, 0.04)
	box(n, Vector3(3.0, 1.3, 1.1), Vector3.ZERO, c)
	box(n, Vector3(0.75, 1.9, 0.6), Vector3(1.65, 1.1, 0), c, Vector3(0, 0, -32))
	box(n, Vector3(0.25, 1.9, 0.2), Vector3(1.3, 1.3, 0), m, Vector3(0, 0, -32))
	box(n, Vector3(1.3, 0.6, 0.55), Vector3(2.5, 1.75, 0), c, Vector3(0, 0, -22))
	box(n, Vector3(0.3, 1.5, 0.3), Vector3(-1.7, -0.1, 0), m, Vector3(0, 0, -15))
	for z in [-1, 1]:
		box(n, Vector3(0.15, 0.4, 0.14), Vector3(2.0, 2.25, z * 0.18), c)
		box(n, Vector3(0.14, 0.14, 0.05), Vector3(2.4, 1.9, z * 0.28), m)
	legs(n, 1.2, 0.36, -0.5, 2.1, 0.32, c, m)
	return n

static func chicken() -> Node3D:
	var n := Node3D.new()
	var w: Color = [Color(0.95, 0.93, 0.88), Color(0.55, 0.24, 0.08)].pick_random()
	var o := Color(0.95, 0.55, 0.08)
	var r := Color(0.85, 0.06, 0.04)
	ball(n, 0.65, Vector3.ZERO, w, 0.9)
	box(n, Vector3(0.7, 0.6, 0.3), Vector3(-0.65, 0.35, 0), w, Vector3(0, 0, -35))
	box(n, Vector3(0.4, 0.8, 0.4), Vector3(0.55, 0.65, 0), w)
	box(n, Vector3(0.35, 0.22, 0.1), Vector3(0.52, 1.15, 0), r)
	box(n, Vector3(0.3, 0.14, 0.16), Vector3(0.88, 0.75, 0), o)
	box(n, Vector3(0.1, 0.22, 0.12), Vector3(0.78, 0.52, 0), r)
	for z in [-1, 1]:
		box(n, Vector3(0.7, 0.4, 0.12), Vector3(-0.05, 0.05, z * 0.62), w, Vector3(0, z * 12, -10))
		box(n, Vector3(0.08, 0.08, 0.04), Vector3(0.62, 0.85, z * 0.21), Color(0.03, 0.03, 0.03))
		box(n, Vector3(0.09, 0.5, 0.09), Vector3(0, -0.7, z * 0.24), o)
		box(n, Vector3(0.35, 0.06, 0.26), Vector3(0.08, -0.92, z * 0.24), o)
	return n

static func house() -> Node3D:
	var n := Node3D.new()
	box(n, Vector3(4, 2.6, 3.2), Vector3.ZERO, Color(0.75, 0.22, 0.16))
	roof(n, Vector3(5, 1.9, 3.8), Vector3(0, 2.25, 0), Color(0.25, 0.13, 0.11))
	box(n, Vector3(0.5, 1.5, 0.5), Vector3(1.2, 2.7, 0.4), Color(0.5, 0.3, 0.25))
	for z in [-1.62, 1.62]:
		box(n, Vector3(0.8, 0.8, 0.05), Vector3(-1.1, 0.2, z), Color(1, 0.8, 0.35), Vector3.ZERO, 2.0)
		box(n, Vector3(0.8, 1.6, 0.05), Vector3(0.7, -0.5, z), Color(0.9, 0.88, 0.8))
	var l := Node3D.new()                           # it landed on somebody
	l.name = "Legs"
	l.visible = false
	n.add_child(l)
	for x in [-0.45, 0.0]:
		for i in 5: box(l, Vector3(0.24, 0.22, 0.24), Vector3(x - 0.3, -1.05, 1.75 + i * 0.24), Color(0.9, 0.9, 0.9) if i % 2 else Color(0.06, 0.06, 0.07))
		box(l, Vector3(0.28, 0.6, 0.3), Vector3(x - 0.3, -0.9, 3.0), Color(0.95, 0.02, 0.05), Vector3.ZERO, 0.6)
	return n

static func car() -> Node3D:
	var n := Node3D.new()
	var c := Color(0.12, 0.5, 0.75)
	box(n, Vector3(4.2, 0.8, 1.8), Vector3.ZERO, c)
	box(n, Vector3(2.1, 0.8, 1.6), Vector3(-0.2, 0.75, 0), Color(0.08, 0.1, 0.13))
	box(n, Vector3(1.9, 0.1, 1.6), Vector3(-0.2, 1.17, 0), c)
	for z in [-0.6, 0.6]:
		box(n, Vector3(0.06, 0.3, 0.4), Vector3(2.12, 0.1, z), Color(1, 0.95, 0.7), Vector3.ZERO, 6.0)
		box(n, Vector3(0.06, 0.25, 0.4), Vector3(-2.12, 0.1, z), Color(1, 0.08, 0.05), Vector3.ZERO, 3.0)
	for x in [-1.3, 1.3]:
		for z in [-0.9, 0.9]:
			tube(n, 0.45, 0.45, 0.3, Vector3(x, -0.4, z), Color(0.04, 0.04, 0.04), Vector3(90, 0, 0))
	return n

static func tree(s := 1.0) -> Node3D:
	var n := Node3D.new()
	var t := Node3D.new()
	t.scale = Vector3.ONE * s
	n.add_child(t)
	tube(t, 0.45, 0.25, 4.0, Vector3(0, 0, 0), Color(0.24, 0.14, 0.08))
	for b in [[0, 3.2, 0, 1.8], [-1.2, 2.5, 0.3, 1.3], [1.2, 2.6, -0.3, 1.4], [0.2, 2.6, 1.0, 1.2], [0, 2.7, -1.1, 1.2]]:
		ball(t, b[3], Vector3(b[0], b[1], b[2]), Color(0.12, 0.27, 0.07), 0.85)
	return n

static func plank() -> Node3D:
	var n := Node3D.new()
	box(n, Vector3(4.2, 0.16, 0.7), Vector3.ZERO, Color(0.55, 0.35, 0.18))
	return n

static func farm(root: Node3D) -> Node3D:
	# left: barn and silo
	var red := Color(0.33, 0.06, 0.045)
	var b := Node3D.new()
	b.name = "Barn"
	b.set_meta("yaw", deg_to_rad(28))
	b.position = Vector3(-43, 0, 26)
	b.rotation_degrees.y = 28
	root.add_child(b)
	box(b, Vector3(9, 6, 13), Vector3(0, 3, 0), red)
	roof(b, Vector3(10.4, 4.6, 14), Vector3(0, 8.3, 0), Color(0.09, 0.07, 0.08))
	box(b, Vector3(3.6, 4, 0.1), Vector3(0, 2, 6.55), Color(0.75, 0.7, 0.62))
	box(b, Vector3(3.1, 3.5, 0.14), Vector3(0, 1.8, 6.56), red)
	box(b, Vector3(4.6, 0.3, 0.16), Vector3(0, 1.8, 6.6), Color(0.75, 0.7, 0.62), Vector3(0, 0, 48))
	box(b, Vector3(4.6, 0.3, 0.16), Vector3(0, 1.8, 6.6), Color(0.75, 0.7, 0.62), Vector3(0, 0, -48))
	box(b, Vector3(1.3, 1.3, 0.1), Vector3(0, 7.2, 6.99), Color(1, 0.75, 0.3), Vector3.ZERO, 2.5)
	for z in [-3.0, 2.0]:
		box(b, Vector3(0.1, 1.2, 1.4), Vector3(4.55, 3.4, z), Color(1, 0.75, 0.3), Vector3.ZERO, 2.5)
	var silo := Node3D.new()
	silo.name = "Silo"
	silo.position = Vector3(-36, 0, 26)
	root.add_child(silo)
	tube(silo, 2.4, 2.4, 13, Vector3(0, 6.5, 0), Color(0.38, 0.38, 0.42))
	ball(silo, 2.45, Vector3(0, 13, 0), Color(0.5, 0.5, 0.55)).name = "Dome"
	# right: wind pump, tree, fence
	var pump := Node3D.new()
	pump.name = "Pump"
	pump.position = Vector3(33, 0, 34)
	root.add_child(pump)
	var steel := Color(0.16, 0.16, 0.18)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		tube(pump, 0.12, 0.09, 13.1, Vector3(q.x * 0.9, 6.5, q.y * 0.9), steel, Vector3(-q.y * 6.0, 0, q.x * 6.0))
	for y in [2.5, 5.5, 8.5]:
		var s: float = 3.0 - y * 0.2
		box(pump, Vector3(s, 0.12, s), Vector3(0, y, 0), steel)
	var fan := Node3D.new()
	fan.position = Vector3(0, 13.2, 1.0)
	pump.add_child(fan)
	for i in 12:
		var arm := Node3D.new()
		arm.rotation_degrees.z = i * 30
		fan.add_child(arm)
		box(arm, Vector3(0.6, 1.9, 0.05), Vector3(0, 1.75, 0), Color(0.42, 0.42, 0.45), Vector3(0, 25, 0))
	box(pump, Vector3(0.05, 1.3, 2.4), Vector3(0, 13.2, -2), Color(0.5, 0.12, 0.08))
	var t := tree(2.3)
	t.name = "BigTree"
	t.position = Vector3(43, 4, 24)
	root.add_child(t)
	for i in 14:
		var x := 27.0 + i * 3.0
		box(root, Vector3(0.25, 1.7, 0.25), Vector3(x, 0.8, 46), Color(0.3, 0.2, 0.12))
		if i < 13:
			for y in [0.7, 1.3]:
				box(root, Vector3(3.0, 0.18, 0.1), Vector3(x + 1.5, y, 46), Color(0.3, 0.2, 0.12))
	return fan
