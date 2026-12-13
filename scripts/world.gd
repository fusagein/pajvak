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
var _busy := false
var _hint: Label
var _env: Environment
var _ambient := 0.02

func _ready() -> void:
	for path in light_paths:
		var node := get_node_or_null(path)
		if node is Light3D:
			power_lights.append(node)
			node.add_to_group("power")
	if ambient_path:
		(get_node(ambient_path) as AudioStreamPlayer3D).play()
	_hint = Label.new()
	_hint.text = "روی صفحه کلیک کن تا حرکت و نگاه کردن فعال شود"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", Color(0.9, 0.9, 0.85))
	_hint.offset_left = 440
	_hint.offset_top = 340
	add_child(_hint)

	# cinematic grade + ambient baseline (zeroed while the power is out)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	_env = Environment.new()
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 0.96
	_env.adjustment_contrast = 1.15
	_env.adjustment_saturation = 1.04
	_env.ambient_light_energy = _ambient
	_env.ambient_light_color = Color(0.86, 0.89, 0.95)
	we.environment = _env
	add_child(we)

	_apply_materials()

func _unhandled_input(event: InputEvent) -> void:
	if _hint and event is InputEventMouseButton and event.pressed:
		_hint.queue_free()
		_hint = null

func set_power(value: bool) -> void:
	if is_on == value or _busy:
		return
	is_on = value
	if not value:
		for light in power_lights:
			if not _energies.has(light):
				_energies[light] = {
					"energy": light.light_energy,
					"indirect": light.light_indirect_energy,
				}
			light.light_energy = 0.0
			light.light_indirect_energy = 0.0
		if _env:
			_env.ambient_light_energy = 0.0
		if ambient_path:
			(get_node(ambient_path) as AudioStreamPlayer3D).stop()
		if emergency_path:
			(get_node(emergency_path) as AudioStreamPlayer3D).play()
		power_changed.emit(false)
		return

	_busy = true
	var player := get_tree().get_first_node_in_group("player")
	var cam := player.get_node_or_null("Camera3D") as Camera3D if player else null
	if cam:
		var shake := create_tween()
		shake.tween_property(cam, "position", Vector3(0.015, 0.01, 0), 0.06)
		shake.tween_property(cam, "position", Vector3.ZERO, 0.4)
	for i in range(power_lights.size()):
		if i > 0:
			await get_tree().create_timer(0.14).timeout
			if relay_path:
				(get_node(relay_path) as AudioStreamPlayer3D).play()
		var light := power_lights[i]
		var saved: Dictionary = _energies.get(light, {"energy": light.light_energy, "indirect": light.light_indirect_energy})
		_energies[light] = saved
		light.light_energy = float(saved["energy"])
		light.light_indirect_energy = float(saved["indirect"])
	if emergency_path:
		(get_node(emergency_path) as AudioStreamPlayer3D).stop()
	if ambient_path:
		(get_node(ambient_path) as AudioStreamPlayer3D).play()
	if _env:
		_env.ambient_light_energy = _ambient
	_hint = Label.new()
	_hint.text = "روی صفحه کلیک کن تا حرکت و نگاه کردن فعال شود"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", Color(0.9, 0.9, 0.85))
	_hint.offset_left = 440
	_hint.offset_top = 340
	add_child(_hint)

	# cinematic grade + ambient baseline (zeroed while the power is out)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	_env = Environment.new()
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 0.96
	_env.adjustment_contrast = 1.15
	_env.adjustment_saturation = 1.04
	_env.ambient_light_energy = _ambient
	_env.ambient_light_color = Color(0.86, 0.89, 0.95)
	we.environment = _env
	add_child(we)

	_apply_materials()
	if relay_path:
		var relay := get_node(relay_path) as AudioStreamPlayer3D
		relay.stream = load("res://assets/audio/relay_click.wav")
		relay.play()
		get_tree().create_timer(0.18).timeout.connect(func(): relay.play())
		get_tree().create_timer(0.36).timeout.connect(func(): relay.play())
	_busy = false
	power_changed.emit(true)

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

const TEX_DIR := "res://assets/textures"

func _material(tex: String, tint: Color = Color.WHITE, rough := 0.85, uv_scale := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if tex.is_empty():
		return m
	var tex_obj := load(TEX_DIR + "/" + tex) as Texture2D
	if tex_obj:
		m.albedo_texture = tex_obj
	m.albedo_color = tint
	m.roughness = rough
	m.uv1_scale = Vector3(uv_scale, uv_scale, 1.0)
	return m

func _apply_materials() -> void:
	var env := get_node_or_null("Environment")
	if not env:
		return
	var mats := {
		"floor": _material("tile_floor.png", Color(0.99, 0.98, 0.94), 0.62),
		"wall": _material("plaster_wall.png", Color(0.98, 0.97, 0.93), 0.90),
		"concrete": _material("concrete.png", Color(0.94, 0.94, 0.96), 0.92),
		"laminate": _material("laminate.png", Color(0.97, 0.96, 0.92), 0.78),
		"wood": _material("wood.png", Color(1.0, 1.0, 1.0), 0.55),
		"plastic": _material("", Color(0.88, 0.88, 0.90), 0.62),
		"metal": _material("", Color(0.66, 0.68, 0.72), 0.42),
	}
	_assign(env, mats)

func _assign(node: Node, mats: Dictionary) -> void:
	var geom := node as GeometryInstance3D
	if geom:
		var key := ""
		var name := node.name.to_lower()
		if name.begins_with("floor"):
			key = "floor"
		elif name.begins_with("storeroom"):
			key = "concrete"
		elif name.begins_with("wall") or name.begins_with("officewall") or name.begins_with("ceiling"):
			key = "wall"
		elif name.begins_with("shelf") or name.begins_with("counter") or name.begins_with("cooler"):
			key = "laminate"
		elif name.begins_with("desk") or name.begins_with("chair"):
			key = "wood"
		elif name.begins_with("blind") or name.begins_with("windowframe"):
			key = "plastic"
		elif name.begins_with("leaf") or name.begins_with("door"):
			key = "wood"
		elif name.begins_with("breaker") or name.begins_with("lever"):
			key = "metal"
		elif name.begins_with("phone") or name.begins_with("flashlight"):
			key = "plastic"
		if key != "" and mats.has(key):
			geom.material_override = mats[key]
	for child in node.get_children():
		_assign(child, mats)
