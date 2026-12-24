extends Node3D
## TORNADO for the PC: a remake of the Commodore 64 demo.
const H := 58.0
const FLASH := [1, 1, 2, 2, 2, 1, 1, 0, 0, 1, 2, 1, 1, 0, 1, 0, 0]   # the C64 flicker, at 50 Hz
const MAX_THINGS := 60
const HERD := 18                                    # waiting in the field
const AIRBORNE := 12                                # most picked up at a time

var time := 0.0
var flash := 0.0
var flash_at := -10.0
var next_strike := 3.0
var strikes := 0
var fires: Array[Fire] = []
var buildings: Array[Dictionary] = []
var patches: Array[Dictionary] = []
var burnable: Array[ShaderMaterial] = []            # the two shaders that know about scorched ground
var crackle: AudioStreamPlayer
var most_fires := 0
var wrecked := 0
var rebuilt := 0
var flung := 0
var nearest_exit := 1e6
var hits: PackedStringArray = []
var look_from := -1.0                               # --look=a,b: C64 look between these seconds
var look_to := -1.0
var storm: ShaderMaterial
var timed: Array[ShaderMaterial] = []
var sky_mat: ShaderMaterial
var env: Environment
var cam: Camera3D
var fan: Node3D
var big_tree: Node3D
var bolt: MeshInstance3D
var bolt_light: OmniLight3D
var things: Array[Dictionary] = []
var herd: Array[Dictionary] = []
var next_pick := 2.0
var picked := 0
var top_speed := 0.0
var herd_test := false
var quick := false
var chase: Chase
var lure := Vector2.ZERO                           # shift of the funnel's foot, see rope.gdshaderinc
var hd: AudioStreamPlayer
var sid: AudioStreamPlayer
var thunder: AudioStreamPlayer
var c64: ColorRect
var border: ColorRect
var c64_layer: CanvasLayer
var help: Label
var laptop: Control
var power := 1.0                                    # life of the twister, 0-1
var wind: AudioStreamPlayer
var landed := 0
var yaw := 0.0
var pitch := 0.0
var dist := 112.0
var touched := -100.0
var retro := false
var muted := false
var shot := ""
var shot_at := 0.0
var bench := false
var frames := 0
var bench_from := 0

func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():             # the video is captured with a fixed seed
		if a.begins_with("--seed="): seed(int(a.substr(7)))
	var tex := make_noise()
	storm = shader("storm")
	storm.set_shader_parameter("noise", tex)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var pass_node := MeshInstance3D.new()
	pass_node.mesh = quad
	pass_node.material_override = storm
	pass_node.extra_cull_margin = 16000.0
	add_child(pass_node)

	cam = Camera3D.new()
	cam.fov = 40
	cam.far = 1500
	add_child(cam)
	cam.make_current()

	sky_mat = shader("sky")
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 3.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()             # same side as the light on the funnel
	key.look_at_from_position(Vector3(-75, 45, 55), Vector3.ZERO)
	key.light_color = Color(1.0, 0.84, 0.7)
	key.light_energy = 1.1
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 220
	add_child(key)
	var back := DirectionalLight3D.new()            # low sun behind
	back.look_at_from_position(Vector3(45, 12, -100), Vector3.ZERO)
	back.light_color = Color(1.0, 0.5, 0.2)
	back.light_energy = 1.0
	add_child(back)

	var ground := PlaneMesh.new()
	ground.size = Vector2(2400, 2400)
	var field := shader("field", false)
	field.set_shader_parameter("noise", tex)
	burnable.append(field)
	var g := MeshInstance3D.new()
	g.mesh = ground
	g.material_override = field
	add_child(g)
	fan = Props.farm(self)
	big_tree = get_node("BigTree")
	for b in [["Barn", 9.5], ["Silo", 14.5], ["Pump", 13.5], ["BigTree", 9.0]]:
		buildings.append({kind = b[0], node = get_node(b[0]), top = b[1], hit = -1.0, fallen = false, parts = [], fire = null})
	for i in 8: patches.append({at = Vector3.ZERO, age = 0.0, state = 0.0, r = 0.0, fire = null})
	make_crops()
	make_chaff()
	make_debris()
	for i in HERD: settle(true)

	bolt = MeshInstance3D.new()
	bolt.material_override = Props.mat(Color(0.75, 0.82, 1.0), 14.0)
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	bolt_light = OmniLight3D.new()
	bolt_light.omni_range = 260
	bolt_light.omni_attenuation = 0.6
	bolt_light.light_color = Color(0.7, 0.8, 1.0)
	add_child(bolt_light)

	make_overlay()
	hd = player("tune_hd", true, 0.0)
	sid = player("tune_sid", true, -80.0)
	wind = player("wind", true, -11.0)
	crackle = player("fire", true, -40.0)
	chase = Chase.new(self)
	chase.hud = laptop
	laptop.chase = chase
	add_child(chase)
	thunder = player("thunder", false, -2.0)
	read_args()

func shader(file: String, uses_time := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	if uses_time: timed.append(m)
	return m

func player(file: String, loop: bool, db: float) -> AudioStreamPlayer:
	var s: AudioStreamWAV = load("res://audio/%s.wav" % file)
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	if loop: p.play()
	return p

func make_noise() -> ImageTexture3D:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.045
	n.fractal_octaves = 4
	var im := n.get_seamless_image_3d(64, 64, 64)
	for i in im: i.convert(Image.FORMAT_L8)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_L8, 64, 64, 64, false, im)
	return t

func make_crops() -> void:
	var blade := QuadMesh.new()
	blade.size = Vector2(0.07, 1.3)
	blade.center_offset = Vector3(0, 0.65, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	mm.instance_count = 110000
	for i in mm.instance_count:
		var z := 30.0 + 72.0 * randf()
		var row := roundf(randf_range(-62, 62) / 4.0537) * 4.0537 + 1.0134     # on the ridges of field.gdshader
		var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.6, 1.25))
		mm.set_instance_transform(i, Transform3D(b, Vector3(row + randfn(0, 0.45), 0, z)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = shader("crop")
	burnable.append(n.material_override)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func make_chaff() -> void:
	var bit := BoxMesh.new()
	bit.size = Vector3(0.9, 0.08, 0.25)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bit
	mm.instance_count = 2200
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	mm.custom_aabb = AABB(Vector3(-70, -5, -70), Vector3(140, 80, 140))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = shader("chaff")
	add_child(n)

func make_debris() -> void:
	# angle, speed, orbit and height come from the C64 sprite tables
	var makers := [Props.cow, Props.house, Props.car, Props.tree, Props.plank, Props.plank, Props.plank, Props.plank]
	var ang := [0, 40, 90, 130, 170, 210, 20, 235]
	var vel := [5, 4, 6, 4, 9, 7, 11, 8]
	var orbit := [1, 2, 1, 2, 0, 1, 0, 2]
	var line := [20, 33, 46, 10, 30, 52, 42, 50]
	# where each comes to rest when the twister dies: x, z, height of its middle, and how it lies
	var rest := [[7, 21, 1.93, Vector3(0, 0.6, 0)], [-13, 16, 1.25, Vector3(0.05, 0.3, 0.10)], [19, 17, 1.15, Vector3(PI, 0.5, 0.06)], [-24, 9, 0.7, Vector3(0, 0.7, PI / 2.0)],
		[-2, 12, 0.2, Vector3(0, 0.4, 0.05)], [-7, 24, 0.2, Vector3(0, 2.0, 0.03)], [13, 25, 0.2, Vector3(0, 1.2, 0)], [27, 24, 0.3, Vector3(0.1, 2.6, 0)]]
	for i in 8:
		throw(makers[i].call(), ang[i] / 256.0 * TAU, vel[i] * 0.16, [15.0, 21.0, 28.0][orbit[i]], H * (1.0 - (line[i] + 6) / 78.0), 2.1 if i == 0 else 1.4)
		var d: Dictionary = things[-1]
		d.rest = Vector3(rest[i][0], rest[i][2] * d.s, rest[i][1])
		d.lie = Basis.from_euler(rest[i][3])

func throw(n: Node3D, a: float, v: float, r: float, y: float, s: float) -> void:
	add_child(n)
	n.scale = Vector3.ONE * s
	things.append({n = n, a = a, v = v, r = r, y = y, s = s, born = time, ax = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(), sp = randf_range(0.8, 2.2),
		k = 1.0 if power > 0.5 else 0.0, lag = randf_range(0.2, 0.55), rest = Vector3(randf_range(-30, 30), 1.93 * s, randf_range(-8, 27)), lie = Basis(Vector3.UP, randf() * TAU)})

func settle(at_start: bool) -> void:                # put a random animal or tree in the field
	var kinds := [[Props.cow, 1.93, 1.5], [Props.pig, 1.25, 1.5], [Props.sheep, 1.45, 1.5], [Props.horse, 2.6, 1.5],
		[Props.chicken, 0.95, 1.5], [Props.tree, 2.0, 1.7], [Props.tree, 2.0, 1.3]]
	var k: Array = kinds.pick_random()
	var spot := Vector3.ZERO
	for tries in 60:
		spot = Vector3(randf_range(-56, 56), 0, randf_range(-32, 27))
		var free := Vector2(spot.x, spot.z).length() > 17.0
		for o in [Vector3(-41, 0, 26), Vector3(43, 0, 24), Vector3(33, 0, 34)]:
			if spot.distance_to(o) < 13.0: free = false
		for d in herd:
			if not d.up and spot.distance_to(d.spot) < 7.0: free = false
		if free: break
	var n: Node3D = k[0].call()
	add_child(n)
	var s: float = k[2] * randf_range(0.85, 1.2)
	var is_tree: bool = k[0] == Props.tree
	var from := spot
	if not at_start and not is_tree: from = Vector3(signf(spot.x) * 92.0, 0, spot.z)      # walks in from the side
	herd.append({n = n, s = s, foot = k[1] * s, tree = is_tree, spot = spot, at = from, yaw = randf() * TAU, up = false, burn = -1.0, parts = [], panic = 0.0,
		grow = 1.0 if at_start or not is_tree else 0.0, seed = randf() * 100.0, axis = Vector3(randfn(0, 1), randfn(0, 0.4), randfn(0, 1)).normalized()})

func come_down(d: Dictionary) -> void:              # the twister has lost its grip
	var p: Vector3 = d.n.position
	var animal: bool = not d.tree and not d.has("piece")
	var to := Vector3(clampf(p.x + randfn(0, 6), -30, 40), d.foot, clampf(p.z + randfn(0, 6), -25, 27))
	if to.x > -20.0 and to.x < 4.0 and to.z > 10.0: to.z = randf_range(-20, 8)       # keep the view of the house clear
	var lie := Basis(Vector3.UP, d.yaw)
	if d.tree:
		to.y = 0.7 * d.s
		lie = lie * Basis(Vector3.BACK, PI / 2.0)
	elif d.n.name == "Drum":
		to = Vector3(-3, 1.4, 26)
		lie = Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, PI / 2.0)
	elif not animal: to.y = 0.4
	d["drop"] = {from = p, to = to, age = 0.0, time = randf_range(1.8, 3.4), q = Quaternion(d.n.transform.basis.orthonormalized()), lie = Quaternion(lie)}

func pick_up() -> void:                             # the twister takes one, at random
	if power < 0.9: return
	var ready := []
	var flying := 0
	for d in herd:
		if d.up: flying += int(not d.has("piece"))
		elif d.grow >= 1.0 and d.at.distance_to(d.spot) < 0.5: ready.append(d)
	if ready.is_empty() or flying >= AIRBORNE: return
	var d: Dictionary = ready.pick_random()
	var rel := Vector2(d.at.x, d.at.z) - centre(d.foot)
	d.merge({up = true, age = 0.0, a = rel.angle(), r0 = rel.length(), r = randf_range(14, 27), y = randf_range(14, 40),
		v = randf_range(0.9, 1.6), spin = 0.0, sp = randf_range(1.0, 2.6), stay = 5.0 if quick else randf_range(14, 26)}, true)
	picked += 1
	if herd.filter(func(o): return not o.up).size() < HERD: settle(false)

func move_herd(delta: float) -> void:
	if time > next_pick:
		next_pick = time + randf_range(1.2, 3.2)
		pick_up()
	for d in herd.duplicate():
		var was: Vector3 = d.n.position
		var turn: Basis = d.get("base", Basis(Vector3.UP, d.yaw))
		if d.up and power < 0.4 and not d.has("fly") and not d.has("drop"): come_down(d)
		if not d.up:
			var hop := 0.0
			d.grow = minf(1.0, d.grow + delta * 0.5)
			var to: Vector3 = d.spot - d.at
			if to.length() > 0.3:
				d.at += to.normalized() * minf(delta * (22.0 if time < d.panic else 9.0), to.length())
				d.yaw = atan2(-to.z, to.x)              # models face +X
				hop = absf(sin(time * 9.0 + d.seed)) * 0.5
			if d.tree:                                  # leans towards the twister
				turn = Basis(Vector3(-d.at.z, 0, d.at.x).normalized(), (0.10 + 0.05 * sin(time * 4.0 + d.seed)) * power) * turn
			else:
				turn *= Basis(Vector3.BACK, 0.05 * sin(time * 2.0 + d.seed))
			d.n.position = d.at + Vector3(0, d.foot * d.grow + hop, 0)
		elif d.has("drop"):
			var o: Dictionary = d.drop
			o.age += delta
			var u := minf(1.0, o.age / o.time)
			d.n.position = o.from.lerp(o.to, u)
			d.n.position.y = lerpf(o.from.y, o.to.y, u * u)
			turn = Basis(o.q.slerp(o.lie, smoothstep(0.2, 1.0, u)))
			if u >= 1.0 and not d.tree and not d.has("piece"):     # on its feet again, none the worse
				landed += 1
				d.up = false
				d.at = Vector3(o.to.x, 0, o.to.z)
				d.spot = d.at
				d.erase("drop")
			elif u >= 1.0 and power > 0.6:              # the next twister takes trees and wreckage up again
				d.erase("drop")
				var rel := Vector2(o.to.x, o.to.z) - centre(o.to.y)
				d.merge({base = Basis(o.lie), foot = o.to.y, age = 0.0, a = rel.angle(), r0 = rel.length(), spin = 0.0, stay = randf_range(9, 16)}, true)
		elif d.has("fly"):                              # thrown out at the top, off over the horizon
			d.fly.y -= 4.0 * delta
			d.spin += d.sp * delta
			d.n.position += d.fly * delta
			turn = Basis(d.axis, d.spin) * turn
			if d.n.position.y < -3.0 or d.n.position.length() > 420.0:
				nearest_exit = minf(nearest_exit, d.n.position.length())
				d.n.queue_free()
				herd.erase(d)
				continue
		else:
			var animal: bool = not d.tree and not d.has("piece")
			d.age += delta
			var e := smoothstep(0.0, 5.0, d.age)
			var gone := smoothstep(d.stay, d.stay + 5.0, d.age)   # finally swallowed by the cloud
			d.a -= d.v * 1.5 * delta * smoothstep(0.0, 2.5, d.age)
			d.spin += d.sp * delta * smoothstep(0.3, 3.0, d.age)
			var y: float = lerpf(d.foot, d.y, e) + 3.0 * e * sin(time * 0.8 + d.seed)
			y = lerpf(y, 45.0 if animal else 74.0, gone)
			var c := centre(y)
			var r: float = lerpf(d.r0, d.r, e) * (1.0 - (0.15 if animal else 0.6) * gone)
			d.n.position = Vector3(c.x + cos(d.a) * r, y, c.y + sin(d.a) * r)
			turn = Basis(d.axis, d.spin) * turn
			if animal and gone >= 1.0:
				var v: Vector3 = (d.n.position - was) / maxf(delta, 0.001)
				if v.z < -8.0:                          # let go while heading away from the viewer
					var out := Vector3(cos(d.a), 0, sin(d.a)) * 12.0
					v = Vector3(v.x, 0, v.z).limit_length(42.0) + out
					d["fly"] = Vector3(v.x, 11.0, v.z)
					flung += 1
			elif gone >= 1.0:
				d.n.queue_free()
				herd.erase(d)
				continue
		d.n.transform.basis = turn.scaled(Vector3.ONE * maxf(0.01, d.s * d.grow))
		if was != Vector3.ZERO: top_speed = maxf(top_speed, was.distance_to(d.n.position) / delta)
	if herd_test and time > (115.0 if chase.runs > 0 else 90.0):
		var up := 0
		for d in herd: up += int(d.up)
		print("herd: picked ", picked, ", in the air ", up, ", waiting ", herd.size() - up, ", top speed ", top_speed)
		print("fire: strikes ", strikes, ", most fires ", most_fires, ", wrecked ", wrecked, ", rebuilt ", rebuilt)
		print("chase: runs ", chase.runs, ", funnel foot came within ", chase.miss, " of the drum, sensors up ", chase.flying, ", sensor speed ", chase.top_speed, ", came down on their feet ", landed, ", power ", power, ", scene at ", chase.t)
		print("flown away: ", flung, ", gone at distance ", nearest_exit, " or more")
		get_tree().quit()

func more_cow() -> void:
	if things.size() >= MAX_THINGS:                 # the oldest extra cow leaves
		things[8].n.queue_free()
		things.remove_at(8)
	throw(Props.cow(), randf() * TAU, randf_range(0.6, 1.3), randf_range(14, 30), randf_range(8, 46), randf_range(1.2, 1.9))
	things[-1].born = time

func make_overlay() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	border = ColorRect.new()                        # the C64's black border, behind scroller and logo
	border.color = Color.BLACK
	border.anchor_top = 0.86
	border.anchor_right = 1.0
	border.anchor_bottom = 1.0
	border.visible = false
	layer.add_child(border)
	var scroll: Control = load("res://overlay.gd").new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(scroll)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.material = shader("logo")
	logo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	logo.offset_left = -288
	logo.offset_right = 288
	logo.offset_top = -72
	logo.offset_bottom = -9
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.add_child(logo)
	laptop = load("res://hud.gd").new()
	laptop.main = self
	laptop.font = scroll.font
	laptop.anchor_left = 1.0
	laptop.anchor_right = 1.0
	laptop.offset_left = -580
	laptop.offset_right = -36
	laptop.offset_top = 32
	laptop.offset_bottom = 392
	laptop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(laptop)
	c64_layer = CanvasLayer.new()
	c64_layer.layer = 2
	c64_layer.visible = false
	add_child(c64_layer)
	c64 = ColorRect.new()
	c64.set_anchors_preset(Control.PRESET_FULL_RECT)
	c64.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c64.material = shader("c64", false)
	c64_layer.add_child(c64)
	var top := CanvasLayer.new()
	top.layer = 3
	add_child(top)
	help = Label.new()
	help.position = Vector2(36, 28)
	help.add_theme_font_size_override("font_size", 24)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 8)
	help.text = "T  send in the truck      C  C64 look      K  another cow      L  lightning strike\nDrag  look round      Wheel  zoom      R  reset view\nM  mute      F  full screen      H  this help      Esc  quit"
	top.add_child(help)

func read_args() -> void:                           # for tests: -- --shot=file --at=seconds --c64 --yaw=degrees --bench
	var from_start := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
		elif a.begins_with("--at="): shot_at = float(a.substr(5))
		elif a == "--c64": set_retro(true)
		elif a.begins_with("--yaw="):
			yaw = deg_to_rad(float(a.substr(6)))
			touched = 1e6
		elif a == "--strike": next_strike = shot_at - 0.1
		elif a == "--cows":
			for i in 80: more_cow()
		elif a == "--bench": bench = true
		elif a.begins_with("--look="):
			look_from = float(a.substr(7).get_slice(",", 0))
			look_to = float(a.substr(7).get_slice(",", 1))
		elif a == "--nohelp": help.visible = false
		elif a.begins_with("--chase="): chase.next = float(a.substr(8))
		elif a.begins_with("--hit="): hits = a.substr(6).split(",")     # Barn, Silo, Pump, BigTree, Tree, Field
		elif a == "--run": from_start = true         # with --fixed-fps 30: simulate from 0
		elif a == "--herd":
			herd_test = true
			if "--quick" in OS.get_cmdline_user_args():      # everything leaves early
				quick = true
			muted = true
			AudioServer.set_bus_mute(0, true)
		elif a == "--keys": test_keys.call_deferred()
	if shot != "" or bench:
		muted = true
		AudioServer.set_bus_mute(0, true)
		help.visible = false
	if bench:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if shot != "" and not from_start: time = maxf(0.0, shot_at - 1.0)

func radius(y: float) -> float:                     # same as in storm.gdshader
	var f := clampf(1.0 - y / H, 0.0, 1.0)
	return (3.0 + 13.0 * pow(1.0 - f, 1.15) + 15.0 * exp(-pow(f * 71.0 / 7.5, 1.2))) * 0.92 * (1.0 + 0.09 * sin(y * 0.33 - time * 2.6)) * lerpf(0.10, 1.0, smoothstep(0.0, 0.7, power))

func test_keys() -> void:
	await get_tree().create_timer(1.0).timeout
	for k in [KEY_C, KEY_K, KEY_L, KEY_M, KEY_T]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = true
		Input.parse_input_event(e)
	await get_tree().create_timer(0.1).timeout
	print("keys: retro ", retro, ", things ", things.size(), ", strike ", time - flash_at < 0.5, ", muted ", muted, ", truck ", chase.t >= 0.0)
	print("loop: ", hd.stream.loop_end, " ", sid.stream.loop_end, " frames, drift ", hd.get_playback_position() - sid.get_playback_position(), " s")
	get_tree().quit()

func centre(y: float) -> Vector2:                   # same as shaders/rope.gdshaderinc
	var f := clampf(1.0 - y / H, 0.0, 1.1)
	var a := f * 3.5 + time * 0.9
	var b := f * 1.8 - time * 0.45
	return Vector2(sin(a) - sin(time * 0.9), cos(a * 0.8) - cos(time * 0.72)) * Vector2(7, 5) * f \
		+ Vector2(sin(b) + sin(time * 0.45), cos(b) - cos(time * 0.45)) * 6.0 * f \
		+ Vector2(sin(f * 7.5 - time * 1.3), cos(f * 6.0 - time * 1.05)) * Vector2(8, 6) * smoothstep(0.0, 0.45, f) + lure * f * f

func _process(delta: float) -> void:
	time += delta
	if look_to > 0.0 and retro != (time > look_from and time < look_to): set_retro(not retro)
	chase.tick(delta)
	lure = Vector2.ZERO
	var draw := chase.pull()
	if draw > 0.0: lure = (Vector2(Chase.DRUM.x, Chase.DRUM.z) - centre(0.0)) * draw * 0.92     # keeps a little sway
	power = chase.power()
	wind.volume_db = lerpf(-34.0, -11.0, power)
	for m in timed:
		m.set_shader_parameter("lure", lure)
		m.set_shader_parameter("power", power)
	for m in timed: m.set_shader_parameter("time", time)
	fan.rotate_z(-delta * lerpf(1.0, 9.0, power))
	big_tree.rotation = Vector3(0.03 * sin(time * 3.1), 0, 0.09 + 0.05 * sin(time * 4.3)) * lerpf(0.15, 1.0, power)
	for d in things:
		d.a -= d.v * delta * 1.5
		var y: float = d.y + 4.0 * sin(time * 0.8 + d.r) + 3.5 * sin(d.a)
		var grow := clampf((time - d.born) * 0.7, 0.0, 1.0)
		if d.born > 0.0: y = lerpf(1.0, y, smoothstep(0.0, 1.0, grow))        # picked up from the field
		var c := centre(y)
		var orbit := Vector3(c.x + cos(d.a) * d.r, y, c.y + sin(d.a) * d.r)
		var up: bool = power > d.lag
		d.k = move_toward(d.k, 1.0 if up else 0.0, delta / (4.0 if up else 2.6))
		var h: float = smoothstep(0.0, 1.0, d.k) if up else 1.0 - pow(1.0 - d.k, 2.0)     # rises gently, falls like a stone
		var at: Vector3 = d.rest.lerp(orbit, smoothstep(0.0, 1.0, d.k))
		at.y = lerpf(d.rest.y, orbit.y, h)
		d.n.position = at
		var q := Quaternion(d.lie).slerp(Quaternion(d.ax, fmod(time * d.sp, TAU)), smoothstep(0.0, 0.5, d.k))
		d.n.transform.basis = Basis(q).scaled(Vector3.ONE * d.s)
		if d.n.has_node("Legs"): d.n.get_node("Legs").visible = d.k < 0.02
	move_herd(delta)
	weather()
	burn(delta)
	var calm := smoothstep(3.0, 7.0, time - touched)
	var y2 := yaw + calm * 0.16 * sin(time * 0.13)
	var near := chase.focus * calm if chase.t >= 0.0 else 0.0          # moves in on the truck unless you are steering
	var look := Vector3(0, 27, 0).lerp(chase.focus_at, near)
	var p := lerpf(0.19 - pitch, -0.10, near)
	var off := Vector3(sin(y2) * cos(p), -sin(p), cos(y2) * cos(p)) * lerpf(dist, 48.0, near)
	cam.position = look + off
	cam.position.y = maxf(cam.position.y, 2.0)
	var shake := Vector3(sin(time * 31.0), sin(time * 37.0), 0) * (0.05 + 0.25 * flash)
	cam.look_at(look + shake)
	if time > 9.0 and help.modulate.a > 0.0 and not help.has_meta("keep"):
		help.modulate.a = maxf(0.0, help.modulate.a - delta)
	frames += 1
	if bench and time > 3.0:
		if bench_from == 0: bench_from = frames
		if time > 9.0:
			print("fps ", (frames - bench_from) / 6.0, " at ", get_viewport().get_visible_rect().size, " window ", DisplayServer.window_get_size())
			get_tree().quit()
	if shot != "" and time >= shot_at and frames > 20:
		var f := shot
		shot = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(f)
		get_tree().quit()

func weather() -> void:
	if not hits.is_empty() and time > next_strike:
		strike(hits[0])
		hits.remove_at(0)
		next_strike = time + (0.8 if not hits.is_empty() else 1e6)
	elif time > next_strike:
		if power > 0.7: strike()
		else: next_strike = time + 2.0
	var k := int((time - flash_at) * 50.0)
	flash = FLASH[k] * 0.5 if k >= 0 and k < FLASH.size() else 0.0
	bolt.visible = k >= 0 and k < FLASH.size()
	bolt_light.light_energy = flash * 9.0
	storm.set_shader_parameter("flash", flash)
	sky_mat.set_shader_parameter("flash", flash)

func strike(at_name := "") -> void:
	flash_at = time
	next_strike = time + randf_range(4.0, 9.0)
	strikes += 1
	var goal := Vector3(randf_range(-52, 52), 0, randf_range(32, 66))      # the crops, unless something better stands about
	var standing := []
	for b in buildings:
		if b.hit < 0.0 and (at_name == "" or at_name == b.kind): standing.append(b)
	var trees := herd.filter(func(d): return d.tree and not d.up and d.burn < 0.0 and d.grow >= 1.0)
	var luck := randf()
	if at_name == "Field": pass
	elif not standing.is_empty() and (at_name != "" or luck < 0.5):
		var b: Dictionary = standing.pick_random()
		goal = b.node.position + Vector3(0, b.top, 0)
		hit_building(b)
	elif not trees.is_empty() and (at_name == "Tree" or luck < 0.75):
		var d: Dictionary = trees.pick_random()
		goal = d.at + Vector3(0, d.foot * 2.3, 0)
		ignite_tree(d)
	if goal.y == 0.0: burn_field(goal)
	for d in herd:                                  # animals bolt
		if d.up or d.tree: continue
		var away: Vector3 = d.at - Vector3(goal.x, 0, goal.z)
		if away.length() < 24.0:
			d.spot = d.at + (away + Vector3(0.1, 0, 0)).normalized() * randf_range(12, 20)
			d.spot.x = clampf(d.spot.x, -60, 60)
			d.spot.z = clampf(d.spot.z, -36, 28)
			d.panic = time + 4.0
	var from := Vector3(goal.x + randf_range(-14, 14), 62, goal.z + randf_range(-14, 4))
	bolt_light.position = goal.lerp(from, 0.3)
	storm.set_shader_parameter("bolt_pos", from - Vector3(0, 12, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	branch(st, from, 0.42, goal.y, 2, goal)
	bolt.mesh = st.commit()
	thunder.play()

func branch(st: SurfaceTool, p: Vector3, w: float, stop: float, forks: int, goal := Vector3.INF) -> void:
	var view := cam.global_transform.basis.z
	var drift := randf_range(-0.5, 0.5) * (3 - forks)
	while p.y > stop and w > 0.03:
		var dy := minf(randf_range(1.2, 3.2), p.y - stop)
		var q := p + Vector3(randfn(drift, 1.5), -dy, randfn(0, 0.8))
		if goal != Vector3.INF:                     # the main bolt homes in on its target
			var left := 1.0 - dy / (p.y - stop)
			q = p + (goal - p) * (1.0 - left) + Vector3(randfn(0, 1.5), 0, randfn(0, 0.8)) * minf(1.0, left * 3.0)
		var side := (p - q).cross(view).normalized()
		for v in [p - side * w, p + side * w, q + side * w, p - side * w, q + side * w, q - side * w]: st.add_vertex(v)
		if forks > 0 and randf() < 0.13: branch(st, q, w * 0.5, maxf(stop, q.y - randf_range(10, 24)), forks - 1)
		p = q
		if forks < 2: w *= 0.92

func add_fire(at: Vector3, s: float, wide: float, seconds: float, follow: Node3D = null) -> Fire:
	var f := Fire.new()
	add_child(f)
	f.setup(s, wide, seconds)
	f.position = at
	if follow:
		f.follow = follow
		f.lift = at - follow.position
	fires.append(f)
	most_fires = maxi(most_fires, fires.size())
	return f

func launch(n: Node3D, at: Vector3, s: float) -> void:     # a broken piece, straight into the twister
	add_child(n)
	n.position = at
	var rel := Vector2(at.x, at.z) - centre(at.y)
	herd.append({n = n, s = s, foot = at.y, tree = false, spot = at, at = at, yaw = randf() * TAU, up = true, grow = 1.0, seed = randf() * 100.0,
		axis = Vector3(randfn(0, 1), randfn(0, 0.4), randfn(0, 1)).normalized(), piece = true, burn = -1.0, parts = [], panic = 0.0,
		age = 0.0, a = rel.angle(), r0 = rel.length(), r = randf_range(12, 26), y = randf_range(16, 42), v = randf_range(0.9, 1.7), spin = 0.0,
		sp = randf_range(1.5, 4.0), stay = randf_range(9, 16)})

func scatter(at: Vector3, count: int, spread: float) -> void:
	for i in count: launch(Props.plank(), at + Vector3(randfn(0, spread), randf() * spread, randfn(0, spread)), randf_range(0.6, 1.1))

func hit_building(b: Dictionary) -> void:
	b.hit = time
	b.fallen = false
	b.parts = Damage.own_materials(b.node)
	var at: Vector3 = b.node.position + Vector3(0, b.top, 0)
	match b.kind:
		"Barn":
			b.fire = add_fire(at + Vector3(1, -2.0, 0), 1.7, 3.2, 21.0)
			add_fire(b.node.position + Vector3(4, 2, 5), 1.2, 2.0, 18.0)
			scatter(at, 6, 2.0)
		"Silo":
			var dome: MeshInstance3D = b.node.get_node("Dome")
			var bit := Node3D.new()
			Props.ball(bit, 2.45, Vector3.ZERO, Color(0.2, 0.2, 0.22))
			launch(bit, at, 1.0)
			dome.visible = false
			add_fire(at, 1.3, 1.4, 7.5)
		"Pump":
			launch(fan.duplicate(), at, 1.0)
			fan.visible = false
			add_fire(at - Vector3(0, 1, 0), 0.8, 0.7, 7.5)
		"BigTree": b.fire = add_fire(b.node.position + Vector3(0, 5.5, 0), 1.7, 2.8, 14.0)

func ignite_tree(d: Dictionary) -> void:
	d.burn = time
	d.parts = Damage.own_materials(d.n)
	add_fire(d.n.position + Vector3(0, 2.2 * d.s, 0), 0.75 * d.s, 1.0 * d.s, 13.0, d.n)

func burn_field(at: Vector3) -> void:
	var slot := 0
	for i in 8:
		if patches[i].state < patches[slot].state: slot = i
	if patches[slot].fire != null and is_instance_valid(patches[slot].fire): patches[slot].fire.left = 0.0
	patches[slot] = {at = at, age = 0.0, state = 2.0, r = 0.5, fire = add_fire(at, 0.8, 1.0, 17.0)}

func burn(delta: float) -> void:
	for f in fires.duplicate():
		if not f.tick(delta, centre(0.0)):
			fires.erase(f)
			f.queue_free()
	var lit := fires.filter(func(f): return f.left > 0.0).size()
	crackle.volume_db = lerpf(crackle.volume_db, -40.0 if lit == 0 else minf(-3.0, -13.0 + lit * 2.0), minf(1.0, delta * 2.0))
	for b in buildings:
		if b.hit < 0.0: continue
		if power < 1.0 and time - b.hit > Damage.BACK - 8.0: b.hit += delta       # wreckage stays while they look at it
		var t: float = time - b.hit
		if t < Damage.BACK:
			Damage.pose(b.kind, b.node, b.parts, clampf(t / 7.0, 0.0, 1.0), ease(clampf((t - Damage.FALL) / 1.3, 0.0, 1.0), 2.5))
			if t > Damage.FALL + 1.0 and not b.fallen:
				b.fallen = true
				wrecked += 1
				if b.kind in ["Barn", "BigTree"] and is_instance_valid(b.fire): b.fire.sink = 3.0 if b.kind == "Barn" else 6.0
				if b.kind == "Barn": scatter(b.node.position + Vector3(0, 3, 0), 8, 3.0)
				if b.kind in ["Silo", "Pump"]: add_fire(b.node.position + Vector3(7.0 if b.kind == "Silo" else -7.0, 1.0, 0), 1.0, 2.6, 9.0)
		else:                                       # all built up again
			if t - delta < Damage.BACK or b.parts.size() > 0:
				Damage.restore(b.node, b.parts)
				b.parts = []
				if b.kind == "Pump": fan.visible = true
				if b.kind == "Silo": b.node.get_node("Dome").visible = true
			b.node.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 2.5, t - Damage.BACK))
			if t > Damage.BACK + 2.5:
				b.hit = -1.0
				rebuilt += 1
	for d in herd:
		if d.burn >= 0.0 and time - d.burn < 11.0:
			var k := clampf((time - d.burn) / 10.0, 0.0, 1.0)
			Damage.char_to(d.parts, minf(1.0, k * 1.5))
			Damage.shed_leaves(d.parts, k)
	var u := PackedVector4Array()
	for p in patches:
		if p.state > 0.0:
			p.age += delta
			p.r = 0.5 + 11.0 * (1.0 - exp(-p.age * 0.11))
			p.state = 1.0 + smoothstep(19.0, 14.0, p.age) if p.age < 19.0 else 1.0 - smoothstep(40.0, 60.0, p.age)
			if p.fire != null and is_instance_valid(p.fire) and p.age < 17.0:
				p.fire.widen(p.r)
				for d in herd:                      # the fire front lights any tree it reaches
					if d.tree and not d.up and d.burn < 0.0 and d.at.distance_to(p.at) < p.r: ignite_tree(d)
		u.append(Vector4(p.at.x, p.at.z, p.r, maxf(p.state, 0.0)))
	for m in burnable: m.set_shader_parameter("scorch", u)

func set_retro(on: bool) -> void:
	retro = on
	c64_layer.visible = on
	border.visible = on
	hd.volume_db = -80.0 if on else 0.0             # both play all the time, so they stay in step
	sid.volume_db = -3.0 if on else -80.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= e.relative.x * 0.004
		pitch = clampf(pitch + e.relative.y * 0.003, -0.1, 0.9)
		touched = time
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(60.0, dist * 0.94)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(220.0, dist / 0.94)
	elif e is InputEventKey and e.pressed:
		if e.keycode == KEY_K: more_cow()           # may repeat: hold for a herd
		if e.echo: return
		match e.keycode:
			KEY_C: set_retro(not retro)
			KEY_L: strike()
			KEY_T: chase.start()
			KEY_M:
				muted = not muted
				AudioServer.set_bus_mute(0, muted)
			KEY_R:
				yaw = 0.0
				pitch = 0.0
				dist = 112.0
			KEY_H:
				help.set_meta("keep", true)
				help.visible = help.modulate.a < 0.5 or not help.visible
				help.modulate.a = 1.0
			KEY_F, KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_ESCAPE: get_tree().quit()
