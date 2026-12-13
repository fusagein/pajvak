extends Interactable

@export var world_path: NodePath


func interact() -> void:
	(get_node(world_path) as Node).show_ending()
