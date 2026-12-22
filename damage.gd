class_name Damage
extends RefCounted
## What burning does to things: charring, collapse, and putting it all back later.
const FALL := 8.0             # seconds from hit to collapse
const BACK := 42.0            # seconds from hit to rebuilt

static func own_materials(n: Node) -> Array:         # private copies, so only this one goes black
	var out := []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var was: StandardMaterial3D = m.material_override
		m.material_override = was.duplicate()
		out.append({node = m, was = was, pos = m.position, basis = m.transform.basis})
	return out

static func char_to(parts: Array, k: float) -> void:
	for p in parts:
		var m: StandardMaterial3D = p.node.material_override
		m.albedo_color = p.was.albedo_color.lerp(Color(0.018, 0.015, 0.014), k)
		if m.emission_enabled:                       # windows flare up, then go dark
			m.emission = Color(1, 0.4, 0.08)
			m.emission_energy_multiplier = lerpf(6.0, 0.0, smoothstep(0.6, 1.0, k))

static func shed_leaves(parts: Array, k: float) -> void:
	for p in parts:
		if p.node.mesh is SphereMesh: p.node.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(0.45, 1.0, k))

static func pose(kind: String, n: Node3D, parts: Array, burn: float, fall: float) -> void:
	char_to(parts, burn)
	match kind:
		"Barn":
			for p in parts:
				var roof: bool = p.node.mesh is PrismMesh
				var h := lerpf(1.0, 0.45 if roof else 0.3, fall)
				p.node.position = Vector3(p.pos.x, lerpf(p.pos.y, 2.6 if roof else p.pos.y * 0.3, fall), p.pos.z)
				p.node.transform.basis = Basis(Vector3(0.3, 0, 1).normalized(), 0.2 * fall * float(roof)) * p.basis.scaled(Vector3(1, h, 1))
		"Silo": n.rotation = Vector3(0.25, 0, -1.42) * fall
		"Pump": n.rotation = Vector3(-0.2, 0, 1.45) * fall
		"BigTree": shed_leaves(parts, burn)

static func restore(n: Node3D, parts: Array) -> void:
	n.rotation = Vector3(0, n.get_meta("yaw", 0.0), 0)
	for p in parts:
		p.node.material_override = p.was
		p.node.position = p.pos
		p.node.transform.basis = p.basis
