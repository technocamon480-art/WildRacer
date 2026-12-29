extends Camera3D
## Chase camera: smooth follow, terrain avoidance, speed-based FOV.

const BASE_FOV := 68.0
const TOP_FOV := 84.0
const OFFSET := Vector3(0.0, 3.2, 8.4)

var target: Node3D
var _pos := Vector3.ZERO

func _ready() -> void:
	far = 3000.0
	near = 0.3
	_pos = global_position
	current = true

func setup(t: Node3D) -> void:
	target = t

func snap() -> void:
	if target == null:
		return
	var fwd := -target.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3(0, 0, 1)
	_pos = target.global_position - fwd * 8.4 + Vector3.UP * 3.2
	global_position = _pos
	_look()

func _process(delta: float) -> void:
	if target == null:
		return
	var fwd := -target.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3(0, 0, 1)
	var desired := target.global_position - fwd * 8.4 + Vector3.UP * 3.2
	_pos = _pos.lerp(desired, 1.0 - exp(-5.0 * delta))
	var min_y := World.height(_pos.x, _pos.z) + 1.4
	if _pos.y < min_y:
		_pos.y = min_y
	global_position = _pos
	_look()
	var car := target as VehicleBody3D
	if car:
		var t := clampf(absf(car.speed) / 48.0, 0.0, 1.0)
		fov = lerp(BASE_FOV, TOP_FOV, t)

func _look() -> void:
	if target == null:
		return
	var look := target.global_position + Vector3.UP * 1.4
	var car := target as VehicleBody3D
	if car:
		look += car.linear_velocity * 0.12
	if look.is_equal_approx(global_position):
		return
	look_at(look, Vector3.UP)
