class_name Boutique
extends CanvasLayer
## Boutique d'Aeliora : bonbon, chocolat, loupe, payés en cristaux d'âme.
## Navigation : haut/bas + E/Entrée, ou souris. Échap / X pour fermer.

const POLICE_TITRE: Font = preload("res://assets/fonts/Cinzel.ttf")
const POLICE_TEXTE: Font = preload("res://assets/fonts/Lato-Bold.ttf")
const ARTICLES := [
	{"id": "bonbon", "nom": "Bonbon", "effet": "Annule une tentation à la porte 3 (touche X). Maximum 3."},
	{"id": "chocolat", "nom": "Chocolat", "effet": "Eldrion marche 25 % plus vite, pour toujours."},
	{"id": "loupe", "nom": "Loupe", "effet": "Montre le verre le plus fort à la porte 1 (touche X). Maximum 3."},
]

var _lignes: Array[Button] = []
var _choix := 0
var _label_cristaux: Label
var _label_info: Label
var _ferme := false


static func ouvrir(parent: Node) -> void:
	var b := Boutique.new()
	parent.add_child(b)


func _ready() -> void:
	layer = 30
	GameState.ui_ouverte = true
	Sfx.jouer("menu_clic")
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.06, 0.15, 0.78)
	add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panneau := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("1B1F3B")
	st.border_color = Color("F5C842")
	st.set_border_width_all(4)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(26)
	panneau.add_theme_stylebox_override("panel", st)
	add_child(panneau)
	panneau.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panneau.custom_minimum_size = Vector2(860, 0)
	panneau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau.grow_vertical = Control.GROW_DIRECTION_BOTH

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panneau.add_child(v)

	var tete := HBoxContainer.new()
	v.add_child(tete)
	var titre := Label.new()
	titre.text = "Boutique des limbes"
	titre.add_theme_font_override("font", POLICE_TITRE)
	titre.add_theme_font_size_override("font_size", 38)
	titre.add_theme_color_override("font_color", Color("F5C842"))
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(titre)
	_label_cristaux = Label.new()
	_label_cristaux.add_theme_font_override("font", POLICE_TEXTE)
	_label_cristaux.add_theme_font_size_override("font_size", 30)
	_label_cristaux.add_theme_color_override("font_color", Color("C5B0FF"))
	tete.add_child(_label_cristaux)

	for i in ARTICLES.size():
		var a: Dictionary = ARTICLES[i]
		var bouton := Button.new()
		bouton.custom_minimum_size = Vector2(0, 84)
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.icon = load("res://assets/sprites/%s.png" % a["id"])
		bouton.expand_icon = true
		bouton.add_theme_constant_override("icon_max_width", 52)
		bouton.add_theme_font_override("font", POLICE_TEXTE)
		bouton.add_theme_font_size_override("font_size", 22)
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.pressed.connect(_acheter.bind(i))
		bouton.mouse_entered.connect(_selectionner.bind(i))
		v.add_child(bouton)
		_lignes.append(bouton)

	_label_info = Label.new()
	_label_info.add_theme_font_override("font", POLICE_TEXTE)
	_label_info.add_theme_font_size_override("font_size", 22)
	_label_info.add_theme_color_override("font_color", Color("F4F1EA"))
	_label_info.text = "↑ ↓ pour choisir   ·   E / Entrée pour acheter   ·   Échap pour sortir"
	v.add_child(_label_info)
	_rafraichir()


func _rafraichir() -> void:
	_label_cristaux.text = "◆ %d" % GameState.cristaux
	for i in ARTICLES.size():
		var a: Dictionary = ARTICLES[i]
		var possede := ""
		if a["id"] == "chocolat":
			possede = "  (acquis)" if GameState.a_chocolat else ""
		else:
			possede = "  (x%d)" % GameState.stock[a["id"]]
		_lignes[i].text = "  %s — %d cristaux%s\n  %s" % [a["nom"], GameState.PRIX[a["id"]], possede, a["effet"]]
		var st := StyleBoxFlat.new()
		st.bg_color = Color("2D3470") if i == _choix else Color("232850")
		st.border_color = Color("F5C842") if i == _choix else Color("4A5090")
		st.set_border_width_all(3)
		st.set_corner_radius_all(10)
		st.content_margin_left = 14
		for etat in ["normal", "hover", "pressed", "focus"]:
			_lignes[i].add_theme_stylebox_override(etat, st)


func _selectionner(i: int) -> void:
	if i != _choix:
		_choix = i
		Sfx.jouer("menu_clic", -10.0)
		_rafraichir()


func _unhandled_input(event: InputEvent) -> void:
	if _ferme or Dialogue.actif:
		return
	if event.is_action_pressed("haut") or event.is_action_pressed("bas"):
		_choix = (_choix + (1 if event.is_action_pressed("bas") else -1) + ARTICLES.size()) % ARTICLES.size()
		Sfx.jouer("menu_clic", -10.0)
		_rafraichir()
	elif event.is_action_pressed("interagir"):
		_acheter(_choix)
	elif event.is_action_pressed("objet") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_fermer()
	get_viewport().set_input_as_handled()


func _acheter(i: int) -> void:
	if Dialogue.actif:
		return
	var id: String = ARTICLES[i]["id"]
	var res := GameState.acheter(id)
	match res:
		"ok":
			Sfx.jouer("notification")
			_rafraichir()
			if not GameState.a_drapeau("premier_achat"):
				GameState.poser_drapeau("premier_achat")
				await Dialogue.jouer("boutique_achat")
		"pauvre":
			Sfx.jouer("rate")
			await Dialogue.jouer("boutique_pauvre")
		"plein":
			Sfx.jouer("rate")
			await Dialogue.jouer("boutique_plein")


func _fermer() -> void:
	_ferme = true
	GameState.ui_ouverte = false
	Sfx.jouer("menu_clic", -6.0, 0.8)
	queue_free()
