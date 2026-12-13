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
var _world: Node3D

func _ready() -> void:
	_label = get_node_or_null(label_path) as Label
	if world_path:
		_world = get_node_or_null(world_path) as Node3D

func caption(text: String, duration := 6.0) -> void:
	_line = text
	_timer = duration
	if _label:
		_label.text = text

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
	for path in markers:
		var marker := get_node_or_null(path) as StoryMarker
		if not marker or _shown.has(path):
			continue
		if marker.requires_power and (_world == null or not _world.is_on):
			continue
		var player := get_node_or_null(player_path) as Node3D
		if not player:
			continue
		if (marker.global_position - player.global_position).length() < 1.8:
			_shown[path] = true
			_line = marker.line
			_timer = 8.0
			_pending_line = marker.line2
			_pending_at = Time.get_ticks_msec() + marker.line2_delay * 1000.0
			if _label:
				_label.text = marker.line
