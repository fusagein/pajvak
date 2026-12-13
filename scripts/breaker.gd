extends Interactable

@export var world_path: NodePath
@export var lever_path: NodePath

var _world: World
var _lever: Node3D

func _ready() -> void:
	_world = get_node_or_null(world_path) as World
	_lever = get_node_or_null(lever_path) as Node3D

func _process(_delta: float) -> void:
	# only offer the lever while the power is actually out
	interaction_prompt = "اهرم برق را بازنشانی کنید" if _world and not _world.is_on else ""

func interact() -> void:
	if _world == null or _world.is_on:
		return
	_world.set_power(true)
	if _lever:
		var tween := create_tween()
		tween.tween_property(_lever, "rotation_degrees", Vector3(-25, 0, 0), 0.45)
