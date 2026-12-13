extends Node
## Autosave (autoload "SaveGame"). One save slot at user://save.json.
## Written only at critical checkpoints (see world.gd); removed when the ending plays.

const FILE_NAME := "save.json"
const PATH := "user://" + FILE_NAME

## Set by the menu when "ادامه" is chosen; world.gd consumes it on load.
var pending_load := false

func has_save() -> bool:
	return FileAccess.file_exists(PATH)

func save(data: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveGame: cannot write %s" % PATH)
		return
	file.store_string(JSON.stringify(data))
	file.close()

func load_data() -> Dictionary:
	if not has_save():
		return {}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}

func clear() -> void:
	if has_save():
		DirAccess.open("user://").remove(FILE_NAME)
