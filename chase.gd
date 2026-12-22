class_name Chase
extends Node3D
## The storm chasers: a truck delivers the DOROTHY drum, the twister runs over it and 300 sensors go up.
const COUNT := 300
const STOP_X := 4.0
const LANE := 29.5                                  # between the herd and the crops
const DRUM := Vector3(14.5, 0, LANE)
const HIT := 16.5                                   # the lid opens
const LEAVE := 42.0                                 # sensors start to go up into the cloud
const OVER := 50.0                                  # the last sensor is gone
const BACK_AT := 55.0                               # the truck returns
const END := 100.0
const PARK := Vector3(7, 0, 33)
# walking: [second, place, what to look at while standing there]
const DROP := [[[4.9, Vector3(3.3, 0, 26.9)], [6.1, Vector3(11.8, 0, 26.9)], [8.0, Vector3(11.8, 0, 26.9), DRUM], [9.2, Vector3(3.3, 0, 26.9)]],
	[[4.9, Vector3(3.3, 0, 32.1)], [6.1, Vector3(11.8, 0, 32.1)], [8.0, Vector3(11.8, 0, 32.1), DRUM], [9.2, Vector3(3.3, 0, 32.1)]]]
const SURVEY := [[[61.0, Vector3(7, 0, 30.4)], [67.6, Vector3(-28, 0, 32)], [72.5, Vector3(-28, 0, 32)], [77.5, Vector3(-8, 0, 25.5)], [87.0, Vector3(-8, 0, 25.5)], [89.6, Vector3(7, 0, 30.4)]],
	[[61.4, Vector3(7, 0, 35.6)], [62.6, Vector3(1.5, 0, 35)], [67.8, Vector3(-24, 0, 33)], [72.9, Vector3(-24, 0, 33)], [77.0, Vector3(-12, 0, 25.5)], [87.2, Vector3(-12, 0, 25.5)], [89.2, Vector3(1.5, 0, 34)], [90.1, Vector3(7, 0, 35.6)]]]
var main: Node3D
var hud: Control
var t := -1.0                                       # seconds into the scene, below zero when idle
var next := 14.0
var truck: Node3D
var wheels: Array[Node3D] = []
var crew: Array[Node3D] = []
var drum: Node3D
var lid: Node3D
var dust: Fire
var engine: AudioStreamPlayer
var pips: AudioStreamPlayer
var cloud: MultiMesh
var cloud_node: MultiMeshInstance3D
var seeds: PackedVector4Array = []
var spots: PackedVector3Array = []
var flying := 0
var top_speed := 0.0                                # of the sensors, units a second, smoothed
var miss := 1e6                                     # how close the funnel's foot came to the drum
var runs := 0
var last := Vector3.ZERO
var focus_at := Vector3.ZERO
var focus := 0.0                                    # 0-1, how far the camera moves in on the truck

func _init(m: Node3D) -> void: main = m

func _ready() -> void:
	truck = Node3D.new()
	truck.scale = Vector3.ONE * 1.75
	add_child(truck)
	var red := Color(0.62, 0.05, 0.035)
	var dark := Color(0.05, 0.05, 0.06)
	Props.box(truck, Vector3(5.4, 0.35, 1.9), Vector3(0, 0.75, 0), dark)
	Props.box(truck, Vector3(1.5, 0.75, 1.95), Vector3(1.95, 1.2, 0), red)
	Props.box(truck, Vector3(1.6, 0.75, 1.95), Vector3(0.45, 1.2, 0), red)
	Props.box(truck, Vector3(1.45, 0.75, 1.75), Vector3(0.4, 1.9, 0), dark)
	Props.box(truck, Vector3(1.5, 0.12, 1.85), Vector3(0.4, 2.32, 0), red)
	for z in [-0.92, 0.92]: Props.box(truck, Vector3(2.4, 0.6, 0.12), Vector3(-1.5, 1.2, z), red)
	Props.box(truck, Vector3(1.0, 0.14, 0.3), Vector3(0.4, 2.46, 0), Color(1, 0.55, 0.05), Vector3.ZERO, 3.0)
	Props.tube(truck, 0.02, 0.02, 1.8, Vector3(-0.2, 3.2, 0.7), Color(0.7, 0.7, 0.7))
	Props.tube(truck, 0.1, 0.5, 0.25, Vector3(-0.1, 2.65, -0.5), Color(0.8, 0.8, 0.8), Vector3(0, 0, 35))
	for z in [-0.7, 0.7]:
		Props.box(truck, Vector3(0.06, 0.3, 0.4), Vector3(2.72, 1.25, z), Color(1, 0.95, 0.75), Vector3.ZERO, 7.0)
		Props.box(truck, Vector3(0.06, 0.3, 0.25), Vector3(-2.72, 1.1, z), Color(1, 0.05, 0.03), Vector3.ZERO, 3.0)
	for x in [-1.7, 1.75]:
		for z in [-0.95, 0.95]:
			var w := Node3D.new()
			w.position = Vector3(x, 0.5, z)
			truck.add_child(w)
			Props.tube(w, 0.5, 0.5, 0.32, Vector3.ZERO, Color(0.03, 0.03, 0.03), Vector3(90, 0, 0))
			Props.box(w, Vector3(0.5, 0.14, 0.36), Vector3.ZERO, Color(0.65, 0.65, 0.68))
			wheels.append(w)
	var beam := SpotLight3D.new()
	beam.position = Vector3(2.8, 1.3, 0)
	beam.rotation_degrees = Vector3(-6, -90, 0)
	beam.spot_range = 45
	beam.spot_angle = 28
	beam.light_energy = 14
	beam.light_color = Color(1, 0.93, 0.75)
	truck.add_child(beam)
	Fire.materials()
	dust = Fire.new()
	truck.add_child(dust)
	dust.position = Vector3(-2.8, 0.5, 0)
	var puff := QuadMesh.new()
	puff.size = Vector2(2.2, 2.2)
	dust.smoke = dust.jet(puff, Fire.smoke_mat, 70, 1.8, 0.8, Vector2(1, 3), Fire.curve(0.5, 1.4, 2.6),
		Fire.ramp([0, 0.15, 1], [Color(0.35, 0.2, 0.1, 0), Color(0.42, 0.25, 0.13, 0.6), Color(0.45, 0.28, 0.16, 0)]))
	for shirt in [Color(0.85, 0.85, 0.8), Color(0.15, 0.3, 0.55)]:
		var p := Node3D.new()
		p.scale = Vector3.ONE * 1.6
		add_child(p)
		for z in [-0.17, 0.17]: Props.box(p, Vector3(0.24, 0.85, 0.24), Vector3(0, 0.43, z), Color(0.2, 0.17, 0.12)).name = "Leg%d" % int(z > 0)
		Props.box(p, Vector3(0.36, 0.8, 0.62), Vector3(0, 1.25, 0), shirt)
		for z in [-0.42, 0.42]:
			var arm := Node3D.new()
			arm.name = "Arm%d" % int(z > 0)
			arm.position = Vector3(0, 1.5, z)
			p.add_child(arm)
			Props.box(arm, Vector3(0.7, 0.2, 0.2), Vector3(0.3, 0, 0), shirt)
		Props.ball(p, 0.26, Vector3(0, 1.92, 0), Color(0.85, 0.62, 0.48))
		Props.box(p, Vector3(0.45, 0.14, 0.5), Vector3(0, 2.12, 0), Color(0.35, 0.18, 0.07))
		crew.append(p)
	make_drum()
	var bead := SphereMesh.new()
	bead.radius = 0.34
	bead.height = 0.68
	bead.radial_segments = 8
	bead.rings = 4
	cloud = MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_colors = true
	cloud.mesh = bead
	cloud.instance_count = COUNT
	cloud.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 120, 180))
	spots.resize(COUNT)
	for i in COUNT:
		seeds.append(Vector4(randf(), randf(), randf(), randf()))
		cloud.set_instance_color(i, [Color(0.0, 0.75, 0.12), Color(0.0, 0.35, 1.0), Color(1.0, 0.55, 0.0), Color(1.0, 0.03, 0.02)][i % 4])
	cloud_node = MultiMeshInstance3D.new()
	cloud_node.multimesh = cloud
	cloud_node.material_override = Fire.flame_mat
	cloud_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud_node)
	engine = main.player("engine", true, -80.0)
	pips = main.player("pips", true, -80.0)
	idle()

func make_drum() -> void:
	drum = Node3D.new()
	var steel := Color(0.72, 0.74, 0.78)
	Props.tube(drum, 1.35, 1.35, 2.7, Vector3(0, 1.35, 0), steel)
	for y in [0.15, 1.35, 2.55]: Props.tube(drum, 1.45, 1.45, 0.14, Vector3(0, y, 0), Color(0.25, 0.26, 0.28))
	for i in 8:
		var a := i * TAU / 8.0
		Props.box(drum, Vector3(0.18, 0.18, 0.18), Vector3(cos(a) * 1.4, 2.3, sin(a) * 1.4), Color(1, 0.15, 0.08) if i % 2 else Color(0.2, 1, 0.4), Vector3.ZERO, 4.0)
	for a in [0.0, PI]:
		var l := Label3D.new()
		l.text = "DOROTHY"
		l.font_size = 96
		l.outline_size = 0
		l.pixel_size = 0.0037
		l.modulate = Color(0.7, 0.05, 0.03)
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.position = Vector3(0, 1.85, 1.52).rotated(Vector3.UP, a)
		l.rotation.y = a
		drum.add_child(l)
	lid = Node3D.new()
	lid.position = Vector3(-1.35, 2.72, 0)
	drum.add_child(lid)
	Props.tube(lid, 1.42, 1.3, 0.18, Vector3(1.35, 0, 0), Color(0.5, 0.52, 0.56))
	add_child(drum)

func idle() -> void:
	t = -1.0
	flying = 0
	visible = false
	dust.smoke.emitting = false
	hud.visible = false

func start() -> void:
	if t >= 0.0: return
	if not is_instance_valid(drum) or drum.get_parent() != self: make_drum()
	lid.rotation = Vector3.ZERO
	t = 0.0
	runs += 1
	miss = 1e6
	top_speed = 0.0
	last = Vector3(100, 0, LANE)
	for i in COUNT: cloud.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), DRUM))
	visible = true

func pull() -> float:                               # how strongly the funnel's foot is drawn to the drum
	return smoothstep(11.5, HIT, t) * (1.0 - smoothstep(23.0, 30.0, t)) if t >= 0.0 else 0.0

func tick(delta: float) -> void:
	if t < 0.0:
		if main.time > next: start()
		else: return
	t += delta
	if t > END:
		next = main.time + 60.0
		idle()
		return
	drive(delta)
	walk(delta)
	carry()
	fly(delta)
	if t < 30.0:
		focus = smoothstep(1.5, 4.5, t) * (1.0 - smoothstep(11.0, 15.0, t))
		focus_at = Vector3(7, 9, LANE)
	else:
		focus = smoothstep(56.0, 61.0, t) * (1.0 - smoothstep(88.5, 94.0, t))
		focus_at = Vector3(-26, 7, 28).lerp(Vector3(-9, 7, 24), smoothstep(71.0, 78.0, t))
	var driving := t < 14.5 or (t > BACK_AT and t < 61.0) or (t > 89.5 and t < 96.0)
	engine.volume_db = lerpf(engine.volume_db, -12.0 if driving else -80.0, minf(1.0, delta * (6.0 if driving else 0.8)))
	if t > 38.0 and t - delta <= 38.0:                # a parting shot, so there is something to look at
		for b in main.buildings:
			if b.kind == "Barn" and b.hit < 0.0: main.strike("Barn")
	pips.volume_db = lerpf(-50.0, -17.0, clampf(flying / 60.0, 0.0, 1.0))
	hud.modulate.a = smoothstep(HIT - 1.0, HIT, t) * (1.0 - smoothstep(OVER - 2.0, OVER, t)) + smoothstep(63.0, 64.0, t) * (1.0 - smoothstep(87.0, 88.0, t))
	hud.visible = hud.modulate.a > 0.0

func power() -> float:                              # the twister dies after the release, and a new one forms at the end
	return 1.0 if t < 0.0 else clampf(1.0 - smoothstep(43.0, 54.0, t) + smoothstep(87.0, 98.0, t), 0.0, 1.0)

func drive(delta: float) -> void:
	var p := Vector3(STOP_X, 0, LANE)
	if t < 4.5: p.x += (100.0 - STOP_X) * pow(1.0 - t / 4.5, 2.0)
	elif t > 9.6 and t < BACK_AT:
		var s := pow(t - 9.6, 2.0) * 8.0
		p.x -= minf(s, 200.0)
		p.z += 16.0 * smoothstep(4.0, 60.0, s)      # swings out through the crops
	elif t >= BACK_AT:                              # back from the left, past the barn
		var u := clampf((t - BACK_AT) / 5.5, 0.0, 1.0)
		p = Vector3(lerpf(-105.0, PARK.x, 1.0 - pow(1.0 - u, 2.0)), 0, 0)
		p.z = lerpf(39.0, PARK.z, smoothstep(-48.0, PARK.x, p.x))
		if t > 90.5:
			p.x += pow(t - 90.5, 2.0) * 8.0
			p.z = lerpf(33.0, 28.5, smoothstep(8.0, 18.0, p.x))     # round the fallen wind pump
	var step := p - last
	if step.length() > 25.0: step = Vector3.ZERO      # it went round while nobody was looking
	last = p
	var speed := step.length() / maxf(delta, 0.0001)
	truck.visible = absf(p.x) < 104.0
	if t <= 0.1: truck.rotation.y = PI
	elif step.length() > 0.001:
		var to := atan2(-step.z, step.x)
		truck.rotation.y = to if absf(p.x) > 95.0 else lerp_angle(truck.rotation.y, to, minf(1.0, delta * 8.0))
	truck.position = p + Vector3(0, absf(sin(t * 17.0)) * 0.012 * minf(speed, 30.0), 0)
	truck.rotation.z = -0.07 * (smoothstep(3.0, 4.3, t) * (1.0 - smoothstep(4.4, 4.9, t)) + smoothstep(BACK_AT + 4.2, BACK_AT + 5.3, t) * (1.0 - smoothstep(BACK_AT + 5.4, BACK_AT + 5.9, t))) \
		+ 0.06 * (smoothstep(9.6, 10.0, t) * float(t < 30.0) + smoothstep(90.5, 90.9, t))
	for w in wheels: w.rotate_z(-speed * delta / 0.9)
	dust.smoke.emitting = speed > 3.0 and truck.visible
	engine.pitch_scale = 0.8 + minf(speed, 60.0) * 0.022

func walk(delta: float) -> void:
	for i in 2:
		var p := crew[i]
		var stops: Array = DROP[i] if t < 30.0 else SURVEY[i]
		p.visible = t > stops[0][0] and t < stops[-1][0]
		if not p.visible: continue
		var k := 0
		while k < stops.size() - 2 and t > stops[k + 1][0]: k += 1
		var a: Vector3 = stops[k][1]
		var b: Vector3 = stops[k + 1][1]
		var going: bool = a.distance_to(b) > 0.1
		p.position = a.lerp(b, clampf((t - stops[k][0]) / (stops[k + 1][0] - stops[k][0]), 0.0, 1.0))
		var sight := Vector3(-42, 0, 24) if a.x < -20.0 else Vector3(-13, 0, 14)      # the barn, then the house
		if stops[k + 1].size() > 2: sight = stops[k + 1][2]
		var face: Vector3 = b - a if going else sight - a
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-face.z, face.x) + (0.0 if going else 0.45 * sin(t * 1.3 + i)), minf(1.0, delta * 9.0))
		var fast: bool = a.distance_to(b) / (stops[k + 1][0] - stops[k][0]) > 6.0
		var beat: float = t * (13.0 if fast else 7.5) + i
		if going: p.position.y = absf(sin(beat)) * (0.25 if fast else 0.1)
		for l in 2:
			p.get_node("Leg%d" % l).rotation.z = (0.8 if fast else 0.45) * sin(beat + l * PI) if going else 0.0
			# standing about: one points things out, the other holds his or her head
			p.get_node("Arm%d" % l).rotation.z = 0.0 if t < 30.0 else -1.2 + (0.5 * sin(beat + l * PI) if going else (2.4 if i == 1 else (1.3 + 0.3 * sin(t * 2.0)) * l))

func carry() -> void:
	if not is_instance_valid(drum) or drum.get_parent() != self: return
	var bed := truck.position + Vector3(2.75, 1.65, 0)
	if t < 6.2: drum.position = bed
	else:
		var a := smoothstep(6.2, 7.0, t)
		var b := smoothstep(6.9, 7.7, t)
		drum.position = Vector3(lerpf(STOP_X + 2.75, DRUM.x, a * 0.6 + b * 0.4), 1.65 * (1.0 - b * b), LANE)
	drum.rotation.z = -0.25 * sin(PI * smoothstep(6.2, 7.7, t))
	if t > 12.0: drum.position += Vector3(sin(t * 40.0), 0, cos(t * 33.0)) * 0.06 * smoothstep(12.0, HIT, t)
	lid.rotation.z = 2.2 * smoothstep(HIT - 0.6, HIT, t)
	if t > 23.5:                                    # empty: the twister may have it
		var at := drum.position
		remove_child(drum)
		drum.name = "Drum"
		main.launch(drum, at, 1.0)
		main.herd[-1].stay = 60.0                   # stays up until the twister dies, then turns up in the field

func fly(delta: float) -> void:
	cloud_node.visible = t < OVER
	if t < HIT - 1.0: return
	if t > OVER:
		flying = 0
		return
	if t < 23.0: miss = minf(miss, main.centre(0.0).distance_to(Vector2(DRUM.x, DRUM.z)))
	flying = 0
	var fastest := 0.0
	for i in COUNT:
		var s := seeds[i]
		var age := t - HIT - 5.5 * i / COUNT
		if age < 0.0: continue
		flying += 1
		var e := smoothstep(0.0, 3.2, age)
		var y := 3.0 + 45.0 * (0.5 - 0.5 * cos(age * (0.16 + 0.14 * s.x) + s.y * 1.5)) + 2.0 * sin(age * 2.0 + s.w * 20.0)
		y += pow(maxf(0.0, t - LEAVE - s.z * 2.0), 2.0) * 1.6
		y = lerpf(2.7 + 7.0 * smoothstep(0.0, 1.0, age), y, e)
		var r: float = main.radius(y) * (1.08 + 0.5 * s.z * s.z) + 0.8
		var a := s.w * TAU - age * (2.6 - 1.3 * s.z)
		var c: Vector2 = main.centre(y)
		var orbit := Vector3(c.x + cos(a) * r, y, c.y + sin(a) * r)
		var p := Vector3(DRUM.x + (s.x - 0.5) * 3.0 * age, y, DRUM.z + (s.z - 0.5) * 3.0 * age).lerp(orbit, e)
		if age > delta * 2.0 and t < LEAVE: fastest = maxf(fastest, p.distance_to(spots[i]) / maxf(delta, 0.0001))
		spots[i] = p
		var blink := 0.75 + 0.45 * float(fmod(age * 1.6 + s.x, 1.0) < 0.35)
		cloud.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * blink), p))
	if t < LEAVE: top_speed = lerpf(top_speed, fastest, minf(1.0, delta * 2.0))
