extends Interactable

@export var player_path: NodePath

func interact() -> void:
	var player := get_node(player_path) as Node
	if player and player.has_method("enable_flashlight"):
		player.enable_flashlight()
		var story := get_tree().root.get_node_or_null("Main/Story")
		if story:
			story.caption("حالا بذار ببینم...")
