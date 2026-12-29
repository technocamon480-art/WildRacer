extends RigidBody3D
## Rival car: a rigidbody driven kinematically along the gate loop.

const MAX_SPEED := 30.0
const CORNER_SLOW := 0.85

var car_color := Color(0.2, 0.6, 1.0)
var waypoint := 0
var wheel_pivots: Array[Node3D] = []
var taillights: Array[MeshInstance3D] = []

var _player: Node3D

func _ready() -> void:
	add_to_group("car")
	gravity_scale = 0.0
	can_sleep = false
	mass = 4000.0
	linear_damp = 0.0
	angular_damp = 0.0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.3, 4.4)
	col.shape = box
	col.position = Vector3(0, 0.75, 0)
	add_child(col)
	var parts := CarMesh.build_body(self, car_color)
	taillights = parts["taillights"]
	for p in [Vector3(0.85, 0.36, -1.45), Vector3(-0.85, 0.36, -1.45), Vector3(0.85, 0.36, 1.45), Vector3(-0.85, 0.36, 1.45)]:
		var pivot := CarMesh.build_wheel(self, 0.36, 0.3)
		pivot.position = p
		wheel_pivots.append(pivot)
	_player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var active := Game.mode == Game.Mode.RACING or Game.mode == Game.Mode.MENU
	if not active:
		linear_velocity = Vector3.ZERO
		return

	var pos := global_position
	var wp: Vector3 = World.gate_position(waypoint)
	var to_wp := wp - pos
	to_wp.y = 0.0
	if to_wp.length() < 16.0:
		waypoint = (waypoint + 1) % World.gate_count()
		wp = World.gate_position(waypoint)
		to_wp = wp - pos
		to_wp.y = 0.0
	var desired := to_wp.normalized()

	var fwd := -global_transform.basis.z
	var flat_fwd := Vector3(fwd.x, 0.0, fwd.z).normalized()
	var diff := clampf(absf(flat_fwd.cross(desired).y), 0.0, 1.0)
	var speed := MAX_SPEED * (1.0 - diff * CORNER_SLOW)
	var pd: float = pos.distance_to(_player.global_position)
	speed *= clampf(1.0 + (pd - 70.0) * 0.004, 0.72, 1.22)

	var up := World.ground_normal(pos.x, pos.z)
	var dir := flat_fwd.lerp(desired, 1.0 - exp(-4.0 * delta)).normalized()
	var z := -dir
	var x := up.cross(z).normalized()
	var y := z.cross(x).normalized()
	global_transform.basis = Basis(x, y, z)

	var vel := dir * speed
	vel.y = clampf((World.height(pos.x, pos.z) - pos.y) * 6.0, -14.0, 14.0)
	linear_velocity = vel
	for w in wheel_pivots:
		w.rotate_x(speed * delta / 0.36)
	var braking := diff > 0.55
	for tl in taillights:
		tl.material_override.emission_energy_multiplier = 3.5 if braking else 1.2
