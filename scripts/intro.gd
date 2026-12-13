extends Node3D
class_name Intro
## Opening cutscene, played once on «شروع»: car arrives at «رفاه», the girl and her father
## walk in, then the girl watches him leave through the glass. Ends by loading the store.

const MAIN_SCENE := "res://scenes/main.tscn"
const MODEL_DIR := "res://assets/models"
const FONT_PATH := "res://assets/fonts/Vazirmatn-Regular.ttf"
const SKIP_TEXT := "Esc: رد کردن"

## Set just before the store loads so the story can open with the girl's first line.
static var play_opening_line := false

var _camera: Camera3D
var _car: Node3D
var _father: Node3D
var _girl: Node3D
var _store: Node3D
var _subtitle: Label
var _fade: ColorRect
var _osd_time: Label
var _tape_t := 0.0
var _started_msec := 0
var _done := false

func _ready() -> void:
	_started_msec = Time.get_ticks_msec()
	_build_environment()
	_build_street()
	_build_car()
	_build_people()
	_build_overlay()
	_run_sequence()

func _process(delta: float) -> void:
	_tape_t += delta
	var ms := Time.get_ticks_msec() - _started_msec
	var total_s := 7 * 60 + 12 + ms / 1000
	var hh := 22 + (total_s / 3600) % 2
	_osd_time.text = "%02d:%02d:%02d" % [hh, (total_s / 60) % 60, total_s % 60]
	# slight handheld sway
	if _camera:
		_camera.h_offset = sin(_tape_t * 1.3) * 0.02
		_camera.v_offset = sin(_tape_t * 2.1) * 0.015

func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		_finish()

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.05, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.27, 0.27)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.26, 0.25)
	env.fog_density = 0.035
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.9
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.75
	we.environment = env
	add_child(we)
	# dim cold moon
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.25
	sun.light_color = Color(0.7, 0.8, 0.9)
	sun.rotation_degrees = Vector3(-55, 30, 0)
	add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 58
	add_child(_camera)
	_camera.current = true

func _build_street() -> void:
	var ground := _box(Vector3(80, 0.1, 80), Vector3(0, -0.05, 10), Color(0.12, 0.13, 0.12))
	add_child(ground)
	var sidewalk := _box(Vector3(80, 0.14, 6), Vector3(0, 0.07, 5.0), Color(0.22, 0.22, 0.21))
	add_child(sidewalk)
	# dark parking bays
	for x in [-8.0, -4.0, 0.0]:
		add_child(_box(Vector3(0.1, 0.01, 4.5), Vector3(x, 0.01, 14.0), Color(0.5, 0.5, 0.46)))
	# store front: the reference shop model, with a glowing Persian sign
	var store_scene := load("%s/storefront_refah.glb" % MODEL_DIR) as PackedScene
	if store_scene:
		var store := store_scene.instantiate() as Node3D
		store.position = Vector3(-6.0, 0.0, 0.0)
		add_child(store)
		_store = store
	var sign := Label3D.new()
	sign.text = "رفاه"
	sign.font_size = 180
	sign.pixel_size = 0.01
	sign.modulate = Color(1.0, 0.95, 0.9)
	sign.outline_size = 12
	sign.outline_modulate = Color(0.45, 0.02, 0.02)
	sign.position = Vector3(-6.0, 3.6, 0.2)
	var font := load(FONT_PATH) as Font
	if font:
		sign.font = font
	add_child(sign)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.25, 0.2)
	glow.light_energy = 1.4
	glow.omni_range = 9.0
	glow.position = Vector3(-6.0, 2.8, 2.0)
	add_child(glow)
	# lit glass shows the dim shop interior
	var inner := OmniLight3D.new()
	inner.light_color = Color(0.7, 0.85, 0.75)
	inner.light_energy = 1.2
	inner.omni_range = 7.0
	inner.position = Vector3(-6.0, 2.6, -1.0)
	add_child(inner)

func _build_car() -> void:
	_car = Node3D.new()
	_car.position = Vector3(-8.0, 0.0, 42.0)
	add_child(_car)
	var paint := Color(0.25, 0.08, 0.08)
	_car.add_child(_box(Vector3(2.0, 0.7, 4.3), Vector3(0, 0.55, 0), paint))
	_car.add_child(_box(Vector3(1.8, 0.6, 2.2), Vector3(0, 1.15, -0.2), paint.darkened(0.3)))
	for p in [Vector3(-0.95, 0.32, 1.4), Vector3(0.95, 0.32, 1.4), Vector3(-0.95, 0.32, -1.4), Vector3(0.95, 0.32, -1.4)]:
		var wheel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.32
		cyl.bottom_radius = 0.32
		cyl.height = 0.24
		wheel.mesh = cyl
		wheel.rotation_degrees = Vector3(0, 0, 90)
		wheel.position = p
		wheel.material_override = _mat(Color(0.03, 0.03, 0.03))
		_car.add_child(wheel)
	for x in [-0.6, 0.6]:
		var light := SpotLight3D.new()
		light.light_energy = 2.5
		light.spot_range = 22.0
		light.spot_angle = 28.0
		light.light_color = Color(1.0, 0.95, 0.8)
		light.position = Vector3(x, 0.7, 2.15)
		light.rotation_degrees = Vector3(-4, 180, 0)
		_car.add_child(light)

func _build_people() -> void:
	var father_scene := load("%s/father_refah.glb" % MODEL_DIR) as PackedScene
	if father_scene:
		_father = father_scene.instantiate() as Node3D
		_father.position = Vector3(-9.0, 0.0, 30.0)
		_father.rotation_degrees = Vector3(0, 180, 0)
		add_child(_father)
	_girl = _make_girl()
	_girl.position = Vector3(-10.2, 0.0, 30.5)
	add_child(_girl)
	_father.visible = false
	_girl.visible = false

## Simple child figure (about 1.2 m): head, dress, legs. Built from primitives.
func _make_girl() -> Node3D:
	var root := Node3D.new()
	var skin := Color(0.78, 0.6, 0.5)
	var dress := Color(0.55, 0.2, 0.25)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.16
	cap.height = 0.6
	body.mesh = cap
	body.position = Vector3(0, 0.75, 0)
	body.material_override = _mat(dress)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.13
	sph.height = 0.26
	head.mesh = sph
	head.position = Vector3(0, 1.2, 0)
	head.material_override = _mat(skin)
	root.add_child(head)
	return root

func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(color)
	return mi

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var noise := ColorRect.new()
	noise.set_anchors_preset(Control.PRESET_FULL_RECT)
	noise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	noise.material = _tape_material()
	layer.add_child(noise)
	var font := load(FONT_PATH) as Font
	_osd_time = _osd_label("PLAY", Vector2(40, 30), font, 30)
	layer.add_child(_osd_time)
	var play := _osd_label("▶ PLAY", Vector2(40, 30), font, 30)
	play.text = "▶ PLAY"
	layer.add_child(play)
	_osd_time.position = Vector2(-300, 30)
	_osd_time.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_osd_time.offset_left = -360
	_osd_time.offset_right = -40
	_osd_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var sp := _osd_label("SP", Vector2(40, -60), font, 28)
	sp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	sp.offset_top = -70
	layer.add_child(sp)
	_subtitle = Label.new()
	_subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle.offset_top = -150
	_subtitle.offset_bottom = -110
	_subtitle.offset_left = -500
	_subtitle.offset_right = 500
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 30)
	if font:
		_subtitle.add_theme_font_override("font", font)
	layer.add_child(_subtitle)
	var skip := _osd_label(SKIP_TEXT, Vector2(0, 0), font, 18)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -260
	skip.offset_top = -40
	skip.offset_right = -20
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip.modulate = Color(1, 1, 1, 0.5)
	layer.add_child(skip)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

func _osd_label(text: String, pos: Vector2, font: Font, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.94, 0.94, 0.92, 0.9))
	if font:
		l.add_theme_font_override("font", font)
	return l

func _tape_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
float rnd(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float n = rnd(FRAGCOORD.xy + TIME * 60.0) * 0.08;
	float scan = 0.04 * step(0.5, fract(FRAGCOORD.y / 3.0));
	COLOR = vec4(vec3(n + scan), 0.35);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func _caption(text: String) -> void:
	_subtitle.text = text

func _run_sequence() -> void:
	var t := create_tween()
	# shot 1: wide street, car rolls into the bay
	_camera.global_position = Vector3(-3.0, 1.5, 26.0)
	_camera.look_at(Vector3(-8, 0.8, 12), Vector3.UP)
	t.tween_property(_car, "position:z", 13.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_callback(_caption.bind("ماشین رو بیرون فروشگاه پارک کرد."))
	t.tween_callback(_caption.bind(""))
	# shot 2: father and daughter walk up to the glass door
	t.tween_callback(func() -> void:
		_father.visible = true
		_girl.visible = true
		_father.position = Vector3(-4.0, 0.0, 9.0)
		_girl.position = Vector3(-4.8, 0.0, 9.4)
		_camera.global_position = Vector3(-5.0, 1.4, 11.0)
		_camera.look_at(Vector3(-2.4, 1.2, 1.0), Vector3.UP))
	t.tween_property(_father, "position", Vector3(-3.0, 0.0, 3.2), 4.0)
	t.parallel().tween_property(_girl, "position", Vector3(-3.8, 0.0, 3.6), 4.0)
	t.tween_callback(_caption.bind("بابا، بابااا، صبر کن!"))
	t.tween_property(_father, "position", Vector3(-2.4, 0.0, 0.6), 1.6)
	t.parallel().tween_property(_girl, "position", Vector3(-2.2, 0.0, 0.8), 1.6)
	t.tween_callback(_caption.bind(""))
	t.tween_callback(func() -> void:
		_father.visible = false
		_girl.visible = false)
	# shot 3: from behind the glass, the girl watches him walk away
	t.tween_callback(func() -> void:
		_camera.global_position = Vector3(-2.4, 1.15, -2.6)
		_camera.look_at(Vector3(-2.4, 1.0, 6.0), Vector3.UP)
		# the facade is solid: hide it so the father can walk out in view
		if _store:
			_store.visible = false
		_father.visible = true
		_father.position = Vector3(-2.4, 0.0, -0.8)
		_father.rotation_degrees = Vector3(0, 0, 0))
	t.tween_property(_father, "position", Vector3(-2.4, 0.0, 4.5), 4.5)
	t.tween_callback(_caption.bind("بابا…"))
	t.tween_interval(1.2)
	t.tween_callback(_caption.bind(""))
	t.tween_property(_fade, "color", Color(0, 0, 0, 1), 1.2)
	t.tween_callback(_finish)

func _finish() -> void:
	if _done:
		return
	_done = true
	play_opening_line = true
	get_tree().change_scene_to_file(MAIN_SCENE)
