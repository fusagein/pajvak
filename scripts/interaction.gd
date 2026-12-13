extends Node3D
class_name Interaction

@export var max_distance := 8.0

var target: Object = null
var _camera: Camera3D
var _prompt_label: Label

func _ready() -> void:
	_camera = get_parent() as Camera3D
	_prompt_label = get_node_or_null("../../../UI/Prompt") as Label

func _process(_delta: float) -> void:
	target = null
	if not _camera:
		return
	var from := _camera.global_position
	var to := from - _camera.global_transform.basis.z * max_distance
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_parent().get_parent()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_set_prompt("")
		return
	var node: Node = hit.collider
	while node != null and node != self:
		if node.has_method("interact"):
			target = node
			var prompt := "تعامل"
			if node.has_method("get"):
				prompt = str(node.get("interaction_prompt"))
			_set_prompt(prompt)
			return
		node = node.get_parent()
	_set_prompt("")

func _set_prompt(text: String) -> void:
	if _prompt_label:
		_prompt_label.text = text

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_E and event.pressed and target != null:
		target.interact()
