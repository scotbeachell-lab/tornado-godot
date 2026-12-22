class_name Fire
extends Node3D
## One fire: flame chips, smoke drawn towards the twister, and a flickering light.
static var flame_mat: ShaderMaterial
static var smoke_mat: StandardMaterial3D
var follow: Node3D
var lift := Vector3.ZERO
var left := 15.0
var sink := 1e6                                      # settles to this height when what it burns falls
var age := 0.0
var size := 1.0
var flames: GPUParticles3D
var smoke: GPUParticles3D
var light: OmniLight3D

static func ramp(stops: Array, colours: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops)
	g.colors = PackedColorArray(colours)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

static func curve(a: float, b: float, c: float) -> CurveTexture:
	var k := Curve.new()
	k.max_value = 4.0
	k.add_point(Vector2(0, a))
	k.add_point(Vector2(0.3, b))
	k.add_point(Vector2(1, c))
	var t := CurveTexture.new()
	t.curve = k
	return t

static func materials() -> void:
	if flame_mat == null:
		flame_mat = ShaderMaterial.new()
		flame_mat.shader = load("res://shaders/flame.gdshader")
		smoke_mat = StandardMaterial3D.new()
		smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smoke_mat.vertex_color_use_as_albedo = true
		smoke_mat.render_priority = 1                 # after the full-screen storm pass
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.gradient = Gradient.new()
		soft.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		smoke_mat.albedo_texture = soft

func setup(s: float, wide: float, seconds: float) -> void:
	size = s
	left = seconds
	materials()
	var chip := SphereMesh.new()
	chip.radius = 0.36
	chip.height = 1.25
	chip.radial_segments = 5
	chip.rings = 1
	flames = jet(chip, flame_mat, int(130 * maxf(1.0, wide / 3.0)), 1.1, wide, Vector2(3, 8), curve(0.5, 1.0, 0.0),
		ramp([0, 0.3, 0.65, 1], [Color(1, 0.62, 0.12), Color(1, 0.27, 0.02), Color(0.7, 0.08, 0.01), Color(0.1, 0.02, 0.01)]))
	var puff := QuadMesh.new()
	puff.size = Vector2(3.4, 3.4)
	smoke = jet(puff, smoke_mat, 60, 4.5, wide, Vector2(4, 7), curve(0.6, 1.6, 3.6),
		ramp([0, 0.15, 0.5, 1], [Color(0.25, 0.1, 0.04, 0), Color(0.07, 0.055, 0.06, 0.85), Color(0.10, 0.09, 0.10, 0.6), Color(0.16, 0.14, 0.16, 0)]))
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.12)
	light.omni_range = 26.0 * sqrt(s)
	light.position.y = 2.5
	add_child(light)

func jet(mesh: Mesh, m: Material, n: int, life: float, wide: float, speed: Vector2, grow: CurveTexture, tint: GradientTexture1D) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(wide, 0.4, wide)
	pm.direction = Vector3.UP
	pm.spread = 16
	pm.initial_velocity_min = speed.x * sqrt(size)
	pm.initial_velocity_max = speed.y * sqrt(size)
	pm.scale_min = 0.6 * size
	pm.scale_max = 1.2 * size
	pm.scale_curve = grow
	pm.color_ramp = tint
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 90, 120))
	add_child(p)
	return p

func widen(r: float) -> void:                        # crop fire: burn along the ring
	for p in [flames, smoke]:
		var pm: ParticleProcessMaterial = p.process_material
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_height = 0.3
		pm.emission_ring_radius = r
		pm.emission_ring_inner_radius = maxf(0.0, r - 0.8)

func tick(delta: float, eye: Vector2) -> bool:       # false once it has burnt out
	age += delta
	left -= delta
	if is_instance_valid(follow) and not follow.is_queued_for_deletion(): position = follow.position + lift
	elif follow != null and left > 0.0: left = 0.0
	position.y = move_toward(position.y, minf(position.y, sink), delta * 8.0)
	var pull := (eye - Vector2(position.x, position.z)).normalized()
	flames.process_material.gravity = Vector3(pull.x * 5.0, 3.0, pull.y * 5.0)
	smoke.process_material.gravity = Vector3(pull.x * 3.0, 1.0, pull.y * 3.0)
	var on := left > 0.0
	flames.emitting = on
	smoke.emitting = left > -1.5
	var k := clampf(left / 3.0, 0.0, 1.0) * minf(1.0, age * 3.0)
	light.light_energy = k * size * (3.0 + sin(age * 23.0) + 0.8 * sin(age * 37.0))
	return left > -7.0
