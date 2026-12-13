extends Node3D
## Lays out model GLBs on a grid under a neutral light, for a quick visual check.

const FILES := ["shelf-boxes", "display-cans", "cash-register", "character-employee", "freezers-standing", "shopping-cart", "wall-window", "floor"]
const DIR := "res://assets/models/kenney_mini_shop/"

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.1, 0.1)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.75)
	e.ambient_light_energy = 0.8
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.2, 6.5)
	cam.look_at(Vector3(0, 0.8, 0), Vector3.UP)
	add_child(cam)
	cam.current = true
	for i in FILES.size():
		var scene := load(DIR + FILES[i] + ".glb") as PackedScene
		if scene == null:
			push_warning("missing " + FILES[i])
			continue
		var n := scene.instantiate() as Node3D
		n.position = Vector3(-4.5 + i * 1.3, 0, 0)
		add_child(n)
