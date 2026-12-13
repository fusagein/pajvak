extends CanvasLayer
## Esc opens this overlay and pauses the game; Esc again resumes.

var _panel: Control
var _menu: VBoxContainer
var _settings: SettingsPanel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.7)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	center.add_child(_menu)
	var title := Label.new()
	title.text = "توقف"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	_menu.add_child(title)
	_menu.add_child(_button("ادامه بازی", resume))
	_menu.add_child(_button("تنظیمات", func() -> void:
		_menu.hide()
		_settings.show()))
	_menu.add_child(_button("بازگشت به منوی اصلی", _to_menu))

	_settings = SettingsPanel.new()
	_settings.visible = false
	_panel.add_child(_settings)
	_settings.closed.connect(func() -> void: _menu.show())
	_panel.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var world := get_parent() as World
		if world and world.ending_active:
			return
		if _panel.visible:
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()

func open() -> void:
	_panel.show()
	_menu.show()
	_settings.hide()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume() -> void:
	_panel.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 52)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	return button
