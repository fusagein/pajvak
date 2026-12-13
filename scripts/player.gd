extends CharacterBody3D
class_name Player

@export var mouse_sensitivity := 0.002
@export var walk_speed := 2.2
@export var jump_speed := 4.5
@export var flashlight: SpotLight3D
@export var beam: MeshInstance3D

var yaw := 0.0
var pitch := 0.0
var captured := true
var _locking := true

@onready var camera: Camera3D = $Camera3D

func enable_flashlight() -> void:
	if flashlight:
		flashlight.light_energy = 2.5
	if beam:
		beam.visible = true

func _ready() -> void:
	add_to_group("player")
	if flashlight == null:
		flashlight = get_node_or_null("Camera3D/Flashlight") as SpotLight3D
	if beam == null:
		beam = get_node_or_null("Camera3D/Beam") as MeshInstance3D
	if camera:
		camera.current = true
	if flashlight:
		flashlight.light_energy = 0.0
	if beam:
		beam.visible = false

func _unhandled_input(event: InputEvent) -> void:
	# Web builds must ask for pointer lock inside a user gesture; requesting it
	# from _ready() makes the browser reject it, so capture on the first input.
	if _locking and event.pressed and (event is InputEventMouseButton or event is InputEventKey):
		_locking = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		yaw -= event.relative.x * mouse_sensitivity
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, -1.35, 1.35)
		camera.rotation.x = pitch
		rotation.y = yaw
	if event is InputEventKey and event.keycode == KEY_F and event.pressed and captured and flashlight:
		flashlight.light_energy = 0.0 if flashlight.light_energy > 0.0 else 2.5
		if beam:
			beam.visible = flashlight.light_energy > 0.0
	if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and is_on_floor():
		velocity.y = jump_speed
	if event.is_action_pressed("ui_cancel"):
		captured = not captured
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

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
