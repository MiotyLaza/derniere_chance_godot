class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E lance son dialogue.
##
## perso          : nom de la feuille de sprite (assets/sprites/perso_<nom>.png)
## dialogue_id    : dialogue joué par défaut (identifiant dans dialogues.json)
## dialogue_apres : dialogue joué quand le drapeau « drapeau_apres » est posé
## regard         : direction initiale (bas, gauche, droite, haut)
## errance        : rayon (px) dans lequel le personnage flâne quand personne ne lui parle
## Un script de lieu peut brancher `dialogue_dynamique` (Callable -> String) pour
## choisir le dialogue selon l'avancement, ou le faire marcher avec `aller_vers`.
## Le personnage respire, flotte ou bat des ailes selon son profil
## (voir PersonnageSprite) et salue le joueur quand on lui parle.

@export var perso := "aeliora"
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var drapeau_apres := ""
@export var regard := "bas"
@export var errance := 0.0
@export var vitesse_marche := 46.0

signal arrive

var dialogue_dynamique: Callable
var sprite: PersonnageSprite
var _regarde_joueur := false
var _origine := Vector2.ZERO
var _cible := Vector2.ZERO
var _pause := 0.0
var _mene := false
var _vitesse_mene := 150.0
var _velocite := Vector2.ZERO


func _ready() -> void:
	decalage_invite = Vector2(0, -130)
	rayon = 42.0
	super._ready()
	_origine = position
	_cible = position
	_pause = randf_range(0.5, 2.5)
	var ombre := Sprite2D.new()
	ombre.texture = Ombre.texture()
	ombre.position = Vector2(0, 2)
	ombre.scale = Vector2(4, 4)
	add_child(ombre)
	sprite = PersonnageSprite.new()
	sprite.charger(perso)
	sprite.regarder(regard)
	add_child(sprite)


## Marche jusqu'à un point (coordonnées du lieu) puis rend la main. À attendre avec `await`.
func aller_vers(point: Vector2, vitesse := 150.0) -> void:
	_cible = point
	_vitesse_mene = vitesse
	_mene = true
	await arrive


## Revient à son point d'origine (utile après une scène scénarisée).
func rentrer() -> void:
	await aller_vers(_origine, 110.0)
	sprite.regarder(regard)


func _physics_process(delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	var bloque := Dialogue.actif or GameState.ui_ouverte or Transition.occupe
	var cible_v := Vector2.ZERO
	var proche_joueur := joueur != null and global_position.distance_to(joueur.global_position) < 150.0

	if _mene:
		var reste := _cible - position
		# Arrivée : on ralentit en approchant puis on se cale sur le point (jamais d'oscillation).
		if reste.length() < maxf(4.0, _vitesse_mene * delta * 1.5):
			position = _cible
			_mene = false
			_velocite = Vector2.ZERO
			arrive.emit()
		else:
			cible_v = reste.normalized() * minf(_vitesse_mene, reste.length() * 5.0 + 20.0)
	elif errance > 0.0 and not bloque and not proche_joueur:
		_pause -= delta
		var reste := _cible - position
		if reste.length() < maxf(3.0, vitesse_marche * delta * 1.5):
			if _pause <= 0.0:
				var a := randf() * TAU
				_cible = _origine + Vector2(cos(a), sin(a) * 0.55) * randf_range(0.3, 1.0) * errance
				_pause = randf_range(2.0, 5.0)
		else:
			cible_v = reste.normalized() * minf(vitesse_marche, reste.length() * 3.0 + 10.0)
		_regarde_joueur = false
	# Accélération douce : le personnage ne démarre ni ne s'arrête d'un coup.
	_velocite = _velocite.move_toward(cible_v, 520.0 * delta)
	if _velocite.length() > 1.0:
		position += _velocite * delta
		sprite.animer(_velocite, delta)
		return
	sprite.animer(Vector2.ZERO, delta)

	if joueur == null:
		return
	if proche_joueur:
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
