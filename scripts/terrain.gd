extends StaticBody3D
## Builds the valley terrain (visual mesh + trimesh collision) from World's height field.

const SEGMENTS := 170

func _ready() -> void:
	_build()

func _build() -> void:
	var size := World.MAP_SIZE
	var step := size / float(SEGMENTS)
	var half := size * 0.5
	var cols := SEGMENTS + 1

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic = 0.0
	st.set_material(mat)

	for iz in cols:
		for ix in cols:
			var x := -half + ix * step
			var z := -half + iz * step
			var h := World.height(x, z)
			st.set_color(_color_for(x, z, h))
			st.add_vertex(Vector3(x, h, z))

	for iz in SEGMENTS:
		for ix in SEGMENTS:
			var i0 := iz * cols + ix
			var i1 := i0 + 1
			var i2 := i0 + cols
			var i3 := i2 + 1
			st.add_index(i0)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i3)

	st.generate_normals()
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)

	var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)

func _color_for(x: float, z: float, h: float) -> Color:
	var sand := Color(0.83, 0.72, 0.52)
	var grass := Color(0.28, 0.45, 0.20)
	var dry := Color(0.56, 0.52, 0.29)
	var rock := Color(0.44, 0.41, 0.38)
	var snow := Color(0.93, 0.95, 0.98)
	var d := Vector2(x, z).length()
	var c := sand if d < 150.0 else grass.lerp(dry, clampf((d - 150.0) / 300.0, 0.0, 1.0))
	c = c.lerp(rock, smoothstep(0.22, 0.5, World.slope(x, z)))
	c = c.lerp(snow, smoothstep(58.0, 100.0, h))
	return c
