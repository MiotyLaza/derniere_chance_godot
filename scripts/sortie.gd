class_name Sortie
extends Area2D
## Passage (porte) vers une autre scène. Se déclenche quand le joueur entre dans la zone.
##
## destination       : scène à rejoindre (fichier .tscn)
## point_arrivee     : nom du Marker2D où apparaît le joueur dans la scène d'arrivée
## drapeau_requis    : drapeau à posséder pour passer (vide = toujours ouvert)
## objet_requis      : objet de quête à posséder (ex. « Coton hydrophile »)
## dialogue_bloque   : dialogue joué quand le drapeau manque (sinon message_bloque)
## dialogue_objet    : dialogue joué quand l'objet manque
## apparait_si       : la porte n'existe qu'une fois ce drapeau posé (porte dorée)
## texture_porte     : image de la porte (pieds sur l'origine), à l'échelle `echelle_porte`
## echelle_porte     : 1 pour les portes vectorielles (SVG), 4 pour d'anciens sprites pixel
## evenement_avant   : événement du lieu à jouer une seule fois avant de franchir la porte
##                     (voir Lieu.evenement : c'est là que se posent les choix)

@export_file("*.tscn") var destination := ""
@export var point_arrivee := "Depart"
@export var libelle := ""
@export var drapeau_requis := ""
@export var objet_requis := ""
@export var dialogue_bloque := ""
@export var dialogue_objet := ""
@export var message_bloque := "Ce passage est fermé pour le moment."
@export var taille := Vector2(120, 90)
@export var texture_porte: Texture2D
@export var echelle_porte := 1.0
@export var evenement_avant := ""
@export var apparait_si := ""
@export var lueur := Color(1, 1, 1)
@export var son := "porte_bois"
## Déplacement du joueur quand le passage est refusé (pour le repousser).
@export var recul := Vector2(0, 70)

var _sprite: Sprite2D
var _lumiere: PointLight2D
var _t := 0.0
var _evenement_en_cours := false


func _ready() -> void:
	var forme: CollisionShape2D = get_node_or_null("Forme")
	if forme == null:
		forme = CollisionShape2D.new()
		forme.name = "Forme"
		add_child(forme)
	var rectangle := RectangleShape2D.new()
	rectangle.size = taille
	forme.shape = rectangle
	forme.position = Vector2(0, -taille.y / 2.0)
	body_entered.connect(_on_body_entered)
	if texture_porte != null:
		_sprite = Sprite2D.new()
		_sprite.texture = texture_porte
		_sprite.scale = Vector2(echelle_porte, echelle_porte)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sprite.position = Vector2(0, -texture_porte.get_height() * echelle_porte / 2.0)
		add_child(_sprite)
	if apparait_si != "":
		GameState.drapeau_pose.connect(_on_drapeau)
		_afficher(GameState.a_drapeau(apparait_si), false)
	_maj_lueur()


func _afficher(oui: bool, anime: bool) -> void:
	visible = oui
	set_deferred("monitoring", oui)
	if oui and anime and _sprite != null:
		_sprite.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate:a", 1.0, 1.4)
		Sfx.jouer("carillon", -4.0)


func _on_drapeau(nom: String) -> void:
	if nom == apparait_si:
		_afficher(true, true)


func _est_ouverte() -> bool:
	return (drapeau_requis == "" or GameState.a_drapeau(drapeau_requis)) \
			and (objet_requis == "" or GameState.a_objet(objet_requis))


func _maj_lueur() -> void:
	if _sprite == null:
		return
	if _est_ouverte():
		var p := 1.0 + 0.18 * sin(_t * 2.5)
		_sprite.modulate = Color(lueur.r * p, lueur.g * p, lueur.b * p, _sprite.modulate.a)
	else:
		_sprite.modulate = Color(0.55, 0.55, 0.62, _sprite.modulate.a)


func _process(delta: float) -> void:
	_t += delta
	_maj_lueur()


func _on_body_entered(corps: Node2D) -> void:
	if not corps.is_in_group("joueur") or Dialogue.actif or Transition.occupe:
		return
	if drapeau_requis != "" and not GameState.a_drapeau(drapeau_requis):
		_bloquer(corps, dialogue_bloque, message_bloque)
		return
	if objet_requis != "" and not GameState.a_objet(objet_requis):
		_bloquer(corps, dialogue_objet if dialogue_objet != "" else dialogue_bloque, message_bloque)
		return
	if destination == "":
		Dialogue.dire("", "Ce lieu reste à construire.")
		return
	if evenement_avant != "" and not GameState.a_drapeau("evt_" + evenement_avant):
		if _evenement_en_cours:
			return
		_evenement_en_cours = true
		GameState.poser_drapeau("evt_" + evenement_avant)
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("evenement"):
			await scene.evenement(evenement_avant)
		_evenement_en_cours = false
	GameState.point_arrivee = point_arrivee
	Transition.aller_vers(destination, 0.4, son)


func _bloquer(joueur: Node2D, id: String, message: String) -> void:
	Sfx.jouer("rate", -10.0)
	joueur.position += recul
	if id != "":
		Dialogue.jouer(id)
	else:
		Dialogue.dire("", message)
