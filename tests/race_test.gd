extends Node
## Headless race-logic test. Instantiates the whole game, starts a race and
## teleports the player through every gate, then checks the finish triggers.
## Run: godot --headless --path . res://tests/RaceTest.tscn

var _main: Node3D
var _t := 0.0
var _teleported := false
var _result := "TIMEOUT"

func _ready() -> void:
	_main = preload("res://scenes/Main.tscn").instantiate()
	add_child(_main)

func _process(delta: float) -> void:
	_t += delta
	if Game.mode == Game.Mode.MENU and _t > 0.5 and not _teleported:
		_teleported = true
		Game.start_race()
		Game._cd_timer = 0.05
		Input.action_press("accelerate")
		print("TEST: race started")
		return
	if Game.mode == Game.Mode.RACING:
		var car: Node3D = get_tree().get_first_node_in_group("player")
		if car:
			var target: Vector3 = World.gate_position(Game.gate_index)
			var dir: Vector3 = World.gate_direction(Game.gate_index)
			var to_gate: Vector3 = target - car.global_position
			to_gate.y = 0.0
			if to_gate.length() > 12.0:
				# Teleport just before the gate facing it, drive in on the ground.
				# Three metres back keeps the approach clear of terrain bumps
				# that a scripted no-steering run would otherwise wedge into.
				var p := target - dir * 3.0
				p.y = World.height(p.x, p.z) + 0.4
				car.global_transform = Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), p)
				car.linear_velocity = dir * 16.0
				car.angular_velocity = Vector3.ZERO
			elif int(_t * 10.0) % 20 == 0:
				print("DBG t=%.1f pos=%s dist=%.1f vel=%s" % [_t, car.global_position, to_gate.length(), car.linear_velocity])
			car.boost_meter = 1.0
	if Game.mode == Game.Mode.RESULTS:
		_result = "PASSED time=%s gates=%d" % [Game.fmt_time(Game.race_time), Game.gate_index]
		_finish()
	if _t > 60.0:
		_result = "FAILED stuck at gate %d mode %d" % [Game.gate_index, Game.mode]
		_finish()

func _finish() -> void:
	Input.action_release("accelerate")
	print("TEST RESULT: ", _result)
	get_tree().quit(0 if _result.begins_with("PASSED") else 1)
