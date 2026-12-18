class_name Minijeu
extends Node2D
## Classe de base de tous les minijeux (portes du jeu).
##
## Contrat : un minijeu est une scène autonome qui hérite de cette classe et
## appelle terminer(reussi, etoiles) quand la partie est finie.
## Le reste (cristaux, écran de fin, retour au lieu) est géré ici.
##
## Récompense : victoire = 20 cristaux + 5 par étoile ; défaite = 5 cristaux
## (calculé dans GameState.enregistrer_minijeu).
##
## Pour tester un minijeu seul : ouvrez sa scène et lancez-la avec F6.

signal fini(reussi: bool, etoiles: int)

## Nom utilisé si aucun lieu n'a fixé GameState.minijeu_en_cours (test seul).
@export var nom_minijeu := "minijeu"
## Couleur de la porte (jauges, interface du minijeu).
@export var couleur_porte := Color("E0902B")

const NUIT := Color("1B1F3B")
const OR := Color("F5C842")
const FOND_CLAIR := Color("F4F1EA")

var _termine := false
var police_titre: Font = preload("res://assets/fonts/Cinzel.ttf")
var police_texte: Font = preload("res://assets/fonts/Lato-Bold.ttf")


## Fin de partie. `etoiles` = étoiles ramassées pendant la partie.
func terminer(reussi: bool, etoiles: int = 0) -> void:
	if _termine:
		return
	_termine = true
	var nom := GameState.minijeu_en_cours
	if nom == "":
		nom = nom_minijeu
	GameState.enregistrer_minijeu(nom, reussi, etoiles)
	fini.emit(reussi, etoiles)
	_afficher_resultat(reussi, etoiles)
	await get_tree().create_timer(2.4).timeout
	retour()


func retour() -> void:
	GameState.minijeu_en_cours = ""
	if GameState.lieu_retour != "":
		Transition.aller_vers(GameState.lieu_retour)
	else:
		get_tree().reload_current_scene()


## Texte d'aide en bas d'écran, dans le style du jeu.
func creer_label(texte: String, position_label: Vector2, taille := 24, couleur := NUIT) -> Label:
	var l := Label.new()
	l.text = texte
	l.position = position_label
	l.add_theme_font_override("font", police_texte)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	add_child(l)
	return l


func _afficher_resultat(reussi: bool, etoiles: int) -> void:
	var couche := CanvasLayer.new()
	couche.layer = 20
	add_child(couche)
	var fond := ColorRect.new()
	fond.color = Color(0.106, 0.122, 0.231, 0.92) if reussi else Color(0.35, 0.06, 0.09, 0.92)
	couche.add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.modulate.a = 0.0
	create_tween().tween_property(fond, "modulate:a", 1.0, 0.35)
	Sfx.jouer("succes" if reussi else "grave", -4.0)

	var boite := VBoxContainer.new()
	boite.alignment = BoxContainer.ALIGNMENT_CENTER
	boite.add_theme_constant_override("separation", 12)
	couche.add_child(boite)
	boite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var titre := Label.new()
	titre.text = "Défi réussi !" if reussi else "Défi raté…"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_override("font", police_titre)
	titre.add_theme_font_size_override("font_size", 64)
	titre.add_theme_color_override("font_color", OR if reussi else Color("FF8A8A"))
	boite.add_child(titre)

	var detail := Label.new()
	detail.text = "+ %d cristaux d'âme" % GameState.derniere_recompense
	if reussi and etoiles > 0:
		detail.text += "     (étoiles : %d)" % etoiles
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_override("font", police_texte)
	detail.add_theme_font_size_override("font_size", 30)
	detail.add_theme_color_override("font_color", Color.WHITE)
	boite.add_child(detail)

	if reussi:
		_pluie_etoiles(couche, etoiles)


func _pluie_etoiles(couche: CanvasLayer, n: int) -> void:
	var tex: Texture2D = preload("res://assets/sprites/etoile.png")
	for i in 14 + n * 2:
		var s := Sprite2D.new()
		s.texture = tex
		s.scale = Vector2(4, 4)
		s.position = Vector2(randf_range(80, 1200), -40)
		s.modulate = Color(1.6, 1.4, 0.8)  # >1 : brille avec le glow
		couche.add_child(s)
		var tw := create_tween()
		tw.tween_interval(randf() * 0.8)
		tw.tween_property(s, "position:y", randf_range(300, 760), randf_range(1.0, 1.8))
		tw.parallel().tween_property(s, "rotation", randf_range(-3, 3), 1.6)
		tw.tween_property(s, "modulate:a", 0.0, 0.5)
