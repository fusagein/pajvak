extends Node3D
class_name Story

@export var player_path: NodePath
@export var label_path: NodePath
@export var markers: Array[NodePath] = []

var _shown := {}
var _line := ""
var _timer := 0.0

var _label: Label

func _ready() -> void:
	_label = get_node_or_null(label_path) as Label

func _process(delta: float) -> void:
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
		var player := get_node_or_null(player_path) as Node3D
		if not player:
			continue
		if (marker.global_position - player.global_position).length() < 1.8:
			_shown[path] = true
			_line = marker.line
			_timer = 8.0
			if _label:
				_label.text = marker.line
