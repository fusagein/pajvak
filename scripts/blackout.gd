extends Area3D

@export var world_path: NodePath
@export var door_path: NodePath

var _triggered := false
var _player: Node3D
var _door: Node3D
var _hinge: Node3D
var _story: Node
var _line2_at := 0.0
var _closing := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_player = get_tree().get_first_node_in_group("player")
	if door_path:
		_door = get_node_or_null(door_path) as Node3D
		if _door:
			_hinge = _door.get_node_or_null("Hinge")
	var root := get_node_or_null(world_path)
	if root:
		_story = root.get_node_or_null("Story")

## Used by checkpoint restore: the door has already slammed and the power is out.
func mark_triggered() -> void:
	_triggered = true
	if _hinge:
		_hinge.rotation_degrees = Vector3.ZERO

func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	if _hinge:
		var tween := create_tween()
		tween.tween_interval(1.4)
		tween.tween_property(_hinge, "rotation_degrees", Vector3(0, 0, -95), 1.1)
		tween.tween_callback(func() -> void:
			(get_node(world_path) as World).set_power(false)
			if _story:
				_story.caption("هااا!")
				_line2_at = Time.get_ticks_msec() + 1600.0)

func _process(_delta: float) -> void:
	if _story and _line2_at > 0.0 and Time.get_ticks_msec() >= _line2_at:
		_story.caption("اون صدای چی بود؟")
		_line2_at = 0.0
	if not _triggered or _hinge == null or _player == null:
		return
	if not _closing and _hinge.rotation_degrees.z < -50.0:
		if (_door.global_position - _player.global_position).length() < 1.6:
			_closing = true
			var tween := create_tween()
			tween.tween_property(_hinge, "rotation_degrees", Vector3(0, 0, 0), 0.8)
