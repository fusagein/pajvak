extends Interactable

@export var player_path: NodePath

var _player: Player

func _ready() -> void:
	_player = get_node_or_null(player_path) as Player

func _process(_delta: float) -> void:
	# once the player owns the flashlight the drawer is empty (also after a reload)
	interaction_prompt = "" if _player == null or _player.has_flashlight else "چراغ‌قوه را بردارید"

func interact() -> void:
	if _player == null or _player.has_flashlight:
		return
	_player.enable_flashlight()
	var story := get_tree().root.get_node_or_null("Main/Story") as Story
	if story:
		story.caption("حالا بذار ببینم...")
	var world := get_tree().get_first_node_in_group("world") as World
	if world:
		world.checkpoint(World.STAGE_START)
