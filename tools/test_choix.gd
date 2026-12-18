extends SceneTree
## Capture de l'interface des choix à conséquences (scène des Limbes).
## Usage : Godot_console.exe --path . -s tools/test_choix.gd -- sortie.png

var _n := 0
var _inst: Node
var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	root.get_node("GameState").poser_drapeau("vu_salle")
	root.get_node("GameState").poser_drapeau("regles_vues")
	_inst = (load("res://scenes/carte.tscn") as PackedScene).instantiate()
	root.add_child(_inst)


func _process(_delta: float) -> bool:
	_n += 1
	var dlg = root.get_node("Dialogue")
	if _n == 50:
		dlg.choisir("Aeliora", "Alors, Eldrion ? Cette loupe, tu la prends ?", [
			{"t": "Acheter la loupe", "info": "15 cristaux"},
			{"t": "Je m'en passerai", "info": "garder mes cristaux"},
			{"t": "Tenter de la lui dérober", "info": "risqué", "actif": false},
		])
	if _n == 400:
		var e := InputEventAction.new()
		e.action = "interagir"
		e.pressed = true
		Input.parse_input_event(e)
	if _n == 120:
		root.get_texture().get_image().save_png(_out)
		quit(0)
	return false
