extends Area3D

@export var world_path: NodePath
@export var door_path: NodePath

var _triggered := false
var _player: Node3D
var _door: Node3D
var _hinge: Node3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_player = get_tree().get_first_node_in_group("player")
	if door_path:
		_door = get_node_or_null(door_path) as Node3D
		if _door:
			_hinge = _door.get_node_or_null("Hinge")

func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	if _hinge:
		var tween := create_tween()
		tween.tween_interval(1.4)
		tween.tween_property(_hinge, "rotation_degrees", Vector3(0, 0, -95), 1.1)
		tween.tween_callback(func(): (get_node(world_path) as Node).set_power(false))

func _process(_delta: float) -> void:
	if not _triggered or _hinge == null or _player == null:
		return
	if _hinge.rotation_degrees.z < -50.0:
		if (_door.global_position - _player.global_position).length() < 1.6:
			var tween := create_tween()
			tween.tween_property(_hinge, "rotation_degrees", Vector3(0, 0, 0), 0.8)
