extends CharacterBody3D
class_name Player

@export var walk_speed := 2.2
@export var jump_speed := 4.5
@export var flashlight: SpotLight3D
@export var beam: MeshInstance3D

const FLASH_ENERGY := 2.5
const PITCH_LIMIT := 1.35

var yaw := PI * 0.5  # start facing into the shop, not the office wall
var pitch := 0.0
var captured := true
var has_flashlight := false
var _locking := true

@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	add_to_group("player")
	rotation.y = yaw
	if flashlight == null:
		flashlight = get_node_or_null("Camera3D/Flashlight") as SpotLight3D
	if beam == null:
		beam = get_node_or_null("Camera3D/Beam") as MeshInstance3D
	if camera:
		camera.current = true
		camera.fov = Settings.fov
	Settings.changed.connect(_on_settings_changed)
	_set_flash(false)

func _on_settings_changed() -> void:
	if camera:
		camera.fov = Settings.fov

## The flashlight exists in the world from the start but only works once picked up.
func enable_flashlight() -> void:
	has_flashlight = true
	_set_flash(true)

func restore_flashlight(owned: bool, on: bool) -> void:
	has_flashlight = owned
	_set_flash(owned and on)

func flashlight_on() -> bool:
	return flashlight != null and flashlight.light_energy > 0.0

func restore_look(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, -PITCH_LIMIT, PITCH_LIMIT)
	rotation.y = yaw
	if camera:
		camera.rotation.x = pitch

func _set_flash(on: bool) -> void:
	if flashlight:
		flashlight.light_energy = FLASH_ENERGY if on else 0.0
	if beam:
		beam.visible = on

func _unhandled_input(event: InputEvent) -> void:
	# Web builds must ask for pointer lock inside a user gesture; requesting it
	# from _ready() makes the browser reject it, so capture on the first press.
	if _locking and event.is_pressed() and (event is InputEventMouseButton or event is InputEventKey):
		_locking = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * Settings.mouse_sensitivity
		pitch -= event.relative.y * Settings.mouse_sensitivity
		pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)
		camera.rotation.x = pitch
		rotation.y = yaw
	if event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.echo and has_flashlight:
		_set_flash(not flashlight_on())
	if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo and is_on_floor():
		velocity.y = jump_speed

func _physics_process(delta: float) -> void:
	var input_dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	if input_dir.length() > 0.0:
		input_dir = input_dir.normalized()
	var direction := (camera.global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	velocity.x = direction.x * walk_speed
	velocity.z = direction.z * walk_speed
	move_and_slide()
