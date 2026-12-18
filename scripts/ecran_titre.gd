extends Node2D
## Écran titre : « Dernière Tournée ». Entrée lance le prologue animé (scenes/prologue.tscn) puis la salle blanche.

const POLICE_TITRE: Font = preload("res://assets/fonts/Cinzel.ttf")
const POLICE_TEXTE: Font = preload("res://assets/fonts/Lato-Bold.ttf")

var _titre: Label
var _invite: Label
var _lance := false
var _couche: CanvasLayer
var _fond: Sprite2D


func _ready() -> void:
	GameState.reinitialiser()
	RenderingServer.set_default_clear_color(Color("0E1A3A"))
	var fond := Sprite2D.new()
	fond.texture = preload("res://assets/art/trottoir.svg")
	fond.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fond.centered = true
	fond.position = Vector2(640, 360)
	add_child(fond)
	_fond = fond
	# Lent travelling avant sur le bar.
	var tw_fond := create_tween().set_loops()
	tw_fond.tween_property(fond, "scale", Vector2(1.06, 1.06), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_fond.tween_property(fond, "scale", Vector2(1.0, 1.0), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Neige
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 10)
	p.position = Vector2(640, -10)
	p.amount = 120
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector2(0.2, 1)
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 100.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	add_child(p)
	# Glow + vignette
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_hdr_threshold = 0.8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 1.0)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Aeliora et Eldrion sur le trottoir, devant le bar.
	var ange := PersonnageSprite.new()
	ange.charger("aeliora")
	ange.regarder("droite")
	ange.position = Vector2(1028, 326)
	ange.scale = Vector2(1.15, 1.15)
	add_child(ange)
	var eldrion := PersonnageSprite.new()
	eldrion.charger("eldrion")
	eldrion.regarder("gauche")
	eldrion.position = Vector2(1122, 338)
	eldrion.scale = Vector2(1.15, 1.15)
	add_child(eldrion)

	_couche = CanvasLayer.new()
	add_child(_couche)
	var voile := ColorRect.new()
	voile.color = Color(0.03, 0.04, 0.12, 0.6)
	_couche.add_child(voile)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_titre = Label.new()
	_titre.text = "Dernière Tournée"
	_titre.add_theme_font_override("font", POLICE_TITRE)
	_titre.add_theme_font_size_override("font_size", 104)
	_titre.add_theme_color_override("font_color", Color(1.5, 1.25, 0.6))  # >1 : rayonne avec le glow
	_titre.add_theme_color_override("font_outline_color", Color("1B1F3B"))
	_titre.add_theme_constant_override("outline_size", 14)
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_couche.add_child(_titre)
	_titre.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_titre.offset_top = 330
	_titre.modulate.a = 0.0
	create_tween().tween_property(_titre, "modulate:a", 1.0, 1.6)

	var sous := Label.new()
	sous.text = "Une seconde chance, trois portes."
	sous.add_theme_font_override("font", POLICE_TEXTE)
	sous.add_theme_font_size_override("font_size", 30)
	sous.add_theme_color_override("font_color", Color("F4F1EA"))
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_couche.add_child(sous)
	sous.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sous.offset_top = 462

	_invite = Label.new()
	_invite.text = "Appuyez sur Entrée"
	_invite.add_theme_font_override("font", POLICE_TITRE)
	_invite.add_theme_font_size_override("font_size", 38)
	_invite.add_theme_color_override("font_color", Color("F5C842"))
	_invite.add_theme_color_override("font_outline_color", Color("1B1F3B"))
	_invite.add_theme_constant_override("outline_size", 10)
	_invite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_couche.add_child(_invite)
	_invite.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_invite.offset_top = -112
	_invite.offset_left = -400
	_invite.offset_right = 400

	Sfx.musique("ambiance_titre")


func _process(_delta: float) -> void:
	if not _lance:
		_invite.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 280.0)


func _unhandled_input(event: InputEvent) -> void:
	if _lance:
		return
	if event.is_action_pressed("interagir"):
		_lance = true
		get_viewport().set_input_as_handled()
		_intro()


func _intro() -> void:
	Sfx.jouer("menu_clic")
	create_tween().tween_property(_titre, "modulate:a", 0.0, 0.6)
	_invite.visible = false
	await get_tree().create_timer(0.7).timeout
	# Prologue animé (bande-annonce) : l'accident, puis l'arrivée dans les Limbes.
	Transition.aller_vers("res://scenes/prologue.tscn", 0.9, "")
