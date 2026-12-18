extends SceneTree
## Aperçu d'une ou plusieurs images (SVG/PNG) empilées sur un fond sombre, pour vérifier un décor.
## Usage : Godot_console.exe --path . -s tools/apercu.gd -- sortie.png image1.svg [image2.svg ...]
## Les images sont empilées dans l'ordre (la première est au fond), ajustées à 1280x720.

var _out := ""
var _n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var fond := ColorRect.new()
	fond.color = Color("0E1A3A")
	fond.size = Vector2(1280, 720)
	root.add_child(fond)
	for i in range(1, args.size()):
		var tex := load(args[i]) as Texture2D
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.scale = Vector2(1280.0, 720.0) / tex.get_size()
		root.add_child(s)


func _process(_delta: float) -> bool:
	_n += 1
	if _n >= 5:
		root.get_texture().get_image().save_png(_out)
		quit(0)
	return false
