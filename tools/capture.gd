extends SceneTree
## Capture d'écran d'une scène, pour vérifier visuellement sans ouvrir l'éditeur.
## Usage (fenêtre réelle, PAS --headless) :
##   Godot_console.exe --path . -s tools/capture.gd -- res://scenes/carte.tscn sortie.png [images=30] [touches]
## `touches` (facultatif) : actions à maintenir/appuyer, séparées par des virgules, ex. "droite,interagir".
## Elles sont envoyées à partir de la 10e image (simples pressions pour interagir).

var _scene_path := ""
var _out := ""
var _frames := 30
var _actions: PackedStringArray = []
var _n := 0
var _inst: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage : -- scene.tscn sortie.png [images] [actions]")
		quit(1)
		return
	_scene_path = args[0]
	_out = args[1]
	if args.size() > 2:
		_frames = int(args[2])
	if args.size() > 3:
		_actions = args[3].split(",")
	var packed := load(_scene_path) as PackedScene
	_inst = packed.instantiate()
	root.add_child(_inst)


func _process(_delta: float) -> bool:
	_n += 1
	if _n == 10:
		for a in _actions:
			if a != "":
				Input.action_press(a)
	if _n == 14:
		for a in _actions:
			if a != "":
				Input.action_release(a)
	if _n >= _frames:
		var img := root.get_texture().get_image()
		img.save_png(_out)
		print("capture : ", _out, " ", img.get_size())
		quit(0)
	return false
