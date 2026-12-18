extends Node2D
## Écran de fin : titre, bilan et crédits défilants. Entrée pour rejouer.

const POLICE_TITRE: Font = preload("res://assets/fonts/Cinzel.ttf")
const POLICE_TEXTE: Font = preload("res://assets/fonts/Lato-Bold.ttf")

var _pret := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0E1A3A"))
	var fond := Sprite2D.new()
	fond.texture = preload("res://assets/art/trottoir.svg")
	fond.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fond.centered = false
	fond.modulate = Color(0.55, 0.6, 0.8)
	add_child(fond)
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 10)
	p.position = Vector2(640, -10)
	p.amount = 100
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector2(0.2, 1)
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 80.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.0
	add_child(p)
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_hdr_threshold = 0.8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var couche := CanvasLayer.new()
	add_child(couche)
	var voile := ColorRect.new()
	voile.color = Color(0.03, 0.04, 0.12, 0.55)
	couche.add_child(voile)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 18)
	couche.add_child(colonne)
	colonne.position = Vector2(0, 720)
	colonne.custom_minimum_size = Vector2(1280, 0)

	var lignes: Array = [
		["Dernière Tournée", 90, Color(1.5, 1.25, 0.6), POLICE_TITRE],
		["Une seconde chance ne se mérite pas. Elle se prend.", 30, Color("F4F1EA"), POLICE_TEXTE],
		["", 30, Color.WHITE, POLICE_TEXTE],
		["Cristaux d'âme : %d     Étoiles : %d" % [GameState.cristaux, GameState.etoiles_total], 28, Color("C5B0FF"), POLICE_TEXTE],
		["", 30, Color.WHITE, POLICE_TEXTE],
		["Tes choix", 40, Color("F5C842"), POLICE_TITRE],
	]
	var bilan := GameState.resume_choix()
	if bilan.is_empty():
		lignes.append(["Aucun choix marquant.", 24, Color("D9D6CC"), POLICE_TEXTE])
	for ligne in bilan:
		lignes.append([ligne, 24, Color("F4F1EA"), POLICE_TEXTE])
	lignes.append_array([
		["", 30, Color.WHITE, POLICE_TEXTE],
		["Crédits", 44, Color("F5C842"), POLICE_TITRE],
		["Scénario, conception, programmation, graphismes et sons", 26, Color("F4F1EA"), POLICE_TEXTE],
		["Équipe Dernière Tournée", 26, Color.WHITE, POLICE_TEXTE],
		["", 20, Color.WHITE, POLICE_TEXTE],
		["Moteur : Godot 4", 24, Color("D9D6CC"), POLICE_TEXTE],
		["Polices : Cinzel (Natanael Gama), Lato (Łukasz Dziedzic) — licence SIL OFL", 24, Color("D9D6CC"), POLICE_TEXTE],
		["Inspiration : Un chant de Noël (Dickens), JoJo's Bizarre Adventure", 24, Color("D9D6CC"), POLICE_TEXTE],
		["", 30, Color.WHITE, POLICE_TEXTE],
		["Merci d'avoir joué.", 34, Color("F5C842"), POLICE_TITRE],
		["Appuyez sur Entrée pour rejouer", 26, Color("F4F1EA"), POLICE_TEXTE],
	])
	for l in lignes:
		var lab := Label.new()
		lab.text = l[0]
		lab.add_theme_font_override("font", l[3])
		lab.add_theme_font_size_override("font_size", l[1])
		lab.add_theme_color_override("font_color", l[2])
		lab.add_theme_color_override("font_outline_color", Color("1B1F3B"))
		lab.add_theme_constant_override("outline_size", 8)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		colonne.add_child(lab)
	await get_tree().process_frame
	var hauteur := colonne.size.y
	var tw := create_tween()
	tw.tween_property(colonne, "position:y", 680.0 - hauteur, 26.0)
	tw.tween_callback(func() -> void: pass)
	get_tree().create_timer(1.2).timeout.connect(func() -> void: _pret = true)
	Sfx.musique("ambiance_fin")


func _unhandled_input(event: InputEvent) -> void:
	if _pret and event.is_action_pressed("interagir"):
		_pret = false
		Transition.aller_vers("res://scenes/ecran_titre.tscn", 0.8, "menu_clic")
