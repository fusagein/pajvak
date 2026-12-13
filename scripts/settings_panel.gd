extends Control
class_name SettingsPanel
## Settings screen shared by the main menu and the pause menu.

signal closed

var _sens: HSlider
var _sens_value: Label
var _fov: HSlider
var _fov_value: Label
var _subs: CheckBox
var _vhs: CheckBox

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title := _label("تنظیمات", 36)
	box.add_child(title)

	var sens_row := _row(box, "حساسیت ماوس")
	_sens = HSlider.new()
	_sens.min_value = 0.5
	_sens.max_value = 6.0
	_sens.step = 0.1
	_sens.custom_minimum_size = Vector2(300, 0)
	sens_row[0].add_child(_sens)
	_sens_value = _label("", 20)
	sens_row[0].add_child(_sens_value)

	var fov_row := _row(box, "میدان دید")
	_fov = HSlider.new()
	_fov.min_value = 55.0
	_fov.max_value = 95.0
	_fov.step = 1.0
	_fov.custom_minimum_size = Vector2(300, 0)
	fov_row[0].add_child(_fov)
	_fov_value = _label("", 20)
	fov_row[0].add_child(_fov_value)

	_subs = CheckBox.new()
	_subs.text = "زیرنویس فارسی"
	_subs.add_theme_font_size_override("font_size", 22)
	box.add_child(_subs)

	_vhs = CheckBox.new()
	_vhs.text = "افکت ویدیو قدیمی (VHS)"
	_vhs.add_theme_font_size_override("font_size", 22)
	box.add_child(_vhs)

	var back := _button("بازگشت")
	back.pressed.connect(func() -> void:
		hide()
		closed.emit())
	box.add_child(back)

	_sens.value = Settings.mouse_sensitivity * 1000.0
	_fov.value = Settings.fov
	_subs.button_pressed = Settings.subtitles
	_vhs.button_pressed = Settings.vhs
	_refresh_labels()
	_sens.value_changed.connect(func(_v: float) -> void: _apply())
	_fov.value_changed.connect(func(_v: float) -> void: _apply())
	_subs.toggled.connect(func(_on: bool) -> void: _apply())
	_vhs.toggled.connect(func(_on: bool) -> void: _apply())

func _apply() -> void:
	# sensitivity slider shows 0.5–6.0, stored as 0.0005–0.006 per pixel
	Settings.apply(_sens.value / 1000.0, _fov.value, _subs.button_pressed, _vhs.button_pressed)
	_refresh_labels()

func _refresh_labels() -> void:
	_sens_value.text = "%.1f" % _sens.value
	_fov_value.text = "%d°" % int(_fov.value)

func _row(parent: Container, text: String) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var name_label := _label(text, 22)
	name_label.custom_minimum_size = Vector2(170, 0)
	row.add_child(name_label)
	parent.add_child(row)
	return [row]

func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 52)
	button.add_theme_font_size_override("font_size", 22)
	return button
