extends Node3D

@export var exit_z := 4.4
@export var duration := 6.0

func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "global_position:z", exit_z, duration)
	tween.tween_callback(queue_free)
