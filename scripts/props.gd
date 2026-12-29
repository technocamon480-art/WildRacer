extends Node3D
## Festival site: stage, containers, start arch, ramps, boost pads, trees, rocks,
## light poles, flags and hot-air balloons.

const TREE_COUNT := 150
const ROCK_COUNT := 60

var _props_body: StaticBody3D
var _balloons: Array[Node3D] = []
var _flags: Array[MeshInstance3D] = []
var _time := 0.0

func _ready() -> void:
	_props_body = StaticBody3D.new()
	add_child(_props_body)
	_build_festival()
	_build_ramps()
	_build_boost_pads()
	_build_trees()
	_build_rocks()
	_build_light_poles()
	_build_balloons()

func _process(delta: float) -> void:
	_time += delta
	for b in _balloons:
		var i := float(b.get_index())
		b.position += Vector3(sin(_time * 0.12 + i) * 3.0, sin(_time * 0.25 + i) * 0.6, cos(_time * 0.09 + i * 2.0) * 3.0) * delta
	for f in _flags:
		f.rotation.y = sin(_time * 1.6 + f.position.x) * 0.14

# ---------------------------------------------------------------- helpers

func _mat(color: Color, metallic := 0.0, roughness := 0.7, emission := Color(0, 0, 0), emission_energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	return m

func _box(parent: Node3D, size: Vector3, material: StandardMaterial3D, xform: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)
	mi.transform = xform
	return mi

func _cylinder(parent: Node3D, radius: float, height: float, material: StandardMaterial3D, xform: Transform3D, radial_steps := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = radial_steps
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)
	mi.transform = xform
	return mi

func _add_collision(shape: Shape3D, xform: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	_props_body.add_child(cs)
	cs.transform = xform

func _box_collision(size: Vector3, xform: Transform3D) -> void:
	var s := BoxShape3D.new()
	s.size = size
	_add_collision(s, xform)

# ---------------------------------------------------------------- festival

func _build_festival() -> void:
	var g0 := World.height(0, 0)
	var dark := _mat(Color(0.15, 0.16, 0.19), 0.2, 0.6)

	# Stage
	var stage_xf := Transform3D(Basis(), Vector3(0, g0 + 3.0, -80))
	_box(self, Vector3(26, 6, 14), dark, stage_xf)
	_box_collision(Vector3(26, 6, 14), stage_xf)
	var screen_xf := Transform3D(Basis(), Vector3(0, g0 + 3.6, -72.8))
	_box(self, Vector3(20, 4.5, 0.4), _mat(Color(0.05, 0.05, 0.08), 0.0, 0.4, Color(0.9, 0.2, 0.8), 1.4), screen_xf)

	# Containers
	var colors := [Color(0.85, 0.25, 0.2), Color(0.2, 0.5, 0.85), Color(0.9, 0.7, 0.15), Color(0.25, 0.7, 0.4), Color(0.7, 0.3, 0.7)]
	var spots := [Vector3(28, 0, -58), Vector3(-30, 0, -52), Vector3(34, 0, 22), Vector3(-36, 0, 30), Vector3(6, 0, 74)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var g := World.height(p.x, p.z)
		var yaw := randf_range(-0.6, 0.6)
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, g + 1.3, p.z))
		_box(self, Vector3(6, 2.6, 2.6), _mat(colors[i], 0.3, 0.55), xf)
		_box_collision(Vector3(6, 2.6, 2.6), xf)

	# Start arch
	var pillar_mat := _mat(Color(0.9, 0.25, 0.15), 0.2, 0.5)
	for sx in [-7.0, 7.0]:
		var xf := Transform3D(Basis(), Vector3(sx, g0 + 3.0, -46))
		_box(self, Vector3(0.7, 6, 0.7), pillar_mat, xf)
		_box_collision(Vector3(0.7, 6, 0.7), xf)
	var beam_xf := Transform3D(Basis(), Vector3(0, g0 + 6.4, -46))
	_box(self, Vector3(15.4, 1.1, 1.1), _mat(Color(0.95, 0.3, 0.1), 0.2, 0.5, Color(1, 0.35, 0.1), 1.0), beam_xf)

	# Flags
	var flag_colors := [Color(1, 0.2, 0.3), Color(0.2, 0.8, 1), Color(1, 0.85, 0.1), Color(0.6, 0.3, 1)]
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var p := Vector3(cos(ang) * 46.0, 0, sin(ang) * 46.0)
		var g := World.height(p.x, p.z)
		var pole_xf := Transform3D(Basis(), Vector3(p.x, g + 2.6, p.z))
		_cylinder(self, 0.09, 5.2, dark, pole_xf, 8)
		var fm := _mat(flag_colors[i % 4], 0.0, 0.7)
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var flag := _box(self, Vector3(3.0, 1.9, 0.06), fm, Transform3D(Basis(), Vector3(p.x + 1.5, g + 4.2, p.z)))
		_flags.append(flag)

# ---------------------------------------------------------------- ramps

func _build_ramps() -> void:
	var mat := _mat(Color(0.88, 0.32, 0.14), 0.25, 0.45)
	var stripe := _mat(Color(1, 0.9, 0.2), 0.0, 0.4, Color(1, 0.85, 0.1), 1.6)
	var defs := [
		{"pos": Vector3(0, 0, 58), "rot": 0.0},
		{"pos": Vector3(58, 0, 0), "rot": 90.0},
		{"pos": Vector3(-58, 0, 0), "rot": -90.0},
	]
	for d in defs:
		var p: Vector3 = d["pos"]
		var g := World.height(p.x, p.z)
		var basis: Basis = Basis(Vector3.UP, deg_to_rad(d["rot"])) * Basis(Vector3.RIGHT, deg_to_rad(-14.0))
		var xf := Transform3D(basis, Vector3(p.x, g + 0.95, p.z))
		_box(self, Vector3(8, 0.5, 13), mat, xf)
		_box_collision(Vector3(8, 0.5, 13), xf)
		_box(self, Vector3(8.2, 0.08, 1.8), stripe, xf * Transform3D(Basis(), Vector3(0, 0.3, 3.5)))

# ---------------------------------------------------------------- boost pads

func _build_boost_pads() -> void:
	var mat := _mat(Color(0.1, 0.9, 1.0), 0.0, 0.3, Color(0.1, 0.9, 1.0), 2.2)
	var defs := [
		{"pos": Vector3(0, 0, 18), "rot": 0.0},
		{"pos": Vector3(-140, 0, 170), "rot": 40.0},
		{"pos": Vector3(170, 0, 150), "rot": -35.0},
	]
	for d in defs:
		var p: Vector3 = d["pos"]
		var g := World.height(p.x, p.z)
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(d["rot"])), Vector3(p.x, g + 0.12, p.z))
		_box(self, Vector3(8, 0.25, 13), mat, xf)
		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(8, 6, 13)
		cs.shape = bs
		area.add_child(cs)
		add_child(area)
		area.global_transform = xf
		area.set_meta("cooldown", 0.0)
		area.body_entered.connect(_on_boost_pad.bind(area))

func _on_boost_pad(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	if float(area.get_meta("cooldown", 0.0)) > 0.0:
		return
	area.set_meta("cooldown", 2.0)
	body.boost_meter = minf(1.0, body.boost_meter + 0.45)
	Game.play_sfx("boost")

# ---------------------------------------------------------------- vegetation

func _build_trees() -> void:
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.28
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 4.5
	trunk_mm.mesh = trunk_mesh
	trunk_mm.use_colors = true
	var canopy_mm := MultiMesh.new()
	canopy_mm.transform_format = MultiMesh.TRANSFORM_3D
	var canopy_mesh := CylinderMesh.new()
	canopy_mesh.top_radius = 0.0
	canopy_mesh.bottom_radius = 2.9
	canopy_mesh.height = 7.5
	canopy_mesh.radial_segments = 8
	canopy_mesh.rings = 1
	canopy_mm.mesh = canopy_mesh
	canopy_mm.use_colors = true
	trunk_mm.instance_count = TREE_COUNT
	canopy_mm.instance_count = TREE_COUNT
	var trunk_mat := _mat(Color(0.32, 0.22, 0.13), 0.0, 0.9)
	var canopy_mat := _mat(Color(0.20, 0.38, 0.16), 0.0, 0.9)
	trunk_mat.vertex_color_use_as_albedo = true
	canopy_mat.vertex_color_use_as_albedo = true
	var trunk_mi := MultiMeshInstance3D.new()
	trunk_mi.multimesh = trunk_mm
	trunk_mi.material_override = trunk_mat
	add_child(trunk_mi)
	var canopy_mi := MultiMeshInstance3D.new()
	canopy_mi.multimesh = canopy_mm
	canopy_mi.material_override = canopy_mat
	add_child(canopy_mi)

	for i in TREE_COUNT:
		var p := World.random_ground_point(140.0, 700.0, 0.30)
		var s := randf_range(0.8, 1.7)
		var basis := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s, s))
		var trunk_xf := Transform3D(basis, p + Vector3(0, 2.25 * s, 0))
		var canopy_xf := Transform3D(basis, p + Vector3(0, 7.6 * s, 0))
		trunk_mm.set_instance_transform(i, trunk_xf)
		canopy_mm.set_instance_transform(i, canopy_xf)
		trunk_mm.set_instance_color(i, Color(0.30, 0.20, 0.11).lightened(randf() * 0.15))
		canopy_mm.set_instance_color(i, Color(0.16, 0.36, 0.14).lightened(randf() * 0.25))
		if p.length() < 330.0:
			var cs := CylinderShape3D.new()
			cs.radius = 0.5 * s
			cs.height = 4.5 * s
			_add_collision(cs, Transform3D(Basis(), p + Vector3(0, 2.25 * s, 0)))

func _build_rocks() -> void:
	var rock_mm := MultiMesh.new()
	rock_mm.transform_format = MultiMesh.TRANSFORM_3D
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 1.7
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 5
	rock_mm.mesh = rock_mesh
	rock_mm.use_colors = true
	rock_mm.instance_count = ROCK_COUNT
	var rock_mat := _mat(Color(0.45, 0.43, 0.40), 0.0, 0.95)
	rock_mat.vertex_color_use_as_albedo = true
	var rock_mi := MultiMeshInstance3D.new()
	rock_mi.multimesh = rock_mm
	rock_mi.material_override = rock_mat
	add_child(rock_mi)
	for i in ROCK_COUNT:
		var p := World.random_ground_point(110.0, 750.0, 0.55)
		var s := randf_range(0.6, 2.4)
		var basis := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s * randf_range(0.6, 1.0), s))
		var xf := Transform3D(basis, p + Vector3(0, 0.35 * s, 0))
		rock_mm.set_instance_transform(i, xf)
		rock_mm.set_instance_color(i, Color(0.42, 0.40, 0.38).lightened(randf() * 0.25))
		if p.length() < 330.0:
			var cs := SphereShape3D.new()
			cs.radius = 1.0 * s
			_add_collision(cs, Transform3D(Basis(), p + Vector3(0, 0.35 * s, 0)))

# ---------------------------------------------------------------- dressing

func _build_light_poles() -> void:
	var dark := _mat(Color(0.12, 0.13, 0.15), 0.3, 0.5)
	var lamp := _mat(Color(1, 0.9, 0.6), 0.0, 0.4, Color(1, 0.85, 0.5), 2.5)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.4
		var p := Vector3(cos(ang) * 34.0, 0, sin(ang) * 34.0)
		var g := World.height(p.x, p.z)
		_cylinder(self, 0.12, 7.0, dark, Transform3D(Basis(), Vector3(p.x, g + 3.5, p.z)), 8)
		var bulb := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.35
		bm.height = 0.7
		bm.radial_segments = 10
		bm.rings = 6
		bulb.mesh = bm
		bulb.material_override = lamp
		add_child(bulb)
		bulb.position = Vector3(p.x, g + 7.1, p.z)
		var cs := CylinderShape3D.new()
		cs.radius = 0.22
		cs.height = 7.0
		_add_collision(cs, Transform3D(Basis(), Vector3(p.x, g + 3.5, p.z)))

func _build_balloons() -> void:
	var colors := [Color(0.9, 0.25, 0.3), Color(0.2, 0.6, 0.95), Color(0.95, 0.75, 0.15)]
	var spots := [Vector3(210, 75, 300), Vector3(-270, 95, -190), Vector3(70, 115, -430)]
	for i in 3:
		var b := Node3D.new()
		add_child(b)
		b.position = spots[i]
		var env := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 7.0
		sm.height = 15.0
		sm.radial_segments = 14
		sm.rings = 9
		env.mesh = sm
		env.material_override = _mat(colors[i], 0.0, 0.6)
		b.add_child(env)
		var basket := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.4, 1.8, 2.4)
		basket.mesh = bm
		basket.material_override = _mat(Color(0.35, 0.24, 0.14), 0.0, 0.9)
		basket.position = Vector3(0, -9.5, 0)
		b.add_child(basket)
		_balloons.append(b)
