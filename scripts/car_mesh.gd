class_name CarMesh
extends RefCounted
## Shared low-poly car mesh builder used by the player and the AI rivals.

const DARK := Color(0.07, 0.08, 0.10)
const GLASS := Color(0.10, 0.14, 0.20)

## Builds the body panels. Returns dictionaries of the light meshes so callers can
## toggle brake lights. Forward is -Z, ground contact is y = 0.
static func build_body(parent: Node3D, color: Color) -> Dictionary:
	var tails: Array[MeshInstance3D] = []
	var heads: Array[MeshInstance3D] = []
	var out := {"taillights": tails, "headlights": heads}
	var body_mat := mat(color, 0.35, 0.35)
	var dark_mat := mat(DARK, 0.25, 0.55)
	var glass_mat := mat(GLASS, 0.9, 0.12)

	_box(parent, Vector3(1.9, 0.5, 4.2), body_mat, Vector3(0, 0.62, 0))
	_box(parent, Vector3(2.02, 0.22, 4.32), dark_mat, Vector3(0, 0.36, 0))
	_box(parent, Vector3(1.5, 0.45, 1.9), glass_mat, Vector3(0, 1.05, 0.35))
	_box(parent, Vector3(1.8, 0.07, 0.5), dark_mat, Vector3(0, 1.26, 1.95))
	_box(parent, Vector3(0.08, 0.3, 0.3), dark_mat, Vector3(0.7, 1.08, 1.95))
	_box(parent, Vector3(0.08, 0.3, 0.3), dark_mat, Vector3(-0.7, 1.08, 1.95))
	_box(parent, Vector3(1.95, 0.1, 0.5), dark_mat, Vector3(0, 0.28, -2.08))
	_box(parent, Vector3(1.9, 0.16, 0.4), dark_mat, Vector3(0, 0.3, 2.1))
	_box(parent, Vector3(0.5, 0.28, 0.35), body_mat, Vector3(0, 0.85, -1.95))
	_box(parent, Vector3(0.12, 0.1, 0.22), dark_mat, Vector3(0.95, 1.05, -0.5))
	_box(parent, Vector3(0.12, 0.1, 0.22), dark_mat, Vector3(-0.95, 1.05, -0.5))

	for sx in [-0.62, 0.62]:
		heads.append(_box(parent, Vector3(0.42, 0.12, 0.08),
				emissive_mat(Color(1.0, 0.97, 0.82), 2.0), Vector3(sx, 0.72, -2.12)))
		tails.append(_box(parent, Vector3(0.46, 0.1, 0.06),
				emissive_mat(Color(1.0, 0.12, 0.1), 1.2), Vector3(sx, 0.74, 2.12)))
	return out

## Creates a wheel pivot (spinnable) with a cylinder wheel inside.
static func build_wheel(parent: Node3D, radius: float, width: float) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 14
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = mat(Color(0.04, 0.045, 0.05), 0.1, 0.85)
	mi.rotation_degrees = Vector3(0, 0, 90)
	pivot.add_child(mi)
	return pivot

static func mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

static func emissive_mat(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.4
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

static func _box(parent: Node3D, size: Vector3, material: StandardMaterial3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi
