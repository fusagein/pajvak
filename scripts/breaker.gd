extends Interactable

@export var world_path: NodePath
@export var lever_path: NodePath

func interact() -> void:
	var world := get_node(world_path) as Node
	if world:
		world.set_power(true)
	if lever_path:
		var lever := get_node(lever_path) as Node3D
		if lever:
			var tween := lever.get_tree().create_tween()
			tween.tween_property(lever, "rotation_degrees", Vector3(-25, 0, 0), 0.45)
