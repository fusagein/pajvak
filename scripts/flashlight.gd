extends Interactable

@export var player_path: NodePath

func interact() -> void:
	var player := get_node(player_path) as Node
	if player and player.has_method("enable_flashlight"):
		player.enable_flashlight()
