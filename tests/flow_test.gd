extends Node
## Headless flow test: godot --headless --path . --scene res://tests/flow_test.tscn
## Exercises pickup, blackout, autosave, reload, power restore, markers, settings and ending start.

var failures := 0
var save_game: Node
var settings: Node

func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS  " + msg)
	else:
		failures += 1
		print("FAIL  " + msg)

func _ready() -> void:
	_run.call_deferred()

func _wait_until(predicate: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if predicate.call():
			return true
		await get_tree().process_frame
	return false

func _run() -> void:
	save_game = get_tree().root.get_node("SaveGame")
	settings = get_tree().root.get_node("Settings")
	save_game.clear()
	save_game.pending_load = false

	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var world := main as World
	check(world != null, "main scene has World root")
	check(world.is_on and world.stage == World.STAGE_START, "new game starts powered at stage 0")
	check(save_game.has_save(), "start checkpoint autosaved")

	var player := main.get_node("Player") as Player
	var phone := main.get_node("Phone")
	phone.interact()
	check(not world.ending_active, "phone cannot end the game before power is restored")

	main.get_node("Drawer").interact()
	check(player.has_flashlight and player.flashlight_on(), "flashlight picked up and lit")
	await get_tree().process_frame

	# blackout: the blackout trigger calls set_power(false) after the door tween
	world.set_power(false)
	check(not world.is_on, "power cut")
	check(world.stage == World.STAGE_POWER_OFF, "power cut advances stage to 1")
	var saved: Dictionary = save_game.load_data()
	check(int(saved.get("stage", -1)) == 1, "autosave written at power cut")
	check(bool(saved.get("has_flashlight", false)), "autosave keeps flashlight ownership")

	# reload into a fresh scene
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	save_game.pending_load = true
	var main2: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main2)
	await get_tree().process_frame
	await get_tree().process_frame
	var world2 := main2 as World
	check(not world2.is_on and world2.stage == World.STAGE_POWER_OFF, "reload keeps power out at stage 1")
	check(main2.get_node_or_null("Father") == null, "father is gone after reload")
	var player2 := main2.get_node("Player") as Player
	check(player2.has_flashlight, "reload keeps flashlight")
	check(main2.get_node("BlackoutTrigger")._triggered, "blackout does not retrigger after reload")
	check(main2.get_node("Drawer").interaction_prompt == "", "drawer empty after reload")

	# phone still locked while the power is out
	main2.get_node("Phone").interact()
	check(not world2.ending_active, "phone locked while power is out")

	# corridor marker needs power: it must stay silent now
	var story := main2.get_node("Story") as Story
	check(story._world == world2, "story sees the world (regression: world_path)")
	var corridor := main2.get_node("CorridorMarker") as Node3D
	player2.global_position = corridor.global_position
	await get_tree().process_frame
	await get_tree().process_frame
	check(story._label.text != "نور برگشت. باید برگردیم.", "corridor line silent while power is out")

	# power back on: lamps come back, checkpoint stage 2
	world2.set_power(true)
	var done := await _wait_until(func() -> bool: return not world2._busy and world2.stage == World.STAGE_POWER_ON, 900)
	check(done, "power restore completes and autosaves stage 2")
	check(world2.is_on, "power is on after restore")
	check(save_game.load_data().get("stage", -1) == 2, "stage 2 persisted to save file")
	await get_tree().process_frame
	await get_tree().process_frame
	check(story._label.text == "نور برگشت. باید برگردیم.", "corridor line appears once power is back")

	# phone now available
	await get_tree().process_frame
	check(main2.get_node("Phone").interaction_prompt != "", "phone prompt shows once the lights are back")

	# reload stage 2: lights on, lever pulled
	main2.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	save_game.pending_load = true
	var main3: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main3)
	await get_tree().process_frame
	await get_tree().process_frame
	var world3 := main3 as World
	check(world3.is_on and world3.stage == World.STAGE_POWER_ON, "reload at stage 2 keeps power on")
	var lever := main3.get_node("Environment/Lever") as Node3D
	check(absf(lever.rotation_degrees.x + 25.0) < 0.01, "lever pulled after reload")

	# settings roundtrip (writes user://settings.cfg)
	settings.apply(0.003, 80.0, false)
	check(absf(settings.mouse_sensitivity - 0.003) < 0.000001 and absf(settings.fov - 80.0) < 0.001 and not settings.subtitles, "settings apply")
	check(absf((main3.get_node("Player") as Player).camera.fov - 80.0) < 0.001, "FOV applied to camera")
	settings.apply(0.002, 70.0, true)

	# ending: phone call starts, save is removed
	(main3.get_node("Phone") as Node).interact()
	check(world3.ending_active, "ending starts from the phone")
	check(not save_game.has_save(), "save removed when the ending starts")

	print("")
	print("RESULT: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
