extends CanvasLayer
## All 2D interface: title menu, HUD, pause and results.

var _hud: Control
var _menu: Control
var _pause: Control
var _results: Control
var _speed: Label
var _boost: ProgressBar
var _time: Label
var _gate: Label
var _best: Label
var _msg: Label
var _countdown: Label
var _arrow: Polygon2D
var _dist: Label
var _results_time: Label
var _results_best: Label
var _results_title: Label
var _msg_time := 0.0

func _ready() -> void:
	_build_hud()
	_build_menu()
	_build_pause()
	_build_results()
	Game.mode_changed.connect(_on_mode_changed)
	Game.countdown_changed.connect(_on_countdown)
	Game.race_started.connect(_on_race_started)
	Game.gate_passed.connect(func(idx: int) -> void: _show_msg("GATE %d" % idx))
	_on_mode_changed(Game.mode)

# ---------------------------------------------------------------- widgets

func _style(bg: Color, radius := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	return sb

func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 56)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", _style(Color(0.10, 0.15, 0.22, 0.92)))
	b.add_theme_stylebox_override("hover", _style(Color(0.18, 0.28, 0.40, 0.95)))
	b.add_theme_stylebox_override("pressed", _style(Color(0.07, 0.10, 0.16, 1.0)))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0)))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _dim(parent: Control, alpha: float) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)

# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)

	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-150, 10)
	top.add_theme_constant_override("separation", 0)
	_hud.add_child(top)
	_time = _label(top, "0:00.00", 34, Color(1, 1, 1))
	_gate = _label(top, "GATE 0/13", 20, Color(0.55, 0.95, 1.0))
	_best = _label(top, "BEST --:--.--", 16, Color(0.75, 0.78, 0.85))
	for l in [_time, _gate, _best]:
		l.custom_minimum_size = Vector2(300, 0)

	var br := VBoxContainer.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.position = Vector2(-260, -120)
	br.add_theme_constant_override("separation", 0)
	_hud.add_child(br)
	_speed = _label(br, "0", 66, Color(1, 1, 1))
	_speed.custom_minimum_size = Vector2(260, 0)
	_label(br, "km/h", 18, Color(0.7, 0.75, 0.82))

	var bl := VBoxContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.position = Vector2(24, -86)
	bl.add_theme_constant_override("separation", 6)
	_hud.add_child(bl)
	_label(bl, "BOOST", 15, Color(0.55, 0.95, 1.0))
	_boost = ProgressBar.new()
	_boost.custom_minimum_size = Vector2(230, 16)
	_boost.min_value = 0.0
	_boost.max_value = 1.0
	_boost.value = 1.0
	_boost.show_percentage = false
	_boost.add_theme_stylebox_override("fill", _style(Color(0.15, 0.9, 1.0), 5))
	_boost.add_theme_stylebox_override("background", _style(Color(0.08, 0.10, 0.14, 0.85), 5))
	bl.add_child(_boost)

	_msg = _label(_hud, "", 46, Color(1, 0.9, 0.4))
	_msg.set_anchors_preset(Control.PRESET_CENTER)
	_msg.position = Vector2(-300, -60)
	_msg.custom_minimum_size = Vector2(600, 60)
	_msg.visible = false

	_countdown = _label(_hud, "", 150, Color(1, 0.95, 0.6))
	_countdown.set_anchors_preset(Control.PRESET_CENTER)
	_countdown.position = Vector2(-200, -170)
	_countdown.custom_minimum_size = Vector2(400, 200)
	_countdown.visible = false

	_arrow = Polygon2D.new()
	_arrow.polygon = PackedVector2Array([Vector2(20, 0), Vector2(-14, -14), Vector2(-7, 0), Vector2(-14, 14)])
	_arrow.color = Color(0.25, 0.95, 1.0)
	_hud.add_child(_arrow)
	_arrow.visible = false

	_dist = _label(_hud, "", 18, Color(0.8, 0.95, 1.0))
	_dist.visible = false

# ---------------------------------------------------------------- screens

func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	_dim(_menu, 0.7)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	_label(box, "WILDRACER", 96, Color(1.0, 0.42, 0.08))
	_label(box, "OPEN VALLEY · ARCADE RACING", 22, Color(0.75, 0.85, 1.0))
	_label(box, " ", 8, Color.WHITE)
	_button(box, "START RACE", func() -> void: Game.start_race())
	_button(box, "QUIT", func() -> void: get_tree().quit())
	_label(box, "WASD / arrows drive · SPACE handbrake · SHIFT boost", 16, Color(0.6, 0.68, 0.8))
	_label(box, "R reset car · ESC pause", 16, Color(0.6, 0.68, 0.8))

func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause)
	_dim(_pause, 0.6)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	_label(box, "PAUSED", 64, Color(1, 1, 1))
	_button(box, "RESUME", func() -> void: Game.toggle_pause())
	_button(box, "RESTART RACE", func() -> void: Game.start_race())
	_button(box, "QUIT TO MENU", func() -> void: Game.quit_to_menu())

func _build_results() -> void:
	_results = Control.new()
	_results.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_results)
	_dim(_results, 0.72)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	_results_title = _label(box, "FINISH!", 72, Color(0.4, 1.0, 0.6))
	_results_time = _label(box, "0:00.00", 40, Color(1, 1, 1))
	_results_best = _label(box, "", 20, Color(0.75, 0.8, 0.9))
	_label(box, " ", 8, Color.WHITE)
	_button(box, "RESTART", func() -> void: Game.start_race())
	_button(box, "MENU", func() -> void: Game.quit_to_menu())

# ---------------------------------------------------------------- updates

func _process(delta: float) -> void:
	if _msg_time > 0.0:
		_msg_time -= delta
		if _msg_time <= 0.0:
			_msg.visible = false
	var car := get_tree().get_first_node_in_group("player")
	if Game.mode == Game.Mode.RACING or Game.mode == Game.Mode.COUNTDOWN:
		if car:
			_speed.text = "%d" % int(round(car.speed * 3.6))
			_boost.value = car.boost_meter
		_time.text = Game.fmt_time(Game.race_time)
		_gate.text = "GATE %d/%d" % [Game.gate_index, World.gate_count()]
	_best.text = "BEST " + (Game.fmt_time(Game.best_time) if Game.best_time > 0.0 else "--:--.--")
	_update_arrow()

func _update_arrow() -> void:
	if Game.mode != Game.Mode.RACING:
		_arrow.visible = false
		_dist.visible = false
		return
	var car := get_tree().get_first_node_in_group("player")
	var cam := get_viewport().get_camera_3d()
	if car == null or cam == null:
		return
	var gate_pos := World.gate_position(Game.gate_index)
	var vp := get_viewport().get_visible_rect().size
	var p := cam.unproject_position(gate_pos)
	if cam.is_position_behind(gate_pos):
		p = Vector2(vp.x - p.x, vp.y - p.y)
	var margin := 80.0
	var target := Vector2(clampf(p.x, margin, vp.x - margin), clampf(p.y, margin, vp.y - margin))
	var center := vp * 0.5
	_arrow.visible = true
	_arrow.position = target
	_arrow.rotation = (target - center).angle()
	_dist.visible = true
	_dist.text = "%d m" % int(car.global_position.distance_to(gate_pos))
	_dist.position = target + Vector2(-24, 40)

func _show_msg(text: String) -> void:
	_msg.text = text
	_msg.visible = true
	_msg_time = 1.4

func _on_countdown(value: int) -> void:
	_countdown.visible = true
	_countdown.text = str(value)

func _on_race_started() -> void:
	_countdown.visible = false
	_show_msg("GO!")

func _on_mode_changed(m: int) -> void:
	_msg.visible = false
	_countdown.visible = false
	match m:
		Game.Mode.MENU:
			_menu.visible = true
			_hud.visible = false
			_pause.visible = false
			_results.visible = false
		Game.Mode.COUNTDOWN, Game.Mode.RACING:
			_menu.visible = false
			_hud.visible = true
			_pause.visible = false
			_results.visible = false
			if m == Game.Mode.COUNTDOWN:
				_countdown.visible = true
				_countdown.text = "3"
		Game.Mode.PAUSED:
			_pause.visible = true
		Game.Mode.RESULTS:
			_menu.visible = false
			_hud.visible = false
			_pause.visible = false
			_results.visible = true
			_results_time.text = Game.fmt_time(Game.race_time)
			if Game.last_was_best:
				_results_title.text = "NEW BEST!"
				_results_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			else:
				_results_title.text = "FINISH!"
				_results_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
			_results_best.text = "BEST  " + Game.fmt_time(Game.best_time)
