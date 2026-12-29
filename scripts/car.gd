extends VehicleBody3D
## Player car: arcade handling on top of Godot's raycast vehicle physics.

const MAX_STEER := 0.55
const ENGINE_POWER := 2400.0
const BRAKE_FORCE := 42.0
const BOOST_POWER := 1.45
const BOOST_DRAIN := 0.4
const BOOST_REGEN := 0.05
const DRAG := 2.4
const DOWNFORCE := 0.3
const REVERSE_POWER := 0.55

@export var car_color := Color(1.0, 0.36, 0.10)

var speed := 0.0
var steer_angle := 0.0
var boost_meter := 1.0
var boosting := false
var wheels: Array[VehicleWheel3D] = []
var rear_wheels: Array[VehicleWheel3D] = []
var taillights: Array[MeshInstance3D] = []

var _flip_time := 0.0
var _safe_spot := Transform3D()
var _safe_timer := 0.0

func _ready() -> void:
	add_to_group("player")
	add_to_group("car")
	_safe_spot = global_transform
	mass = 1400.0
	linear_damp = 0.05
	angular_damp = 0.4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.05
	physics_material_override = pm
	var parts := CarMesh.build_body(self, car_color)
	taillights = parts["taillights"]
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.9, 4.2)
	col.shape = box
	col.position = Vector3(0, 0.62, 0)
	add_child(col)
	_build_wheels()

func _build_wheels() -> void:
	var defs := [
		{"pos": Vector3(0.85, 0.6, -1.45), "steer": true},
		{"pos": Vector3(-0.85, 0.6, -1.45), "steer": true},
		{"pos": Vector3(0.85, 0.6, 1.45), "steer": false},
		{"pos": Vector3(-0.85, 0.6, 1.45), "steer": false},
	]
	for d in defs:
		var w := VehicleWheel3D.new()
		w.position = d["pos"]
		_safe_set(w, "wheel_radius", 0.36)
		_safe_set(w, "wheel_rest_length", 0.30)
		_safe_set(w, "suspension_travel", 0.45)
		_safe_set(w, "suspension_stiffness", 42.0)
		_safe_set(w, "suspension_max_force", 24000.0)
		_safe_set(w, "damping_compression", 4.0)
		_safe_set(w, "damping_relaxation", 5.5)
		_safe_set(w, "wheel_friction_slip", 1.6)
		_safe_set(w, "wheel_roll_influence", 0.08)
		_safe_set(w, "use_as_traction", true)
		_safe_set(w, "use_as_steering", d["steer"])
		add_child(w)
		CarMesh.build_wheel(w, 0.36, 0.3)
		wheels.append(w)
		if not d["steer"]:
			rear_wheels.append(w)

func _physics_process(delta: float) -> void:
	var racing := Game.mode == Game.Mode.RACING
	var fwd := -global_transform.basis.z
	speed = linear_velocity.dot(fwd)

	var throttle := Input.get_axis("brake", "accelerate") if racing else 0.0
	var steer_in := Input.get_axis("steer_right", "steer_left") if racing else 0.0
	var hb := racing and Input.is_action_pressed("handbrake")

	boosting = racing and Input.is_action_pressed("boost") and boost_meter > 0.02 and throttle > 0.05
	if boosting:
		boost_meter = maxf(0.0, boost_meter - BOOST_DRAIN * delta)
	else:
		boost_meter = minf(1.0, boost_meter + BOOST_REGEN * delta)

	var speed_factor := 1.0 / (1.0 + absf(speed) * 0.05)
	var target_steer := steer_in * MAX_STEER * speed_factor * (1.4 if hb else 1.0)
	steer_angle = lerp(steer_angle, target_steer, 1.0 - exp(-9.0 * delta))
	steering = steer_angle

	var power := ENGINE_POWER * (BOOST_POWER if boosting else 1.0)
	if not racing:
		engine_force = 0.0
		brake = 30.0
	elif throttle >= 0.0:
		engine_force = throttle * power
		brake = 0.0
	elif speed > 1.5:
		engine_force = 0.0
		brake = -throttle * BRAKE_FORCE
	else:
		engine_force = throttle * power * REVERSE_POWER
		brake = 0.0

	for w in rear_wheels:
		w.wheel_friction_slip = 0.45 if hb else 1.6

	var v := linear_velocity
	apply_central_force(-v * v.length() * DRAG)
	apply_central_force(Vector3.DOWN * v.length_squared() * DOWNFORCE)

	var up := global_transform.basis.y
	apply_torque(up.cross(Vector3.UP) * 3500.0)

	var braking := brake > 0.01 or hb
	for tl in taillights:
		tl.material_override.emission_energy_multiplier = 3.5 if braking else 1.2

	if up.dot(Vector3.UP) < 0.15 and absf(speed) < 3.0:
		_flip_time += delta
		if _flip_time > 2.5:
			reset_to(_safe_spot)
			_flip_time = 0.0
	else:
		_flip_time = 0.0

	_safe_timer += delta
	if _safe_timer > 2.0 and up.dot(Vector3.UP) > 0.92 and absf(speed) < 40.0:
		_safe_timer = 0.0
		_safe_spot = global_transform

	if racing and Input.is_action_just_pressed("reset_car"):
		reset_to(_safe_spot)

func reset_to(xform: Transform3D) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	var fwd := -xform.basis.z
	var heading := atan2(-fwd.x, -fwd.z)
	var p := xform.origin
	p.y = World.height(p.x, p.z) + 1.3
	global_transform = Transform3D(Basis(Vector3.UP, heading), p)
	steer_angle = 0.0

func _prop_exists(obj: Object, prop: String) -> bool:
	for p in obj.get_property_list():
		if p.name == prop:
			return true
	return false

func _safe_set(obj: Object, prop: String, value: Variant) -> void:
	if _prop_exists(obj, prop):
		obj.set(prop, value)
