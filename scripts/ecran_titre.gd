extends Node2D
## Écran titre : illustration « Vers la lumière » + boutons (Jouer, Commandes, Crédits, Quitter).
## Jouer lance le prologue animé (scenes/prologue.tscn) puis la salle blanche.

const POLICE_TITRE: Font = preload("res://assets/fonts/Cinzel.ttf")
const POLICE_TEXTE: Font = preload("res://assets/fonts/Lato-Bold.ttf")
const OR := Color("F5C842")
const NUIT := Color("1B1F3B")
const CREME := Color("F4F1EA")

var _lance := false
var _couche: CanvasLayer
var _fond: Sprite2D
var _rangee: HBoxContainer
var _bouton_jouer: Button
var _panneau: PanelContainer
var _contenu_panneau: Label
var _titre_panneau: Label
var _bouton_fermer: Button


func _ready() -> void:
	GameState.reinitialiser()
	RenderingServer.set_default_clear_color(Color("0E1A3A"))
	# Illustration plein cadre (1672 x 941 -> 1280 x 720), lent travelling avant.
	var fond := Sprite2D.new()
	fond.texture = preload("res://assets/art/titre.png")
	fond.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fond.centered = true
	fond.position = Vector2(640, 360)
	var base := 1280.0 / fond.texture.get_width()
	fond.scale = Vector2(base, base)
	add_child(fond)
	_fond = fond
	var tw_fond := create_tween().set_loops()
	tw_fond.tween_property(fond, "scale", Vector2(base, base) * 1.04, 10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_fond.tween_property(fond, "scale", Vector2(base, base), 10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Lucioles dorées qui montent doucement.
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 10)
	p.position = Vector2(640, 730)
	p.amount = 40
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.direction = Vector2(0.1, -1)
	p.spread = 20.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 15.0
	p.initial_velocity_max = 40.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(1.4, 1.15, 0.6, 0.8)
	add_child(p)

	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 1.0)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	_couche = CanvasLayer.new()
	add_child(_couche)
	_construire_boutons()
	_construire_panneau()
	_bouton_jouer.grab_focus()
	Sfx.musique("ambiance_titre")


# --- Interface ------------------------------------------------------------------

func _style(fond: Color, bord: Color, largeur_bord := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(largeur_bord)
	s.set_corner_radius_all(10)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	return s


func _creer_bouton(texte: String, principal := false) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(230 if principal else 190, 56)
	b.add_theme_font_override("font", POLICE_TITRE)
	b.add_theme_font_size_override("font_size", 28 if principal else 22)
	b.add_theme_color_override("font_color", OR if principal else CREME)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", OR)
	var fond := Color(NUIT, 0.82)
	b.add_theme_stylebox_override("normal", _style(fond, OR if principal else Color(OR, 0.45)))
	b.add_theme_stylebox_override("hover", _style(Color("2B3170"), OR, 3))
	b.add_theme_stylebox_override("focus", _style(Color("2B3170"), OR, 3))
	b.add_theme_stylebox_override("pressed", _style(Color("0E1230"), OR, 3))
	b.focus_entered.connect(func() -> void: Sfx.jouer("tic", -14.0))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	return b


func _construire_boutons() -> void:
	_rangee = HBoxContainer.new()
	_rangee.add_theme_constant_override("separation", 18)
	_rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	_couche.add_child(_rangee)
	_rangee.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_rangee.offset_left = -520
	_rangee.offset_right = 520
	_rangee.offset_top = -92
	_rangee.offset_bottom = -30

	_bouton_jouer = _creer_bouton("Jouer", true)
	_bouton_jouer.pressed.connect(_jouer)
	_rangee.add_child(_bouton_jouer)

	var commandes := _creer_bouton("Commandes")
	commandes.pressed.connect(_ouvrir_panneau.bind("Commandes", _texte_commandes()))
	_rangee.add_child(commandes)

	var credits := _creer_bouton("Crédits")
	credits.pressed.connect(_ouvrir_panneau.bind("Crédits", _texte_credits()))
	_rangee.add_child(credits)

	var quitter := _creer_bouton("Quitter")
	quitter.pressed.connect(_quitter)
	_rangee.add_child(quitter)

	_rangee.modulate.a = 0.0
	create_tween().tween_property(_rangee, "modulate:a", 1.0, 1.4).set_delay(0.4)


func _construire_panneau() -> void:
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", _style(Color(NUIT, 0.94), OR, 3))
	_panneau.visible = false
	_couche.add_child(_panneau)
	_panneau.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panneau.custom_minimum_size = Vector2(760, 0)
	_panneau.offset_left = -380
	_panneau.offset_right = 380
	_panneau.offset_top = -270
	_panneau.offset_bottom = 250

	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 14)
	_panneau.add_child(boite)

	_titre_panneau = Label.new()
	_titre_panneau.add_theme_font_override("font", POLICE_TITRE)
	_titre_panneau.add_theme_font_size_override("font_size", 40)
	_titre_panneau.add_theme_color_override("font_color", OR)
	_titre_panneau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(_titre_panneau)

	_contenu_panneau = Label.new()
	_contenu_panneau.add_theme_font_override("font", POLICE_TEXTE)
	_contenu_panneau.add_theme_font_size_override("font_size", 22)
	_contenu_panneau.add_theme_color_override("font_color", CREME)
	_contenu_panneau.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenu_panneau.custom_minimum_size = Vector2(700, 0)
	boite.add_child(_contenu_panneau)

	_bouton_fermer = _creer_bouton("Retour")
	_bouton_fermer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bouton_fermer.pressed.connect(_fermer_panneau)
	boite.add_child(_bouton_fermer)


func _texte_commandes() -> String:
	return "\n".join([
		"Se déplacer : flèches ou Z Q S D",
		"Parler, agir, passer un dialogue : E, Espace ou Entrée",
		"Course éclair (esquive) : Maj",
		"Utiliser un objet (bonbon, loupe) : X",
		"Choisir une option : Haut / Bas puis E, touches 1 à 4, ou souris",
		"Passer le prologue : maintenir Entrée, Espace ou Échap",
		"",
		"Porte 1 : Espace pour viser, puis tirer.",
		"Porte 2 : Espace pour tamponner, clic pour poser la pièce.",
		"Porte 3 : cliquer sur les boutons avant la fin de l'anneau.",
	])


func _texte_credits() -> String:
	return "\n".join([
		"Dernière Tournée — jeu réalisé avec Godot 4 (GDScript).",
		"",
		"Scénario, conception, programmation, graphismes et sons : l'équipe Dernière Tournée.",
		"Polices : Cinzel (Natanael Gama), Lato (Łukasz Dziedzic), licence SIL OFL.",
		"Sons : LaSonotheque.fr, Mixkit et sons synthétisés.",
		"Inspirations : Un chant de Noël (Dickens), JoJo's Bizarre Adventure.",
		"",
		"Détail complet dans CREDITS.txt.",
	])


func _ouvrir_panneau(titre: String, texte: String) -> void:
	Sfx.jouer("menu_clic")
	_titre_panneau.text = titre
	_contenu_panneau.text = texte
	_panneau.visible = true
	_rangee.visible = false
	_bouton_fermer.grab_focus()


func _fermer_panneau() -> void:
	Sfx.jouer("menu_clic")
	_panneau.visible = false
	_rangee.visible = true
	_bouton_jouer.grab_focus()


# --- Actions --------------------------------------------------------------------

func _jouer() -> void:
	if _lance:
		return
	_lance = true
	Sfx.jouer("menu_clic")
	create_tween().tween_property(_rangee, "modulate:a", 0.0, 0.5)
	await get_tree().create_timer(0.6).timeout
	# Prologue animé (bande-annonce) : l'accident, puis l'arrivée dans les Limbes.
	Transition.aller_vers("res://scenes/prologue.tscn", 0.9, "")


func _quitter() -> void:
	Sfx.jouer("menu_clic")
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if _panneau.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_fermer_panneau()
