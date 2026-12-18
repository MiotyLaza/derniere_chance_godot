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

## --- Choix à conséquences ---
signal choix_fait(index: int)
var _options: Array = []
var _choix_en_attente := false   # la question est affichée, les boutons vont apparaître
var _choix_visible := false      # les boutons sont affichés
var _choix_index := 0
var _choix_boite: PanelContainer
var _choix_boutons: Array[Button] = []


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


## Pose une question à choix multiples et retourne l'index de l'option choisie.
##   options : Array de Dictionary { "t": libellé, "info": détail facultatif, "actif": bool (défaut vrai) }
## Navigation : haut/bas puis E / Entrée, touches 1-4, ou souris.
## Exemple :
##   var c := await Dialogue.choisir("Aeliora", "Une loupe ?", [{"t": "Oui", "info": "-15 cristaux"}, {"t": "Non"}])
func choisir(nom: String, question: String, options: Array) -> int:
	while actif:
		await get_tree().process_frame
	_options = options
	_choix_en_attente = true
	_choix_visible = false
	_choix_index = 0
	for i in options.size():
		if bool(options[i].get("actif", true)):
			_choix_index = i
			break
	await _jouer_donnees(nom, [question], {})
	return _choix_index


func _montrer_choix() -> void:
	_choix_en_attente = false
	_choix_visible = true
	_fleche.visible = false
	for c in _choix_boite.get_children():
		c.queue_free()
	_choix_boutons.clear()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_choix_boite.add_child(v)
	for i in _options.size():
		var o: Dictionary = _options[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(560, 56)
		b.add_theme_font_override("font", preload("res://assets/fonts/Lato-Bold.ttf"))
		b.add_theme_font_size_override("font_size", 24)
		var info := str(o.get("info", ""))
		b.text = "%d.  %s%s" % [i + 1, o.get("t", ""), ("     [%s]" % info) if info != "" else ""]
		b.disabled = not bool(o.get("actif", true))
		b.pressed.connect(_valider_choix.bind(i))
		b.mouse_entered.connect(_survoler_choix.bind(i))
		v.add_child(b)
		_choix_boutons.append(b)
	_choix_boite.visible = true
	_choix_boite.modulate.a = 0.0
	create_tween().tween_property(_choix_boite, "modulate:a", 1.0, 0.18)
	Sfx.jouer("clic", -8.0, 1.5)
	_maj_choix()


func _maj_choix() -> void:
	for i in _choix_boutons.size():
		var sel := i == _choix_index
		var off := _choix_boutons[i].disabled
		var st := _style(Color("2D3470") if sel else NUIT, OR if sel else Color("4A5090"), 3, 10)
		st.set_content_margin_all(10)
		st.content_margin_left = 16
		if off:
			st.bg_color = Color("14172E")
			st.border_color = Color("33375A")
		for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
			_choix_boutons[i].add_theme_stylebox_override(etat, st)
		_choix_boutons[i].add_theme_color_override("font_color", Color.WHITE if sel else CREME)
		_choix_boutons[i].add_theme_color_override("font_disabled_color", Color("6A6F96"))
		_choix_boutons[i].add_theme_color_override("font_hover_color", Color.WHITE)


func _survoler_choix(i: int) -> void:
	if _choix_visible and i != _choix_index and not _choix_boutons[i].disabled:
		_choix_index = i
		Sfx.jouer("menu_clic", -12.0)
		_maj_choix()


func _deplacer_choix(pas: int) -> void:
	var n := _choix_boutons.size()
	for k in n:
		var i := (_choix_index + pas * (k + 1) + n * 4) % n
		if not _choix_boutons[i].disabled:
			_choix_index = i
			break
	Sfx.jouer("menu_clic", -12.0)
	_maj_choix()


func _valider_choix(i: int) -> void:
	if not _choix_visible or _choix_boutons[i].disabled:
		return
	_choix_index = i
	_choix_visible = false
	_choix_boite.visible = false
	Sfx.jouer("menu_clic", -4.0)
	_options = []
	_terminer()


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
	_tween.tween_callback(func() -> void:
		if _choix_en_attente:
			_montrer_choix()
		else:
			_fleche.visible = true)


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
	if _choix_visible:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("haut"):
			_deplacer_choix(-1)
		elif event.is_action_pressed("bas"):
			_deplacer_choix(1)
		elif event.is_action_pressed("interagir"):
			_valider_choix(_choix_index)
		elif event is InputEventKey and event.pressed and not event.echo:
			var n := int(event.keycode) - KEY_1
			if n >= 0 and n < _choix_boutons.size():
				_valider_choix(n)
		return
	if event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		if _label_texte.visible_ratio < 1.0:
			_tween.kill()
			_label_texte.visible_ratio = 1.0
			_fleche.visible = not _choix_en_attente
			if _choix_en_attente:
				_montrer_choix()
		else:
			if _choix_en_attente:
				_montrer_choix()
				return
			_index += 1
			Sfx.jouer("clic", -6.0)
			if _index >= _lignes.size():
				_terminer()
			else:
				_afficher_ligne()


func _terminer() -> void:
	_panneau.visible = false
	_etiquette.visible = false
	_choix_boite.visible = false
	_choix_en_attente = false
	_choix_visible = false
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

	# Boîte des choix : posée juste au-dessus du panneau de dialogue, côté droit.
	_choix_boite = PanelContainer.new()
	var st_choix := StyleBoxFlat.new()
	st_choix.bg_color = Color(0.106, 0.122, 0.231, 0.0)
	st_choix.set_content_margin_all(0)
	_choix_boite.add_theme_stylebox_override("panel", st_choix)
	add_child(_choix_boite)
	_choix_boite.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_choix_boite.offset_right = -70
	_choix_boite.offset_bottom = -206
	_choix_boite.offset_left = -640
	_choix_boite.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choix_boite.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_choix_boite.visible = false

	_label_nom = Label.new()
	_label_nom.add_theme_font_override("font", titre_police)
	_label_nom.add_theme_font_size_override("font_size", 26)
	_etiquette.add_child(_label_nom)
