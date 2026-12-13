extends Node3D
class_name World

signal power_changed(value: bool)

@export var ambient_path: NodePath
@export var emergency_path: NodePath
@export var relay_path: NodePath
@export var ring_path: NodePath
@export var light_paths: Array[NodePath] = [NodePath("Lights/Lamp1"), NodePath("Lights/Lamp2")]

var is_on := true
var power_lights: Array[Light3D] = []
var _energies := {}

func _ready() -> void:
	for path in light_paths:
		var node := get_node_or_null(path)
		if node is Light3D:
			power_lights.append(node)
			node.add_to_group("power")
	if ambient_path:
		(get_node(ambient_path) as AudioStreamPlayer3D).play()

func set_power(value: bool) -> void:
	if is_on == value:
		return
	is_on = value
	for light in power_lights:
		if not _energies.has(light):
			_energies[light] = {
				"energy": light.light_energy,
				"indirect": light.light_indirect_energy,
			}
		var e: float = float(_energies[light]["energy"])
		light.light_energy = e if value else 0.0
		light.light_indirect_energy = float(_energies[light]["indirect"]) if value else 0.0
	if value:
		if emergency_path:
			(get_node(emergency_path) as AudioStreamPlayer3D).stop()
		if ambient_path:
			(get_node(ambient_path) as AudioStreamPlayer3D).play()
		if relay_path:
			var relay := get_node(relay_path) as AudioStreamPlayer3D
			relay.stream = load("res://assets/audio/relay_click.wav")
			relay.play()
			get_tree().create_timer(0.18).timeout.connect(func(): relay.play())
			get_tree().create_timer(0.36).timeout.connect(func(): relay.play())
	else:
		if ambient_path:
			(get_node(ambient_path) as AudioStreamPlayer3D).stop()
		if emergency_path:
			(get_node(emergency_path) as AudioStreamPlayer3D).play()
	power_changed.emit(value)

func show_ending() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.set_physics_process(false)
	if ring_path:
		var ring := get_node(ring_path) as AudioStreamPlayer3D
		ring.stream = load("res://assets/audio/phone_ring.wav")
		ring.play()
		ring.finished.connect(func(): ring.play(), CONNECT_ONE_SHOT)
	var layer := CanvasLayer.new()
	layer.name = "Ending"
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.0, 0.0, 0.0, 0.85)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)
	var label := Label.new()
	label.text = "صدای زنگ موبایل ادامه دارد.\n\nپدر پاسخ نمی‌دهد.\n\nاتاق مدیر"
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	panel.add_child(label)
