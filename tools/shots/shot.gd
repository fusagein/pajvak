extends SceneTree
## Renders a scene for a few seconds and saves PNG frames. Run under xvfb.
## usage: godot --path . --script res://tools/shots/shot.gd -- <scene> <outprefix> <t1,t2,...>

var _scene := ""
var _prefix := ""
var _times: Array = []
var _elapsed := 0.0
var _next := 0
var _loaded := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_scene = args[0]
	_prefix = args[1]
	for t in args[2].split(","):
		_times.append(float(t))
	var packed := load(_scene) as PackedScene
	root.add_child(packed.instantiate())
	_loaded = true

func _process(delta: float) -> bool:
	if not _loaded:
		return false
	_elapsed += delta
	while _next < _times.size() and _elapsed >= _times[_next]:
		var img := root.get_texture().get_image()
		var path := "%s_%02d.png" % [_prefix, _next]
		img.save_png(path)
		print("saved ", path, " size=", img.get_size())
		_next += 1
	if _next >= _times.size():
		quit(0)
	return false
