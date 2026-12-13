extends Node
class_name Atmosphere
## Visual layer for the store: VHS post-process, fog grade, ceiling fixtures,
## lamp flicker and shelf stock. Gameplay state stays in world.gd.

const FONT_PATH := "res://assets/fonts/Vazirmatn-Regular.ttf"
const VHS_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 1.0;
uniform float noise_amt = 0.045;
uniform float aberration = 0.0016;
uniform float scan = 0.10;
uniform float vignette_amt = 0.55;
uniform float flash = 0.0;
uniform float band_pos = 0.0;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// slow horizontal tracking wobble
	uv.x += sin(uv.y * 240.0 + TIME * 3.0) * 0.0007 * strength;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(aberration * strength, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(aberration * strength, 0.0)).b;
	// scanlines
	col *= 1.0 - scan * strength * (0.5 + 0.5 * sin(SCREEN_UV.y * 900.0));
	// tape noise
	col += (rnd(SCREEN_UV * 731.0 + vec2(TIME * 13.0, TIME * 7.0)) - 0.5) * noise_amt * strength;
	// vignette
	vec2 q = SCREEN_UV - 0.5;
	col *= 1.0 - dot(q, q) * vignette_amt * strength * 2.0;
	// rolling tracking band and bottom noise strip
	float band = smoothstep(0.02, 0.0, abs(SCREEN_UV.y - band_pos)) * strength * 0.4;
	col += band * (rnd(vec2(SCREEN_UV.x * 300.0, TIME * 40.0)) * 0.5 + 0.15);
	float strip = step(0.955, SCREEN_UV.y) * step(0.5, rnd(vec2(floor(TIME * 24.0), 3.0))) * strength;
	col = mix(col, vec3(rnd(SCREEN_UV * 500.0 + TIME)), strip * 0.6);
	// power-cut flash
	col = mix(col, vec3(1.0), flash);
	COLOR = vec4(col, 1.0);
}
"""

const STOCK_COLORS := [
	Color(0.80, 0.25, 0.20), Color(0.20, 0.45, 0.75), Color(0.90, 0.80, 0.30),
	Color(0.30, 0.65, 0.35), Color(0.95, 0.95, 0.93), Color(0.60, 0.40, 0.20),
	Color(0.15, 0.30, 0.55), Color(0.85, 0.50, 0.15),
]

var _world: World
var _overlay: ColorRect
var _vhs_mat: ShaderMaterial
var _fixture_mats: Array[StandardMaterial3D] = []
var _lamps: Array[Light3D] = []
var _lamp_base := {}
var _flicker_in := 6.0
var _flicker_end := 0.0
var _flash := 0.0
var _time := 0.0
var play_seconds := 0.0
var _clock_label: Label
var _date_label: Label

func setup(world: World) -> void:
	_world = world
	_apply_fonts(world)
	_apply_fog(world)
	_build_fixtures(world)
	_build_stock(world)
	_build_overlay()
	_build_osd()
	Settings.changed.connect(_apply_vhs_setting)
	_apply_vhs_setting()
	set_power(world.is_on)

func _apply_fonts(world: World) -> void:
	var font := load(FONT_PATH) as Font
	if font == null:
		return
	for node in world.find_children("*", "Label3D", true, false):
		(node as Label3D).font = font

func _apply_fog(world: World) -> void:
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null or we.environment == null:
		return
	var env := we.environment
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color(0.10, 0.14, 0.13)
	env.fog_aerial_perspective = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4
	env.tonemap_exposure = 0.86
	env.adjustment_contrast = 1.22
	env.adjustment_saturation = 0.88

func _build_fixtures(world: World) -> void:
	# ceiling housings from the Blender model; emission is toggled per power state
	var scene := load("res://assets/models/ceiling_fixture.glb") as PackedScene
	for path in ["Lights/Lamp1", "Lights/Lamp2"]:
		var lamp := world.get_node_or_null(path) as OmniLight3D
		if lamp == null:
			continue
		lamp.position.y = 2.88
		lamp.shadow_enabled = true
		_lamps.append(lamp)
		_lamp_base[lamp] = lamp.light_energy
		if scene == null:
			continue
		var inst := scene.instantiate() as Node3D
		inst.name = "Fixture_" + lamp.name
		world.add_child(inst)
		inst.position = Vector3(lamp.position.x, 2.97, lamp.position.z)
		for child in inst.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.9, 0.92, 0.88)
			mat.emission_enabled = true
			mat.emission = Color(0.92, 0.98, 0.9)
			mat.emission_energy_multiplier = 2.2
			mesh.material_override = mat
			_fixture_mats.append(mat)

func _build_stock(world: World) -> void:
	# retail goods on the aisle-facing side of each shelf, deterministic layout
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var shelves := ["Environment/ShelfA", "Environment/ShelfB", "Environment/ShelfC"]
	var root := Node3D.new()
	root.name = "Stock"
	world.add_child(root)
	var pack_mat := load("res://assets/textures/pbr/plastic_color.jpg") as Texture2D
	for path in shelves:
		var shelf := world.get_node_or_null(path) as CSGBox3D
		if shelf == null:
			continue
		var size := shelf.size
		var face_x := shelf.position.x + size.x * 0.5 + 0.02
		var z0 := shelf.position.z - size.z * 0.5 + 0.12
		var levels := [0.28, 0.72, 1.16, 1.58]
		for level in levels:
			var z := z0
			while z < shelf.position.z + size.z * 0.5 - 0.1:
				var w := rng.randf_range(0.10, 0.18)
				var h := rng.randf_range(0.14, 0.26)
				var box := MeshInstance3D.new()
				var mesh := BoxMesh.new()
				mesh.size = Vector3(0.12, h, w)
				box.mesh = mesh
				var m := StandardMaterial3D.new()
				m.albedo_texture = pack_mat
				m.albedo_color = STOCK_COLORS[rng.randi() % STOCK_COLORS.size()]
				m.roughness = 0.55
				box.material_override = m
				box.position = Vector3(face_x + 0.06, level + h * 0.5, z + w * 0.5)
				root.add_child(box)
				z += w + rng.randf_range(0.01, 0.06)

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "VHS"
	layer.layer = 100
	_world.add_child(layer)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vhs_mat = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = VHS_SHADER
	_vhs_mat.shader = shader
	_overlay.material = _vhs_mat
	layer.add_child(_overlay)

func _osd_text(text: String, pos: Vector2, align_right := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color(0.94, 0.94, 0.92, 0.92))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.position = pos
	if align_right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		label.offset_left = -360
		label.offset_right = -56
		label.offset_top = 40
	return label

func _build_osd() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CamcorderOSD"
	layer.layer = 101
	_world.add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	# PLAY triangle + label (top-left)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 26), Vector2(22, 13)])
	tri.color = Color(0.94, 0.94, 0.92, 0.92)
	tri.position = Vector2(56, 46)
	root.add_child(tri)
	root.add_child(_osd_text("PLAY", Vector2(92, 36)))
	# timecode and date (top-right)
	_clock_label = _osd_text("", Vector2.ZERO, true)
	root.add_child(_clock_label)
	_date_label = _osd_text("", Vector2.ZERO, true)
	_date_label.offset_top = 84
	_date_label.offset_bottom = 124
	root.add_child(_date_label)
	# tape speed (bottom-left)
	var sp := _osd_text("SP", Vector2(56, 0))
	sp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sp.offset_top = -70
	sp.offset_bottom = -30
	root.add_child(sp)
	_update_clock()

func _update_clock() -> void:
	var total := 22 * 3600 + 28 * 60 + 2 + int(play_seconds)
	var h := (total / 3600) % 24
	var m := (total / 60) % 60
	var sec := total % 60
	var ampm := "PM" if h >= 12 else "AM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	if _clock_label:
		_clock_label.text = "%s %02d:%02d:%02d" % [ampm, h12, m, sec]
	if _date_label:
		_date_label.text = "DEC 13 2026"

func _apply_vhs_setting() -> void:
	if _overlay:
		_overlay.visible = Settings.vhs

## Called by world.gd whenever the power changes.
func set_power(on: bool) -> void:
	for mat in _fixture_mats:
		mat.emission_energy_multiplier = 2.2 if on else 0.0
	if on:
		_flash = 0.35
	_flicker_in = randf_range(4.0, 9.0)

func _process(delta: float) -> void:
	_time += delta
	if _vhs_mat:
		_flash = maxf(0.0, _flash - delta * 1.6)
		_vhs_mat.set_shader_parameter("flash", _flash)
		_vhs_mat.set_shader_parameter("strength", 1.0 if _world == null or _world.is_on else 1.6)
	_update_flicker(delta)
	if _world and _world.is_on:
		play_seconds += delta
	_update_clock()
	if _vhs_mat:
		_vhs_mat.set_shader_parameter("band_pos", fposmod(_time * 0.09, 1.0))

func _update_flicker(delta: float) -> void:
	if _world == null or not _world.is_on or _world._busy or _lamps.is_empty():
		return
	if _flicker_end > 0.0:
		_flicker_end -= delta
		if _flicker_end <= 0.0:
			for lamp in _lamps:
				lamp.light_energy = _lamp_base[lamp]
		return
	_flicker_in -= delta
	if _flicker_in <= 0.0:
		_flicker_in = randf_range(5.0, 13.0)
		_flicker_end = randf_range(0.06, 0.18)
		var lamp := _lamps[randi() % _lamps.size()]
		lamp.light_energy = _lamp_base[lamp] * 0.12
