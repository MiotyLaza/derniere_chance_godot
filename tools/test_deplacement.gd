extends SceneTree
## Vérifie le déplacement d'Eldrion : accélération douce, freinage, course éclair (Maj), murs.
## Usage : Godot --headless --path . -s tools/test_deplacement.gd

var _n := 0
var _lieu: Node
var _j: CharacterBody2D
var _x0 := 0.0


func _initialize() -> void:
	root.get_node("GameState").poser_drapeau("vu_salle")
	root.get_node("GameState").poser_drapeau("regles_vues")
	_lieu = (load("res://scenes/carte.tscn") as PackedScene).instantiate()
	root.add_child(_lieu)


func _process(_delta: float) -> bool:
	_n += 1
	if _j == null:
		_j = _lieu.get_node("Joueur")
		return false
	if _n == 20:
		_j.position = Vector2(300, 600)
		_x0 = _j.position.x
		Input.action_press("droite")
	if _n in [22, 26, 40]:
		print("frame %d : vitesse=%.0f" % [_n, _j.velocity.x])
	if _n == 60:
		Input.action_release("droite")
	if _n in [62, 70, 80]:
		print("frame %d (freinage) : vitesse=%.0f" % [_n, _j.velocity.x])
	if _n == 100:
		_x0 = _j.position.x
		Input.action_press("gauche")
		Input.action_press("course")
	if _n == 101:
		Input.action_release("course")
	if _n == 112:
		print("course éclair : déplacement=%.0f px en 12 images, vitesse finale=%.0f" % [absf(_j.position.x - _x0), _j.velocity.x])
		Input.action_release("gauche")
	if _n == 120:
		_j.position = Vector2(300, 600)
		Input.action_press("bas")
	if _n == 260:
		print("mur du bas : y=%.0f (doit rester < 686)" % _j.position.y)
		quit(0)
	return false
