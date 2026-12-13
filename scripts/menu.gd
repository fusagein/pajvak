extends Control
## Main menu: continue / new game / settings / quit.

const MAIN_SCENE := "res://scenes/main.tscn"
const INTRO_SCENE := "res://scenes/intro.tscn"

var _menu_box: VBoxContainer
var _settings: SettingsPanel

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.08, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 14)
	center.add_child(_menu_box)

	_menu_box.add_child(_text("اتاق مدیر", 56))
	_menu_box.add_child(_text("صدای تهویه، وزوز لامپ، و یک زنگ که کسی جوابش را نمی‌دهد.", 20))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	_menu_box.add_child(spacer)

	if SaveGame.has_save():
		var cont := _button("ادامه")
		cont.pressed.connect(_continue)
		_menu_box.add_child(cont)
	var start := _button("شروع")
	start.pressed.connect(_new_game)
	_menu_box.add_child(start)
	var settings := _button("تنظیمات")
	settings.pressed.connect(_open_settings)
	_menu_box.add_child(settings)
	if not OS.has_feature("web"):
		var quit := _button("خروج")
		quit.pressed.connect(func() -> void: get_tree().quit())
		_menu_box.add_child(quit)

	_settings = SettingsPanel.new()
	_settings.visible = false
	add_child(_settings)
	_settings.closed.connect(func() -> void: _menu_box.show())

func _continue() -> void:
	SaveGame.pending_load = true
	get_tree().change_scene_to_file(MAIN_SCENE)

func _new_game() -> void:
	SaveGame.clear()
	SaveGame.pending_load = false
	get_tree().change_scene_to_file(INTRO_SCENE)

func _open_settings() -> void:
	_menu_box.hide()
	_settings.show()

func _text(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 56)
	button.add_theme_font_size_override("font_size", 24)
	return button
