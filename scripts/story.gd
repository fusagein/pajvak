extends Node3D
class_name Story

@export var player_path: NodePath
@export var label_path: NodePath
@export var world_path: NodePath
@export var markers: Array[NodePath] = []

var _shown := {}
var _line := ""
var _timer := 0.0
var _pending_line := ""
var _pending_at := 0.0

var _label: Label
var _world: World

func _ready() -> void:
	_label = get_node_or_null(label_path) as Label
	_world = get_node_or_null(world_path) as World
	Settings.changed.connect(_apply_subtitles)
	_apply_subtitles()
	if Intro.play_opening_line:
		Intro.play_opening_line = false
		get_tree().create_timer(1.0).timeout.connect(caption.bind("بابا باباااا", 6.0))

func _apply_subtitles() -> void:
	if _label:
		_label.visible = Settings.subtitles

func caption(text: String, duration := 6.0) -> void:
	_line = text
	_timer = duration
	if _label:
		_label.text = text

## Marker keys shown so far (saved in autosave).
func shown_keys() -> Array:
	return _shown.keys()

func restore_shown(keys: Array) -> void:
	for key in keys:
		_shown[str(key)] = true

func _process(delta: float) -> void:
	if _pending_line != "" and Time.get_ticks_msec() >= _pending_at:
		caption(_pending_line)
		_pending_line = ""
	if _line != "":
		_timer -= delta
		if _timer <= 0.0:
			_line = ""
			if _label:
				_label.text = ""
	var player := get_node_or_null(player_path) as Node3D
	if not player:
		return
	for path in markers:
		var key := str(path)
		var marker := get_node_or_null(path) as StoryMarker
		if not marker or _shown.has(key):
			continue
		if marker.requires_power and (_world == null or not _world.is_on):
			continue
		if (marker.global_position - player.global_position).length() < 1.8:
			_shown[key] = true
			_line = marker.line
			_timer = 8.0
			_pending_line = marker.line2
			_pending_at = Time.get_ticks_msec() + marker.line2_delay * 1000.0
			if _label:
				_label.text = marker.line
