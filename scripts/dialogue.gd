extends CanvasLayer
## Boîte de dialogue globale (autoload « Dialogue »).
##
## Usage :
##   await Dialogue.jouer("id_du_dialogue")        # lit res://dialogues/dialogues.json
##   await Dialogue.dire("Nom", "Une réplique")    # réplique rapide, sans fichier
##
## Format d'un dialogue dans dialogues.json :
##   "mon_dialogue": { "lignes": [ {"n": "Aeliora", "t": "Texte"} , ... ],
##                     "pose_drapeau": "...", "donne_objet": "..." }
## (« n » = qui parle, « t » = la réplique. Un dialogue peut aussi avoir un « nom »
## global et des lignes sous forme de simples textes.)
## Les répliques se modifient dans dialogues/dialogues.json, sans toucher au code.

signal dialogue_fini

const FICHIER := "res://dialogues/dialogues.json"
const NUIT := Color("1B1F3B")
const OR := Color("F5C842")
const CREME := Color("F4F1EA")

## Couleur du nom selon le personnage.
const COULEURS := {
	"Aeliora": Color("F5C842"),
	"Vyrelle": Color("F2A93B"),
	"Ozmaros": Color("4FD18B"),
	"Sylmara": Color("FF6A82"),
	"Eldrion": Color("8FC2FF"),
	"Elowen": Color("F2B8E8"),
	"Narrateur": Color("D9D6CC"),
}

## Vrai pendant qu'un dialogue est affiché : le joueur ne peut pas bouger.
var actif := false

var _donnees: Dictionary = {}
var _lignes: Array = []
var _index := 0
var _effets: Dictionary = {}
var _nom_defaut := ""
var _panneau: PanelContainer
var _etiquette: PanelContainer
var _label_nom: Label
var _label_texte: Label
var _fleche: Label
var _tween: Tween
var _dernier_son := 0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_charger()
	_construire()
	_panneau.visible = false
	_etiquette.visible = false


func jouer(id: String) -> void:
	if not _donnees.has(id):
		push_warning("Dialogue introuvable : " + id)
		return
	var d: Dictionary = _donnees[id]
	await _jouer_donnees(d.get("nom", ""), d.get("lignes", []), d)


func dire(nom: String, texte: String) -> void:
	await _jouer_donnees(nom, [texte], {})


func _jouer_donnees(nom: String, lignes: Array, effets: Dictionary) -> void:
	if actif or lignes.is_empty():
		return
	actif = true
	_lignes = lignes
	_effets = effets
	_nom_defaut = nom
	_index = 0
	_panneau.visible = true
	Sfx.jouer("clic", -4.0, 1.3)
	_afficher_ligne()
	await dialogue_fini


func _afficher_ligne() -> void:
	var l = _lignes[_index]
	var nom := _nom_defaut
	var texte := ""
	if l is Dictionary:
		nom = str(l.get("n", _nom_defaut))
		texte = str(l.get("t", ""))
	else:
		texte = str(l)
	_label_nom.text = nom
	_etiquette.visible = nom != ""
	var couleur := Color.WHITE
	for cle in COULEURS:
		if nom.begins_with(cle):
			couleur = COULEURS[cle]
			break
	_label_nom.add_theme_color_override("font_color", couleur)
	_label_texte.text = texte
	_label_texte.visible_ratio = 0.0
	_fleche.visible = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label_texte, "visible_ratio", 1.0, maxf(0.25, texte.length() * 0.022))
	_tween.tween_callback(func() -> void: _fleche.visible = true)


func _process(_delta: float) -> void:
	if not actif:
		return
	# petit « tic » pendant l'écriture, et flèche clignotante en fin de ligne
	if _label_texte.visible_ratio < 1.0:
		var n := int(_label_texte.visible_ratio * _label_texte.text.length())
		if n != _dernier_son and n % 3 == 0:
			_dernier_son = n
			Sfx.jouer("tic", -16.0, randf_range(0.9, 1.1))
	else:
		_fleche.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)


func _input(event: InputEvent) -> void:
	if not actif:
		return
	if event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		if _label_texte.visible_ratio < 1.0:
			_tween.kill()
			_label_texte.visible_ratio = 1.0
			_fleche.visible = true
		else:
			_index += 1
			Sfx.jouer("clic", -6.0)
			if _index >= _lignes.size():
				_terminer()
			else:
				_afficher_ligne()


func _terminer() -> void:
	_panneau.visible = false
	_etiquette.visible = false
	actif = false
	# Effets facultatifs décrits dans le fichier JSON.
	if _effets.has("pose_drapeau"):
		GameState.poser_drapeau(str(_effets["pose_drapeau"]))
	if _effets.has("donne_objet"):
		GameState.ajouter_objet(str(_effets["donne_objet"]))
		Sfx.jouer("notification")
	dialogue_fini.emit()


func _charger() -> void:
	if not FileAccess.file_exists(FICHIER):
		push_warning("Fichier de dialogues introuvable : " + FICHIER)
		return
	var fichier := FileAccess.open(FICHIER, FileAccess.READ)
	var resultat = JSON.parse_string(fichier.get_as_text())
	if resultat is Dictionary:
		_donnees = resultat
	else:
		push_error("dialogues.json est invalide : vérifiez les virgules et les guillemets.")


func _style(fond: Color, bord: Color, epaisseur: int, rayon: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(18)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	return s


func _construire() -> void:
	var titre_police: Font = preload("res://assets/fonts/Cinzel.ttf")
	var texte_police: Font = preload("res://assets/fonts/Lato-Regular.ttf")

	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", _style(Color(0.106, 0.122, 0.231, 0.96), CREME, 4, 14))
	add_child(_panneau)
	_panneau.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau.offset_left = 60
	_panneau.offset_right = -60
	_panneau.offset_top = -190
	_panneau.offset_bottom = -26
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 4)
	_panneau.add_child(boite)

	_label_texte = Label.new()
	_label_texte.add_theme_font_override("font", texte_police)
	_label_texte.add_theme_font_size_override("font_size", 28)
	_label_texte.add_theme_color_override("font_color", Color.WHITE)
	_label_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_texte.custom_minimum_size = Vector2(1060, 92)
	boite.add_child(_label_texte)

	_fleche = Label.new()
	_fleche.text = "▼"
	_fleche.add_theme_font_size_override("font_size", 20)
	_fleche.add_theme_color_override("font_color", OR)
	_fleche.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.add_child(_fleche)

	# Étiquette du nom, posée sur le bord supérieur de la boîte.
	_etiquette = PanelContainer.new()
	_etiquette.add_theme_stylebox_override("panel", _style(NUIT, OR, 3, 10))
	(_etiquette.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(8)
	add_child(_etiquette)
	_etiquette.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_etiquette.offset_left = 90
	_etiquette.offset_top = -222
	_etiquette.offset_bottom = -180
	_etiquette.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_label_nom = Label.new()
	_label_nom.add_theme_font_override("font", titre_police)
	_label_nom.add_theme_font_size_override("font_size", 26)
	_etiquette.add_child(_label_nom)
