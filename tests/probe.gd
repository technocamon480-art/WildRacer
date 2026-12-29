extends Node
## Dev-only scene that dumps ClassDB info so we can verify the Godot 4.8 API.

func _ready() -> void:
	_dump_props("VehicleBody3D")
	_dump_props("VehicleWheel3D")
	_dump_props("TorusMesh")
	_dump_props("FastNoiseLite")
	_dump_props("ConcavePolygonShape3D")
	_dump_props("ArrayMesh")
	_dump_props("SurfaceTool")
	_dump_props("AudioStreamWAV")
	_dump_props("Camera3D")
	_dump_props("MultiMesh")
	_dump_props("Environment")
	_dump_props("ProceduralSkyMaterial")
	_dump_methods("Basis")
	_dump_methods("Transform3D")
	var consts := ClassDB.class_get_integer_constant_list("@GlobalScope")
	var joy := []
	for c in consts:
		if c.begins_with("JOY_"):
			joy.append(c)
	print("JOY CONSTANTS: ", ", ".join(joy))
	var fnl := ClassDB.class_get_integer_constant_list("FastNoiseLite")
	print("FASTNOISE CONSTANTS: ", ", ".join(fnl))
	get_tree().quit()

func _dump_props(cls: String) -> void:
	var names := []
	for p in ClassDB.class_get_property_list(cls, false):
		names.append(p.name)
	names.sort()
	print("PROPS ", cls, ": ", ", ".join(names))

func _dump_methods(cls: String) -> void:
	var names := []
	for m in ClassDB.class_get_method_list(cls, false):
		names.append(m.name)
	names.sort()
	print("METHODS ", cls, ": ", ", ".join(names))
