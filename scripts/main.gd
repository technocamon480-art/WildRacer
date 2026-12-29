extends Node3D
## Builds the whole game at runtime and wires the flow together.

var player: VehicleBody3D
var camera: Camera3D
var ui: CanvasLayer
var rings: Array[Node3D] = []
var rivals: Array[Node3D] = []

func _ready() -> void:
	_build_environment()
	_build_world()
	_build_rings()
	_build_player()
	_build_rivals()
	_build_camera()
	_build_ui()
	Game.mode_changed.connect(_on_mode_changed)
	Game.gate_passed.connect(_on_gate_passed)
	_on_mode_changed(Game.mode)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Game.toggle_pause()

# ---------------------------------------------------------------- scene

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.18, 0.40, 0.75)
	mat.sky_horizon_color = Color(0.96, 0.63, 0.38)
	mat.ground_bottom_color = Color(0.22, 0.18, 0.15)
	mat.ground_horizon_color = Color(0.86, 0.55, 0.35)
	_safe_set(mat, "sun_angle_max", 14.0)
	_safe_set(mat, "sun_curve", 0.35)
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.90, 0.62, 0.42)
	env.fog_density = 0.0016
	env.glow_enabled = true
	env.glow_intensity = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.shadow_enabled = true
	_safe_set(sun, "directional_shadow_max_distance", 450.0)
	add_child(sun)

func _build_world() -> void:
	var terrain := preload("res://scripts/terrain.gd").new()
	add_child(terrain)
	var props := preload("res://scripts/props.gd").new()
	add_child(props)

func _build_rings() -> void:
	for i in World.gate_count():
		var ring := preload("res://scripts/ring.gd").new()
		ring.gate_index = i
		add_child(ring)
		ring.global_position = World.gate_position(i)
		ring.look_at(World.gate_position(i + 1), Vector3.UP)
		rings.append(ring)

func _build_player() -> void:
	player = preload("res://scripts/car.gd").new()
	player.car_color = Color(1.0, 0.35, 0.08)
	add_child(player)
	_place_car(player, World.spawn_position(), World.spawn_heading())

func _build_rivals() -> void:
	var colors := [Color(0.2, 0.65, 1.0), Color(0.95, 0.75, 0.1), Color(0.3, 0.9, 0.5)]
	for i in 3:
		var ai := preload("res://scripts/ai_car.gd").new()
		ai.car_color = colors[i]
		add_child(ai)
		var p := _rival_spawn(i)
		ai.global_transform = Transform3D(Basis(Vector3.UP, World.spawn_heading()), p)
		ai.waypoint = i % World.gate_count()
		rivals.append(ai)

func _build_camera() -> void:
	camera = preload("res://scripts/car_camera.gd").new()
	add_child(camera)
	camera.setup(player)
	camera.snap()

func _build_ui() -> void:
	ui = preload("res://scripts/ui.gd").new()
	add_child(ui)

# ---------------------------------------------------------------- helpers

func _rival_spawn(i: int) -> Vector3:
	var offset := Vector3((i - 1) * 5.5, 0.0, 7.0 + 4.0 * i)
	var p := World.spawn_position() + offset
	p.y = World.height(p.x, p.z) + 1.0
	return p

func _place_car(car: Node3D, pos: Vector3, heading: float) -> void:
	car.global_transform = Transform3D(Basis(Vector3.UP, heading), pos)

func _highlight_gate(index: int) -> void:
	for j in rings.size():
		rings[j].set_active(j == index)

func _reset_race() -> void:
	Game.gate_index = 0
	_place_car(player, World.spawn_position(), World.spawn_heading())
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.boost_meter = 1.0
	for i in rivals.size():
		var ai := rivals[i]
		ai.global_transform = Transform3D(Basis(Vector3.UP, World.spawn_heading()), _rival_spawn(i))
		ai.waypoint = i % World.gate_count()
		ai.linear_velocity = Vector3.ZERO
	camera.snap()
	_highlight_gate(0)

# ---------------------------------------------------------------- events

func _on_mode_changed(m: int) -> void:
	if m == Game.Mode.COUNTDOWN or m == Game.Mode.MENU:
		_reset_race()

func _on_gate_passed(index: int) -> void:
	_highlight_gate(index)

func _safe_set(obj: Object, prop: String, value: Variant) -> void:
	if _prop_exists(obj, prop):
		obj.set(prop, value)

func _prop_exists(obj: Object, prop: String) -> bool:
	for p in obj.get_property_list():
		if p.name == prop:
			return true
	return false
