extends CanvasLayer
class_name RaceHud

## In-race HUD: timer, speed, finish results panel and touch controls.

signal restart_requested

var timer_label: Label
var speed_label: Label
var results_layer: Control
var results_title: Label
var results_time: Label
var restart_button: Button
var touch_controls: Control

func _ready() -> void:
	layer = 10
	_build_hud()
	_build_results()
	_build_touch_controls()

func _build_hud() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var box := VBoxContainer.new()
	box.name = "Stats"
	box.position = Vector2(26.0, 20.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	root.add_child(box)

	timer_label = _make_label("00:00.00", 34)
	box.add_child(timer_label)
	speed_label = _make_label("0 km/h", 22)
	box.add_child(speed_label)

func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.12, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _build_results() -> void:
	results_layer = Control.new()
	results_layer.name = "ResultsLayer"
	results_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results_layer.visible = false
	add_child(results_layer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 34)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)

	results_title = _make_label("RACE COMPLETE", 40)
	results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(results_title)

	results_time = _make_label("Time 00:00.00", 30)
	results_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(results_time)

	restart_button = Button.new()
	restart_button.text = "RACE AGAIN"
	restart_button.custom_minimum_size = Vector2(280.0, 72.0)
	restart_button.add_theme_font_size_override("font_size", 28)
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.add_theme_stylebox_override("normal", _button_style(Color(0.86, 0.16, 0.14)))
	restart_button.add_theme_stylebox_override("hover", _button_style(Color(0.94, 0.24, 0.20)))
	restart_button.add_theme_stylebox_override("pressed", _button_style(Color(0.70, 0.10, 0.10)))
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	box.add_child(restart_button)

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.07, 0.14, 0.86)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.60, 0.76, 0.95, 0.5)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 18
	return sb

func _button_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

func _build_touch_controls() -> void:
	if not (DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")):
		return
	touch_controls = Control.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(touch_controls)

	var left := _make_touch_button("LEFT", "ui_left")
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.position = Vector2(30.0, -190.0)
	left.size = Vector2(150.0, 150.0)
	touch_controls.add_child(left)

	var right := _make_touch_button("RIGHT", "ui_right")
	right.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	right.position = Vector2(200.0, -190.0)
	right.size = Vector2(150.0, 150.0)
	touch_controls.add_child(right)

	var jump := _make_touch_button("JUMP", "ui_accept")
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.position = Vector2(-190.0, -164.0)
	jump.size = Vector2(160.0, 130.0)
	touch_controls.add_child(jump)

	# Keep touch buttons anchored to the bottom corners when resized.
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.offset_left = 30.0
	left.offset_right = 180.0
	left.offset_top = -190.0
	left.offset_bottom = -40.0
	right.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	right.offset_left = 200.0
	right.offset_right = 350.0
	right.offset_top = -190.0
	right.offset_bottom = -40.0
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.offset_left = -190.0
	jump.offset_right = -30.0
	jump.offset_top = -164.0
	jump.offset_bottom = -34.0

func _make_touch_button(text: String, action: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	b.add_theme_stylebox_override("normal", _touch_style())
	b.add_theme_stylebox_override("hover", _touch_style())
	b.add_theme_stylebox_override("pressed", _touch_style())
	b.modulate = Color(1, 1, 1, 0.8)
	b.button_down.connect(func() -> void: Input.action_press(action))
	b.button_up.connect(func() -> void: Input.action_release(action))
	return b

func _touch_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.16, 0.26, 0.35)
	sb.border_color = Color(1, 1, 1, 0.55)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 75
	sb.corner_radius_top_right = 75
	sb.corner_radius_bottom_left = 75
	sb.corner_radius_bottom_right = 75
	return sb

func set_stats(time_seconds: float, speed_mps: float) -> void:
	if timer_label != null:
		timer_label.text = format_time(time_seconds)
	if speed_label != null:
		speed_label.text = "%d km/h" % int(round(speed_mps * 3.6))

func show_results(time_seconds: float, dnf: bool) -> void:
	results_layer.visible = true
	results_title.text = "OUT OF BOUNDS" if dnf else "RACE COMPLETE"
	results_time.text = ("Time " + format_time(time_seconds)) if not dnf else "You left the course"
	if touch_controls != null:
		touch_controls.visible = false
	Input.action_release("ui_left")
	Input.action_release("ui_right")
	Input.action_release("ui_accept")

static func format_time(seconds: float) -> String:
	var total_ms := int(round(seconds * 1000.0))
	var minutes := total_ms / 60000
	var secs := (total_ms / 1000) % 60
	var ms := total_ms % 1000
	return "%02d:%02d.%03d" % [minutes, secs, ms]
