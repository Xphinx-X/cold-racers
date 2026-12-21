extends CanvasLayer
class_name RaceHud

## In-race HUD: timer, speed, frosted results dialog and touch controls.

signal restart_requested

const FROST_SHADER := preload("res://shaders/frost_panel.gdshader")
const SPEED_SHADER := preload("res://shaders/speed_lines.gdshader")
const CARD_SIZE := Vector2(600.0, 470.0)

var timer_label: Label
var speed_label: Label
var speed_overlay: ColorRect
var speed_material: ShaderMaterial
var _overlay_aspect := Vector2.ZERO
var results_layer: Control
var results_card: Control
var results_title: Label
var results_caption: Label
var results_time: Label
var restart_button: Button
var touch_controls: Control

func _ready() -> void:
	layer = 10
	_build_speed_overlay()
	_build_hud()
	_build_results()
	_build_touch_controls()

func _build_speed_overlay() -> void:
	speed_overlay = ColorRect.new()
	speed_overlay.name = "SpeedOverlay"
	speed_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	speed_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_overlay.visible = false
	speed_material = ShaderMaterial.new()
	speed_material.shader = SPEED_SHADER
	speed_overlay.material = speed_material
	add_child(speed_overlay)

func _process(_delta: float) -> void:
	if speed_material == null:
		return
	var vs := get_viewport().get_visible_rect().size
	if vs != _overlay_aspect and vs.y > 0.0:
		_overlay_aspect = vs
		speed_material.set_shader_parameter("aspect", vs.x / vs.y)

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

	timer_label = _make_label("00:00.000", 34)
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

# ------------------------------------------------------------------- results

func _build_results() -> void:
	results_layer = Control.new()
	results_layer.name = "ResultsLayer"
	results_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	results_layer.visible = false
	add_child(results_layer)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.11, 0.48)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results_layer.add_child(center)

	results_card = Control.new()
	results_card.name = "FrostCard"
	results_card.custom_minimum_size = CARD_SIZE
	results_card.pivot_offset = CARD_SIZE * 0.5
	results_card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(results_card)

	var bg := ColorRect.new()
	bg.name = "FrostBackground"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frost_mat := ShaderMaterial.new()
	frost_mat.shader = FROST_SHADER
	frost_mat.set_shader_parameter("card_size", CARD_SIZE)
	bg.material = frost_mat
	results_card.add_child(bg)

	var flakes := FrostFlakes.new()
	flakes.name = "FrostFlakes"
	flakes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flakes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results_card.add_child(flakes)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 54)
	margin.add_theme_constant_override("margin_right", 54)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 42)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results_card.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)

	var brand := _make_label("COLD RACERS", 18)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_color_override("font_color", Color(0.78, 0.90, 1.0, 0.9))
	brand.add_theme_constant_override("outline_size", 4)
	box.add_child(brand)

	results_title = _make_label("RACE COMPLETE", 44)
	results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results_title.add_theme_constant_override("outline_size", 10)
	box.add_child(results_title)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	divider.color = Color(0.78, 0.91, 1.0, 0.42)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(divider)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0.0, 8.0)
	box.add_child(spacer_top)

	results_caption = _make_label("FINAL TIME", 19)
	results_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results_caption.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 0.95))
	results_caption.add_theme_constant_override("outline_size", 4)
	box.add_child(results_caption)

	results_time = _make_label("00:00.000", 58)
	results_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results_time.add_theme_constant_override("outline_size", 12)
	results_time.add_theme_color_override("font_shadow_color", Color(0.0, 0.04, 0.10, 0.55))
	results_time.add_theme_constant_override("shadow_offset_y", 4)
	results_time.add_theme_constant_override("shadow_outline_size", 10)
	box.add_child(results_time)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	restart_button = Button.new()
	restart_button.text = "RACE AGAIN"
	restart_button.custom_minimum_size = Vector2(320.0, 78.0)
	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_button.add_theme_font_size_override("font_size", 30)
	restart_button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	restart_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	restart_button.add_theme_color_override("font_pressed_color", Color(1.0, 0.94, 0.94))
	restart_button.add_theme_color_override("font_outline_color", Color(0.35, 0.03, 0.03, 0.55))
	restart_button.add_theme_constant_override("outline_size", 6)
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.add_theme_stylebox_override("normal", _button_style(Color(0.84, 0.16, 0.14), Color(1.0, 0.72, 0.66, 0.55)))
	restart_button.add_theme_stylebox_override("hover", _button_style(Color(0.94, 0.25, 0.21), Color(1.0, 0.86, 0.80, 0.75)))
	restart_button.add_theme_stylebox_override("pressed", _button_style(Color(0.68, 0.10, 0.09), Color(1.0, 0.62, 0.56, 0.5)))
	restart_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	box.add_child(restart_button)

func _button_style(color: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 39
	sb.corner_radius_top_right = 39
	sb.corner_radius_bottom_left = 39
	sb.corner_radius_bottom_right = 39
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = border
	sb.shadow_color = Color(0.0, 0.01, 0.03, 0.45)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0.0, 5.0)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

# ------------------------------------------------------------- touch buttons

func _build_touch_controls() -> void:
	if not (DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")):
		return
	touch_controls = Control.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(touch_controls)

	var left := _make_touch_button("LEFT", "ui_left")
	left.anchor_left = 0.0
	left.anchor_right = 0.0
	left.anchor_top = 1.0
	left.anchor_bottom = 1.0
	left.offset_left = 30.0
	left.offset_right = 180.0
	left.offset_top = -190.0
	left.offset_bottom = -40.0
	touch_controls.add_child(left)

	var right := _make_touch_button("RIGHT", "ui_right")
	right.anchor_left = 0.0
	right.anchor_right = 0.0
	right.anchor_top = 1.0
	right.anchor_bottom = 1.0
	right.offset_left = 200.0
	right.offset_right = 350.0
	right.offset_top = -190.0
	right.offset_bottom = -40.0
	touch_controls.add_child(right)

	var jump := _make_touch_button("JUMP", "ui_accept")
	jump.anchor_left = 1.0
	jump.anchor_right = 1.0
	jump.anchor_top = 1.0
	jump.anchor_bottom = 1.0
	jump.offset_left = -190.0
	jump.offset_right = -30.0
	jump.offset_top = -164.0
	jump.offset_bottom = -34.0
	touch_controls.add_child(jump)

func _make_touch_button(text: String, action: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.14, 0.6))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_stylebox_override("normal", _touch_style())
	b.add_theme_stylebox_override("hover", _touch_style())
	b.add_theme_stylebox_override("pressed", _touch_style())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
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

# ------------------------------------------------------------------ updating

func set_stats(time_seconds: float, speed_mps: float) -> void:
	if timer_label != null:
		timer_label.text = format_time(time_seconds)
	if speed_label != null:
		speed_label.text = "%d km/h" % int(round(speed_mps * 3.6))
	if speed_material != null:
		var ratio := clampf(speed_mps / GameConstants.MAX_SPEED, 0.0, 1.0)
		var intensity := smoothstep(0.42, 1.0, ratio)
		speed_material.set_shader_parameter("intensity", intensity)
		speed_overlay.visible = intensity > 0.01

func show_results(time_seconds: float, dnf: bool) -> void:
	results_layer.visible = true
	if dnf:
		results_title.text = "OUT OF BOUNDS"
		results_caption.visible = false
		results_time.text = "You left the course"
		results_time.add_theme_font_size_override("font_size", 32)
	else:
		results_title.text = "RACE COMPLETE"
		results_caption.visible = true
		results_caption.text = "FINAL TIME"
		results_time.text = format_time(time_seconds)
		results_time.add_theme_font_size_override("font_size", 58)
	if touch_controls != null:
		touch_controls.visible = false
	Input.action_release("ui_left")
	Input.action_release("ui_right")
	Input.action_release("ui_accept")

	results_layer.modulate = Color(1, 1, 1, 0)
	results_card.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(results_layer, "modulate", Color(1, 1, 1, 1), 0.25)
	tw.tween_property(results_card, "scale", Vector2.ONE, 0.34) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func format_time(seconds: float) -> String:
	var total_ms := int(round(seconds * 1000.0))
	var minutes := total_ms / 60000
	var secs := (total_ms / 1000) % 60
	var ms := total_ms % 1000
	return "%02d:%02d.%03d" % [minutes, secs, ms]

## Vector snowflake ornaments drawn in the corners of the frost card.
class FrostFlakes extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		_flake(Vector2(48.0, 64.0), 20.0, Color(1, 1, 1, 0.55))
		_flake(Vector2(w - 60.0, 56.0), 13.0, Color(1, 1, 1, 0.38))
		_flake(Vector2(66.0, h - 58.0), 11.0, Color(1, 1, 1, 0.32))
		_flake(Vector2(w - 48.0, h - 68.0), 18.0, Color(1, 1, 1, 0.48))
		_flake(Vector2(w * 0.5, 20.0), 8.0, Color(1, 1, 1, 0.30))

	func _flake(center: Vector2, r: float, col: Color) -> void:
		for i in range(6):
			var a := TAU * float(i) / 6.0 + 0.26
			var dir := Vector2(cos(a), sin(a))
			var perp := Vector2(-dir.y, dir.x)
			draw_line(center, center + dir * r, col, 2.0, true)
			var base := center + dir * r * 0.58
			draw_line(base, base + (dir * 0.72 + perp * 0.5) * r * 0.34, col, 1.5, true)
			draw_line(base, base + (dir * 0.72 - perp * 0.5) * r * 0.34, col, 1.5, true)
		draw_circle(center, 1.8, col)
