extends Node3D
## Shows the Vuena CC0 sample props next to each other under store-like light.

const DIR := "res://assets/models/vuena_sample/"
const FILES := ["Shelving/sk_shelf_wall_120", "Storage/sk_carton_s", "Products/sk_prod_cereal_l_a", "Products/sk_prod_can_soda_a", "Checkout/sk_pos_till", "Signage/sk_price_tag_shelf"]

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.07, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.55)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.0, 2.5)
	lamp.light_energy = 3.0
	lamp.omni_range = 12.0
	add_child(lamp)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 6.0)
	add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.9, 0), Vector3.UP)
	cam.current = true
	for i in FILES.size():
		var scene := load(DIR + FILES[i] + ".glb") as PackedScene
		if scene == null:
			push_warning("missing " + FILES[i])
			continue
		var n := scene.instantiate() as Node3D
		n.position = Vector3(-4.0 + i * 1.6, 0, 0)
		add_child(n)
