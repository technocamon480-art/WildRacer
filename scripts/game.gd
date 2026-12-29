extends Node
## Global game state, input registration, audio and persistence.

enum Mode { MENU, COUNTDOWN, RACING, PAUSED, RESULTS }

const SAVE_PATH := "user://save.cfg"

var mode: Mode = Mode.MENU
var race_time := 0.0
var gate_index := 0
var best_time := 0.0
var last_was_best := false

var engine_player: AudioStreamPlayer
var sfx_players: Dictionary = {}

var _cd_timer := 0.0
var _cd_value := 0

signal mode_changed(new_mode: Mode)
signal countdown_changed(value: int)
signal race_started
signal gate_passed(index: int)
signal race_finished(time_sec: float)

func _ready() -> void:
	_register_input()
	_load_save()
	_setup_audio()

func _process(delta: float) -> void:
	if mode == Mode.RACING:
		race_time += delta
	elif mode == Mode.COUNTDOWN:
		_cd_timer -= delta
		var v := int(ceil(_cd_timer))
		if v != _cd_value and v > 0:
			_cd_value = v
			countdown_changed.emit(v)
			play_sfx("count")
		if _cd_timer <= 0.0:
			mode = Mode.RACING
			mode_changed.emit(mode)
			race_started.emit()
			play_sfx("go")
	_update_engine()

# ---------------------------------------------------------------- flow

func start_race() -> void:
	race_time = 0.0
	gate_index = 0
	last_was_best = false
	mode = Mode.COUNTDOWN
	_cd_timer = 3.0
	_cd_value = 0
	mode_changed.emit(mode)

func toggle_pause() -> void:
	if mode == Mode.RACING:
		mode = Mode.PAUSED
		mode_changed.emit(mode)
	elif mode == Mode.PAUSED:
		mode = Mode.RACING
		mode_changed.emit(mode)

func quit_to_menu() -> void:
	mode = Mode.MENU
	mode_changed.emit(mode)

func on_gate_passed(index: int) -> void:
	if mode != Mode.RACING or index != gate_index:
		return
	gate_index += 1
	play_sfx("ring")
	var car := get_tree().get_first_node_in_group("player")
	if car:
		car.boost_meter = minf(1.0, car.boost_meter + 0.3)
	gate_passed.emit(gate_index)
	if gate_index >= World.gate_count():
		finish_race()

func finish_race() -> void:
	mode = Mode.RESULTS
	if best_time <= 0.0 or race_time < best_time:
		best_time = race_time
		last_was_best = true
		_save()
	else:
		last_was_best = false
	play_sfx("finish")
	race_finished.emit(race_time)
	mode_changed.emit(mode)

# ---------------------------------------------------------------- audio

func play_sfx(n: StringName) -> void:
	var p := sfx_players.get(n) as AudioStreamPlayer
	if p:
		p.play()

func _setup_audio() -> void:
	engine_player = AudioStreamPlayer.new()
	add_child(engine_player)
	var stream := load("res://assets/sfx/engine_loop.wav")
	if stream:
		engine_player.stream = stream
		var wav := stream as AudioStreamWAV
		if wav:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / 2
		engine_player.volume_db = -70.0
	for n in ["ring", "boost", "count", "go", "finish", "click"]:
		var s := load("res://assets/sfx/%s.wav" % n)
		if s:
			var p := AudioStreamPlayer.new()
			p.stream = s
			add_child(p)
			sfx_players[n] = p

func _update_engine() -> void:
	if engine_player == null or engine_player.stream == null:
		return
	var car := get_tree().get_first_node_in_group("player")
	var running := mode == Mode.RACING or mode == Mode.COUNTDOWN
	if running and car:
		engine_player.volume_db = lerp(engine_player.volume_db, -13.0, 0.08)
		engine_player.pitch_scale = clampf(0.5 + absf(car.speed) / 38.0, 0.5, 2.1)
		if not engine_player.playing:
			engine_player.play()
	else:
		engine_player.volume_db = lerp(engine_player.volume_db, -70.0, 0.08)

# ---------------------------------------------------------------- save

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_time = cfg.get_value("race", "best_time", 0.0)

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("race", "best_time", best_time)
	cfg.save(SAVE_PATH)

# ---------------------------------------------------------------- utils

func fmt_time(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	var cs := int(t * 100.0) % 100
	return "%d:%02d.%02d" % [m, s, cs]

# ---------------------------------------------------------------- input

func _register_input() -> void:
	_key_action("accelerate", [KEY_W, KEY_UP])
	_key_action("brake", [KEY_S, KEY_DOWN])
	_key_action("steer_left", [KEY_A, KEY_LEFT])
	_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_key_action("handbrake", [KEY_SPACE])
	_key_action("boost", [KEY_SHIFT])
	_key_action("reset_car", [KEY_R])
	_key_action("pause", [KEY_ESCAPE])
	_joy_axis_action("steer_left", JOY_AXIS_LEFT_X, -1.0)
	_joy_axis_action("steer_right", JOY_AXIS_LEFT_X, 1.0)
	_joy_axis_action("accelerate", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_joy_axis_action("brake", JOY_AXIS_TRIGGER_LEFT, 1.0)

func _key_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _joy_axis_action(action: StringName, axis: int, value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)
