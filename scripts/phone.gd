extends Interactable

@export var world_path: NodePath

var _world: World

func _ready() -> void:
	_world = get_node_or_null(world_path) as World

func _process(_delta: float) -> void:
	# the phone only matters once the lights are back in the office
	var ready_to_call := _world != null and _world.is_on and _world.stage >= World.STAGE_POWER_ON and not _world.ending_active
	interaction_prompt = "گوشی را بردارید" if ready_to_call else ""

func interact() -> void:
	if _world == null or not _world.is_on or _world.stage < World.STAGE_POWER_ON:
		return
	_world.show_ending()
