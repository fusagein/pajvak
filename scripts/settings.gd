extends Node
## Global player settings (autoload "Settings"). Persisted to user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"

var mouse_sensitivity := 0.002
var fov := 70.0
var subtitles := true
var vhs := true

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
		fov = float(cfg.get_value("video", "fov", fov))
		subtitles = bool(cfg.get_value("text", "subtitles", subtitles))
		vhs = bool(cfg.get_value("video", "vhs", vhs))

func apply(sensitivity: float, field_of_view: float, show_subtitles: bool, show_vhs := true) -> void:
	mouse_sensitivity = clampf(sensitivity, 0.0005, 0.006)
	fov = clampf(field_of_view, 55.0, 95.0)
	subtitles = show_subtitles
	vhs = show_vhs
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("text", "subtitles", subtitles)
	cfg.set_value("video", "vhs", vhs)
	cfg.save(PATH)
	changed.emit()
