extends Node3D
## A race gate: a glowing ring. Drive through the middle to score.

@export var gate_index := 0

const INNER_RADIUS := 4.2
const THICKNESS := 1.0

var _active := false
var _cooldown := 0.0
var _ring_mesh: MeshInstance3D
var _beam: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("gate")
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.1, 0.9, 1.0)
	_mat.emission_enabled = true
	_mat.emission = Color(0.1, 0.5, 0.6)
	_mat.emission_energy_multiplier = 0.7
	_mat.roughness = 0.3
	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = INNER_RADIUS
	torus.outer_radius = INNER_RADIUS + THICKNESS
	torus.rings = 10
	torus.ring_segments = 30
	_ring_mesh.mesh = torus
	_ring_mesh.material_override = _mat
	# TorusMesh's hole axis may be Y; rotate the mesh so it lines up with the node's Z.
	var aabb := torus.get_aabb()
	if aabb.size.y < aabb.size.x and aabb.size.y < aabb.size.z:
		_ring_mesh.rotation_degrees = Vector3(90, 0, 0)
	add_child(_ring_mesh)

	_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.0
	bm.bottom_radius = 2.4
	bm.height = 80.0
	bm.radial_segments = 12
	_beam.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.2, 0.95, 1.0, 0.22)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.emission_enabled = true
	bmat.emission = Color(0.2, 0.95, 1.0)
	bmat.emission_energy_multiplier = 1.2
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam.material_override = bmat
	_beam.position = Vector3(0, 30, 0)
	_beam.visible = false
	add_child(_beam)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	# Thin slice: overlap starts when the car front touches the gate plane.
	bs.size = Vector3(INNER_RADIUS * 2.0, INNER_RADIUS * 2.0, 0.4)
	cs.shape = bs
	area.add_child(cs)
	area.body_entered.connect(_on_body_entered)
	add_child(area)

func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _active:
		var s := 1.0 + sin(Time.get_ticks_msec() * 0.004) * 0.035
		_ring_mesh.scale = Vector3(s, s, s)
	else:
		_ring_mesh.scale = Vector3.ONE

func set_active(a: bool) -> void:
	_active = a
	_beam.visible = a
	_mat.emission_energy_multiplier = 3.2 if a else 0.7
	_mat.emission = Color(0.2, 0.95, 1.0) if a else Color(0.1, 0.5, 0.6)

func _on_body_entered(body: Node3D) -> void:
	if _cooldown > 0.0 or not body.is_in_group("player"):
		return
	if Game.mode != Game.Mode.RACING:
		return
	var local := to_local(body.global_position)
	# Ground cars sit a few metres below the ring centre, so the vertical
	# allowance is asymmetric: generous downwards (driving under the centre),
	# tight upwards (rejects flying over the ring).
	var in_hole := absf(local.x) < INNER_RADIUS + 0.8 \
			and local.y > -INNER_RADIUS - 3.0 and local.y < INNER_RADIUS + 0.8
	var axial := absf(local.z)
	if in_hole and axial < 2.5:
		_cooldown = 2.0
		Game.on_gate_passed(gate_index)
