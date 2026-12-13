extends Node3D
class_name World

signal power_changed(value: bool)

## Checkpoint stages (monotonic). Saved by checkpoint() and restored on "ادامه".
const STAGE_START := 0
const STAGE_POWER_OFF := 1
const STAGE_POWER_ON := 2
const TEX_DIR := "res://assets/textures"
const HINT_TEXT := "کلیک کن تا نگاه کردن فعال شود"

@export var ambient_path: NodePath
@export var emergency_path: NodePath
@export var relay_path: NodePath
@export var ring_path: NodePath
@export var light_paths: Array[NodePath] = [NodePath("Lights/Sun"), NodePath("Lights/Lamp1"), NodePath("Lights/Lamp2"), NodePath("Lights/SignGlow")]

var is_on := true
var stage := STAGE_START
var ending_active := false
var power_lights: Array[Light3D] = []
var _energies := {}
var _busy := false
var _hint: Label
var _env: Environment
var _ambient := 0.02
var _atmosphere: Atmosphere

func _ready() -> void:
	add_to_group("world")
	for path in light_paths:
		var node := get_node_or_null(path)
		if node is Light3D:
			power_lights.append(node)
			node.add_to_group("power")
	_build_environment()
	_apply_materials()
	_swap_props()
	_hint = _make_hint()
	add_child(_hint)
	_atmosphere = Atmosphere.new()
	add_child(_atmosphere)
	_atmosphere.setup(self)
	if ambient_path:
		(get_node(ambient_path) as AudioStreamPlayer3D).play()
	if SaveGame.pending_load:
		SaveGame.pending_load = false
		_restore(SaveGame.load_data())
	else:
		checkpoint(STAGE_START)

func _make_hint() -> Label:
	var label := Label.new()
	label.text = HINT_TEXT
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.85))
	label.offset_left = 440
	label.offset_top = 340
	return label

func _build_environment() -> void:
	# cinematic grade + ambient baseline (ambient is zeroed while the power is out)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	_env = Environment.new()
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 1.02
	_env.adjustment_contrast = 1.15
	_env.adjustment_saturation = 0.92
	_env.ambient_light_energy = _ambient
	_env.ambient_light_color = Color(0.86, 0.89, 0.95)
	we.environment = _env
	add_child(we)

func _unhandled_input(event: InputEvent) -> void:
	if _hint and event is InputEventMouseButton and event.pressed:
		_hint.queue_free()
		_hint = null

# ---------------------------------------------------------------- power

func _store_energy(light: Light3D) -> void:
	if not _energies.has(light):
		_energies[light] = {"energy": light.light_energy, "indirect": light.light_indirect_energy}

func _set_audio_for_power(on: bool) -> void:
	if _atmosphere:
		_atmosphere.set_power(on)
	if ambient_path:
		var ambient := get_node(ambient_path) as AudioStreamPlayer3D
		if on:
			ambient.play()
		else:
			ambient.stop()
	if emergency_path:
		var emergency := get_node(emergency_path) as AudioStreamPlayer3D
		if on:
			emergency.stop()
		else:
			emergency.play()
	if _env:
		_env.ambient_light_energy = _ambient if on else 0.0

## Immediate switch without animation (used by checkpoint restore).
func _apply_power_instant(value: bool) -> void:
	is_on = value
	for light in power_lights:
		_store_energy(light)
		var saved: Dictionary = _energies[light]
		light.light_energy = float(saved["energy"]) if value else 0.0
		light.light_indirect_energy = float(saved["indirect"]) if value else 0.0
	_set_audio_for_power(value)

func set_power(value: bool) -> void:
	if is_on == value or _busy:
		return
	is_on = value
	if not value:
		for light in power_lights:
			_store_energy(light)
			light.light_energy = 0.0
			light.light_indirect_energy = 0.0
		_set_audio_for_power(false)
		power_changed.emit(false)
		checkpoint(STAGE_POWER_OFF)
		return

	# power returns: shake, then relay-click each lamp back in
	_busy = true
	var player := get_tree().get_first_node_in_group("player") as Player
	var cam: Camera3D = player.camera if player else null
	if cam:
		var shake := create_tween()
		shake.tween_property(cam, "position", Vector3(0.015, 0.01, 0), 0.06)
		shake.tween_property(cam, "position", Vector3.ZERO, 0.4)
	var relay: AudioStreamPlayer3D = null
	if relay_path:
		relay = get_node(relay_path) as AudioStreamPlayer3D
		relay.stream = load("res://assets/audio/relay_click.wav")
	for i in range(power_lights.size()):
		if i > 0:
			await get_tree().create_timer(0.14).timeout
			if relay:
				relay.play()
		var light := power_lights[i]
		_store_energy(light)
		var saved: Dictionary = _energies[light]
		light.light_energy = float(saved["energy"])
		light.light_indirect_energy = float(saved["indirect"])
	_set_audio_for_power(true)
	if relay:
		relay.play()
		get_tree().create_timer(0.18).timeout.connect(func() -> void:
			if is_instance_valid(relay):
				relay.play())
		get_tree().create_timer(0.36).timeout.connect(func() -> void:
			if is_instance_valid(relay):
				relay.play())
	_busy = false
	power_changed.emit(true)
	checkpoint(STAGE_POWER_ON)

# ---------------------------------------------------------------- autosave

func checkpoint(new_stage: int) -> void:
	stage = maxi(stage, new_stage)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var story := get_node_or_null("Story") as Story
	SaveGame.save({
		"stage": stage,
		"pos": [player.global_position.x, player.global_position.y, player.global_position.z],
		"yaw": player.yaw,
		"pitch": player.pitch,
		"has_flashlight": player.has_flashlight,
		"flashlight_on": player.flashlight_on(),
		"shown": story.shown_keys() if story else [],
		"clock": _atmosphere.play_seconds if _atmosphere else 0.0,
	})

func _restore(data: Dictionary) -> void:
	if data.is_empty():
		checkpoint(STAGE_START)
		return
	stage = int(data.get("stage", STAGE_START))
	if _atmosphere:
		_atmosphere.play_seconds = float(data.get("clock", 0.0))
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and data.has("pos"):
		var p: Array = data["pos"]
		player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		player.restore_look(float(data.get("yaw", 0.0)), float(data.get("pitch", 0.0)))
		player.restore_flashlight(bool(data.get("has_flashlight", false)), bool(data.get("flashlight_on", false)))
	var story := get_node_or_null("Story") as Story
	if story:
		story.restore_shown(data.get("shown", []))
	if stage >= STAGE_POWER_OFF:
		_apply_power_instant(false)
		var blackout := get_node_or_null("BlackoutTrigger")
		if blackout and blackout.has_method("mark_triggered"):
			blackout.mark_triggered()
		var father := get_node_or_null("Father")
		if father:
			father.queue_free()
	if stage >= STAGE_POWER_ON:
		_apply_power_instant(true)
		var lever := get_node_or_null("Environment/Lever") as Node3D
		if lever:
			lever.rotation_degrees = Vector3(-25, 0, 0)

# ---------------------------------------------------------------- ending

func show_ending() -> void:
	if ending_active:
		return
	ending_active = true
	SaveGame.clear()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_run_ending()

func _run_ending() -> void:
	# dial tone, then the father's phone rings and nobody answers
	var tone := AudioStreamPlayer.new()
	tone.stream = load("res://assets/audio/dial_tone.wav")
	add_child(tone)
	tone.play()
	await get_tree().create_timer(2.8).timeout
	tone.queue_free()

	if ring_path:
		var ring := get_node(ring_path) as AudioStreamPlayer3D
		ring.stream = load("res://assets/audio/phone_ring.wav")
		ring.finished.connect(func() -> void: ring.play())
		ring.play()

	var layer := CanvasLayer.new()
	layer.name = "Ending"
	layer.layer = 20
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.0, 0.0, 0.0, 0.0)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	var fade := create_tween()
	fade.tween_property(panel, "color", Color(0.0, 0.0, 0.0, 0.92), 2.5)

	var label := Label.new()
	label.text = ""
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.offset_left = -400
	label.offset_right = 400
	label.offset_top = -160
	label.offset_bottom = 160
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	panel.add_child(label)

	await get_tree().create_timer(3.0).timeout
	label.text = "صدای زنگ موبایل ادامه دارد."
	await get_tree().create_timer(4.0).timeout
	label.text += "\n\nپدر پاسخ نمی‌دهد."
	await get_tree().create_timer(4.0).timeout
	label.text += "\n\nاتاق مدیر"
	await get_tree().create_timer(3.0).timeout

	var back := Button.new()
	back.text = "بازگشت به منوی اصلی"
	back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back.offset_left = -170
	back.offset_right = 170
	back.offset_top = -120
	back.offset_bottom = -70
	back.pressed.connect(_to_menu)
	panel.add_child(back)

func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

# ---------------------------------------------------------------- materials

const PBR_DIR := "res://assets/textures/pbr"
const MODEL_DIR := "res://assets/models"

## Replaces placeholder CSG blocks with the Blender-built models (same footprint).
## The CSG node is hidden, not deleted, so its collider and name stay valid.
func _swap_props() -> void:
	_replace_with_model("Environment/ShelfA", "vuena_sample/Shelving/sk_shelf_wall_120.glb")
	_replace_with_model("Environment/ShelfB", "vuena_sample/Shelving/sk_shelf_wall_120.glb")
	_replace_with_model("Environment/ShelfC", "vuena_sample/Shelving/sk_shelf_wall_120.glb")
	_replace_with_model("Environment/Counter", "counter_refah.glb")
	_replace_with_model("Environment/PhoneVisual", "phone_refah.glb")
	_replace_with_model("Environment/PhoneHandset", "phone_refah.glb")
	_replace_with_model("Environment/FlashlightMesh", "flashlight_refah.glb")
	_replace_father()
	_spawn_cashier()
	_install_door()

## The Door node is centred on the doorway; its Hinge sits on the left edge of the 0.9 m leaf
## and the leaf model stands on the floor (Door origin is 1.3 m up).
func _install_door() -> void:
	var door := get_node_or_null("Environment/Door") as Node3D
	var hinge := get_node_or_null("Environment/Door/Hinge") as Node3D
	var scene := load("%s/door_refah.glb" % MODEL_DIR) as PackedScene
	if door == null or hinge == null or scene == null:
		return
	var leaf := hinge.get_node_or_null("Leaf") as MeshInstance3D
	if leaf:
		leaf.visible = false
	hinge.position = Vector3(-0.45, 0.0, 0.0)
	var model := scene.instantiate() as Node3D
	model.name = "DoorModel"
	hinge.add_child(model)
	model.position = Vector3(0.0, -1.3, 0.0)

## The father is a CSG figure; swap the whole figure for the textured model.
func _replace_father() -> void:
	var father := get_node_or_null("Father") as Node3D
	var scene := load("%s/father_refah.glb" % MODEL_DIR) as PackedScene
	if father == null or scene == null:
		return
	for child in father.get_children():
		if child is CSGBox3D:
			child.visible = false
	father.add_child(scene.instantiate())

## Cashier stands behind the checkout counter (counter sits at z=2.3, so the till is at z=1.6).
func _spawn_cashier() -> void:
	var scene := load("%s/cashier_refah.glb" % MODEL_DIR) as PackedScene
	if scene == null:
		return
	var cashier := scene.instantiate() as Node3D
	cashier.name = "Cashier"
	add_child(cashier)
	cashier.position = Vector3(-1.5, 0.0, 1.6)
	# glTF export turns Blender -Y (human front) into Godot +Z, which faces the counter

func _replace_with_model(path: String, file: String) -> void:
	var node := get_node_or_null(path) as CSGBox3D
	if node == null:
		return
	var scene := load("%s/%s" % [MODEL_DIR, file]) as PackedScene
	if scene == null:
		push_warning("missing model %s" % file)
		return
	var inst := scene.instantiate() as Node3D
	inst.name = node.name + "_model"
	node.get_parent().add_child(inst)
	# model origin is at the bottom centre; CSG origin is at the box centre
	inst.transform = node.transform * Transform3D(Basis(), Vector3(0.0, -node.size.y * 0.5, 0.0))
	node.visible = false

## Full PBR set (colour + OpenGL normal + roughness), CC0 from ambientCG.
func _material(set_name: String, tint: Color = Color.WHITE, uv_scale := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var color_tex := load("%s/%s_color.jpg" % [PBR_DIR, set_name]) as Texture2D
	var normal_tex := load("%s/%s_normalgl.jpg" % [PBR_DIR, set_name]) as Texture2D
	var rough_tex := load("%s/%s_roughness.jpg" % [PBR_DIR, set_name]) as Texture2D
	if color_tex:
		m.albedo_texture = color_tex
	if normal_tex:
		m.normal_enabled = true
		m.normal_texture = normal_tex
		m.normal_scale = 0.8
	if rough_tex:
		m.roughness_texture = rough_tex
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = 1.0
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv_scale, uv_scale, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m

func _apply_materials() -> void:
	var env := get_node_or_null("Environment")
	if not env:
		return
	var mats := {
		"floor": _material("floor_tile", Color(0.92, 0.94, 0.92), 2.0),
		"wall": _material("wall_plaster", Color(0.88, 0.90, 0.86), 2.0),
		"concrete": _material("concrete", Color(0.80, 0.80, 0.80), 2.0),
		"laminate": _material("wood_planks", Color(0.82, 0.80, 0.76), 1.0),
		"wood": _material("wood_planks", Color(0.78, 0.66, 0.52), 1.0),
		"plastic": _material("plastic", Color(0.85, 0.86, 0.84), 1.0),
		"metal": _material("metal", Color(0.70, 0.72, 0.70), 1.0),
	}
	_assign(env, mats)

func _assign(node: Node, mats: Dictionary) -> void:
	var geom := node as GeometryInstance3D
	if geom:
		var key := ""
		var node_name := node.name.to_lower()
		if node_name.begins_with("floor"):
			key = "floor"
		elif node_name.begins_with("storeroom"):
			key = "concrete"
		elif node_name.begins_with("wall") or node_name.begins_with("officewall") or node_name.begins_with("ceiling"):
			key = "wall"
		elif node_name.begins_with("shelf") or node_name.begins_with("counter") or node_name.begins_with("cooler"):
			key = "laminate"
		elif node_name.begins_with("desk") or node_name.begins_with("chair"):
			key = "wood"
		elif node_name.begins_with("blind") or node_name.begins_with("windowframe"):
			key = "plastic"
		elif node_name.begins_with("leaf") or node_name.begins_with("door"):
			key = "wood"
		elif node_name.begins_with("breaker") or node_name.begins_with("lever"):
			key = "metal"
		elif node_name.begins_with("phone") or node_name.begins_with("flashlight"):
			key = "plastic"
		if key != "" and mats.has(key):
			geom.material_override = mats[key]
	for child in node.get_children():
		_assign(child, mats)
