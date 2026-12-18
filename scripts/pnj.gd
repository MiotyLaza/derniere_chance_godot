class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E lance son dialogue.
##
## perso          : nom de la feuille de sprite (assets/sprites/perso_<nom>.png)
## dialogue_id    : dialogue joué par défaut (identifiant dans dialogues.json)
## dialogue_apres : dialogue joué quand le drapeau « drapeau_apres » est posé
## regard         : direction initiale (bas, gauche, droite, haut)
## Un script de lieu peut brancher `dialogue_dynamique` (Callable -> String) pour
## choisir le dialogue selon l'avancement.
## Le personnage respire, flotte ou bat des ailes selon son profil
## (voir PersonnageSprite) et salue le joueur quand on lui parle.

@export var perso := "aeliora"
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var drapeau_apres := ""
@export var regard := "bas"

var dialogue_dynamique: Callable
var sprite: PersonnageSprite
var _regarde_joueur := false


func _ready() -> void:
	decalage_invite = Vector2(0, -130)
	rayon = 42.0
	super._ready()
	var ombre := Sprite2D.new()
	ombre.texture = Ombre.texture()
	ombre.position = Vector2(0, 2)
	ombre.scale = Vector2(4, 4)
	add_child(ombre)
	sprite = PersonnageSprite.new()
	sprite.charger(perso)
	sprite.regarder(regard)
	add_child(sprite)


## Se tourne vers le joueur quand il approche, puis revient à son regard habituel.
func _physics_process(_delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	if global_position.distance_to(joueur.global_position) < 150.0:
		_regarde_joueur = true
		sprite.regarder_vers(global_position, joueur.global_position)
	elif _regarde_joueur:
		_regarde_joueur = false
		sprite.regarder(regard)


func interagir() -> void:
	var id := dialogue_id
	if dialogue_dynamique.is_valid():
		id = dialogue_dynamique.call()
	elif dialogue_apres != "" and GameState.a_drapeau(drapeau_apres):
		id = dialogue_apres
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur != null:
		sprite.regarder_vers(global_position, joueur.global_position)
	sprite.saluer()
	if id != "":
		await Dialogue.jouer(id)
	active.emit()
