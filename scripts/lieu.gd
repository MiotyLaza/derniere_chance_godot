class_name Lieu
extends Node2D
## Scène de base d'un lieu : un écran fixe de 1280 x 720.
## Chaque lieu du jeu est une scène qui utilise ce script.
##
## Le script gère :
##   - le décor (image 320x180 affichée x4), les murs et les obstacles ;
##   - l'ambiance : teinte, lumières, glow (rendu « riche »), vignette, particules ;
##   - le placement du joueur sur le bon repère à l'arrivée ;
##   - la séquence de la porte : dialogue d'arrivée (une fois), minijeu automatique,
##     dialogue d'échec puis nouvel essai, dialogue de victoire ;
##   - la barre d'information (titre, cristaux d'âme, objets).
##
## Repères attendus dans la scène (noeuds nommés) :
##   Joueur  : instance de joueur.tscn
##   Depart  : Marker2D, position par défaut du joueur
## Les noeuds du groupe « apres_victoire » n'apparaissent qu'une fois le minijeu réussi.

@export var nom_lieu := "lieu"
@export var titre := "Lieu"
@export var couleur_fond := Color("1B1F3B")
@export var decor: Texture2D
@export var musique := ""
@export var dialogue_arrivee := ""
@export var dialogue_echec := ""
@export var dialogue_victoire := ""
@export_file("*.tscn") var minijeu_scene := ""
@export var minijeu_nom := ""
@export var taille_ecran := Vector2(1280, 720)
## Zones infranchissables (en pixels d'écran 1280x720).
@export var obstacles: Array[Rect2] = []

@export_group("Ambiance")
@export var teinte := Color(1, 1, 1)
@export var lumieres: Array[Vector3] = []  # x, y, échelle
@export var couleur_lumiere := Color("FFD9A0")
@export var energie_lumiere := 1.0
@export var glow := 0.8
@export var vignette := 0.35
@export_enum("aucune", "neige", "braises", "poussiere") var particules := "aucune"
## Effets animés propres au lieu (voir fx_lieu.gd).
@export_enum("aucun", "limbes", "taverne", "salon", "couloir", "neige") var fx := "aucun"

const POLICE_TITRE: Font = preload("res://assets/fonts/Cinzel.ttf")
const POLICE_TEXTE: Font = preload("res://assets/fonts/Lato-Bold.ttf")

static var _tex_lumiere: GradientTexture2D

var joueur: Joueur
## Lumières créées par le lieu (les effets les font vaciller).
var lumieres_noeuds: Array[PointLight2D] = []
var _camera: Camera2D
var _film: ShaderMaterial
var _tremblement := 0.0
var _tremblement_force := 0.0
var _hud_titre: Label
var _hud_cristaux: Label
var _hud_objets: HBoxContainer


func _ready() -> void:
	y_sort_enabled = true
	RenderingServer.set_default_clear_color(couleur_fond)
	_creer_decor()
	_creer_murs()
	_camera = Camera2D.new()
	_camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(_camera)
	_creer_ambiance()
	_creer_fx()
	_creer_hud()
	_placer_joueur()
	for n in get_tree().get_nodes_in_group("apres_victoire"):
		if is_ancestor_of(n):
			n.visible = minijeu_nom != "" and GameState.minijeu_reussi(minijeu_nom)
	if musique != "":
		Sfx.musique(musique)
	_sequence_arrivee()


# --- Séquence de la porte --------------------------------------------------

func _sequence_arrivee() -> void:
	# Attend la fin du fondu d'ouverture avant de commencer.
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	if dialogue_arrivee != "" and not GameState.a_drapeau("vu_" + nom_lieu):
		GameState.poser_drapeau("vu_" + nom_lieu)
		await Dialogue.jouer(dialogue_arrivee)
	if minijeu_scene == "":
		await _arrivee_terminee()
		return
	if GameState.minijeu_reussi(minijeu_nom):
		var cle := "victoire_vue_" + minijeu_nom
		if dialogue_victoire != "" and not GameState.a_drapeau(cle):
			GameState.poser_drapeau(cle)
			await Dialogue.jouer(dialogue_victoire)
		for n in get_tree().get_nodes_in_group("apres_victoire"):
			if is_ancestor_of(n) and not n.visible:
				n.visible = true
				Sfx.jouer("tintement")
		await _arrivee_terminee()
	else:
		# On ne quitte pas une porte non réussie : après un échec, on recommence tout de suite.
		if GameState.minijeu_tente(minijeu_nom) and dialogue_echec != "":
			await Dialogue.jouer(dialogue_echec)
		await _avant_minijeu()
		lancer_minijeu()


## Point d'extension : appelé quand la séquence d'arrivée est finie.
func _arrivee_terminee() -> void:
	pass


## Point d'extension : appelé juste avant le lancement automatique du minijeu
## (c'est là que les choix à conséquences se posent : mise, loupe...).
func _avant_minijeu() -> void:
	pass


## Point d'extension : événement déclenché par une Sortie (propriété `evenement_avant`)
## avant de franchir une porte. À attendre avec `await`.
func evenement(_nom: String) -> void:
	pass


## Secoue la caméra (tremblement de terre des Limbes, impact...).
func trembler(force: float, duree: float) -> void:
	_tremblement_force = force
	_tremblement = duree
	_tremblement_total = duree


var _tremblement_total := 0.0


func _process(delta: float) -> void:
	if _camera == null:
		return
	if _tremblement > 0.0:
		_tremblement -= delta
		var k := clampf(_tremblement / maxf(_tremblement_total, 0.01), 0.0, 1.0)
		_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _tremblement_force * k
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO


## Lance le minijeu du lieu.
func lancer_minijeu() -> void:
	if minijeu_scene == "" or Dialogue.actif or Transition.occupe:
		return
	GameState.minijeu_en_cours = minijeu_nom
	GameState.lieu_retour = scene_file_path
	Transition.aller_vers(minijeu_scene, 0.4, "clic")


func _placer_joueur() -> void:
	joueur = get_node_or_null("Joueur") as Joueur
	if joueur == null:
		push_warning("Aucun noeud « Joueur » dans ce lieu.")
		return
	var repere := GameState.point_arrivee
	if repere != "" and has_node(repere):
		joueur.position = get_node(repere).position
	elif has_node("Depart"):
		joueur.position = get_node("Depart").position
	GameState.point_arrivee = ""


# --- Décor, murs, ambiance ---------------------------------------------------

func _creer_decor() -> void:
	if decor == null:
		return
	var s := Sprite2D.new()
	s.name = "Decor"
	s.texture = decor
	s.centered = false
	# Le décor est une image vectorielle (SVG) ou un PNG : il s'ajuste à l'écran de jeu,
	# quelle que soit sa taille d'origine, avec un filtrage doux (pas de pixels carrés).
	s.scale = taille_ecran / decor.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.z_index = -100
	s.y_sort_enabled = false
	add_child(s)
	move_child(s, 0)


func _creer_murs() -> void:
	var murs := StaticBody2D.new()
	murs.name = "Murs"
	add_child(murs)
	var e := 60.0
	var l := taille_ecran.x
	var h := taille_ecran.y
	var definitions: Array = [
		[Vector2(l / 2.0, -e / 2.0), Vector2(l, e)],
		[Vector2(l / 2.0, h + e / 2.0), Vector2(l, e)],
		[Vector2(-e / 2.0, h / 2.0), Vector2(e, h)],
		[Vector2(l + e / 2.0, h / 2.0), Vector2(e, h)],
	]
	for r in obstacles:
		definitions.append([r.position + r.size / 2.0, r.size])
	for d in definitions:
		var forme := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = d[1]
		forme.shape = rectangle
		forme.position = d[0]
		murs.add_child(forme)


func _creer_ambiance() -> void:
	# Teinte générale
	if teinte != Color(1, 1, 1):
		var cm := CanvasModulate.new()
		cm.color = teinte
		add_child(cm)
	# Lumières
	for v in lumieres:
		var l := PointLight2D.new()
		l.texture = _texture_lumiere()
		l.position = Vector2(v.x, v.y)
		l.texture_scale = v.z
		l.color = couleur_lumiere
		l.energy = energie_lumiere
		l.blend_mode = Light2D.BLEND_MODE_ADD
		add_child(l)
		lumieres_noeuds.append(l)
	# Glow : les éléments clairs (modulate > 1, lumières, dorures) rayonnent
	if glow > 0.0:
		var env := Environment.new()
		env.background_mode = Environment.BG_CANVAS
		env.glow_enabled = true
		env.glow_intensity = glow
		env.glow_strength = 1.0
		env.glow_bloom = 0.05
		env.glow_hdr_threshold = 0.85
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		env.set_glow_level(2, 1.0)
		env.set_glow_level(3, 1.0)
		env.set_glow_level(4, 0.6)
		var we := WorldEnvironment.new()
		we.environment = env
		add_child(we)
	# Passe « cinéma » : vignette, grain de pellicule, aberration chromatique, glitch.
	var couche := CanvasLayer.new()
	couche.layer = 5
	add_child(couche)
	var fond := ColorRect.new()
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film = ShaderMaterial.new()
	_film.shader = preload("res://shaders/film.gdshader")
	_film.set_shader_parameter("vignette", vignette * 1.7)
	_film.set_shader_parameter("aberration", 0.0007)
	fond.material = _film
	couche.add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_creer_particules()


func _creer_fx() -> void:
	if fx == "aucun":
		return
	var effets := FxLieu.new()
	effets.name = "Fx"
	add_child(effets)
	effets.demarrer(self, fx, _film)


func _creer_particules() -> void:
	if particules == "aucune":
		return
	var p := CPUParticles2D.new()
	p.z_index = 50
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(taille_ecran.x / 2.0, 10)
	p.position = Vector2(taille_ecran.x / 2.0, -10)
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector2(0.15, 1)
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color(1, 1, 1, 0.9)
	match particules:
		"braises":
			p.position = Vector2(taille_ecran.x / 2.0, taille_ecran.y + 10)
			p.direction = Vector2(0.1, -1)
			p.amount = 40
			p.initial_velocity_min = 20.0
			p.initial_velocity_max = 50.0
			p.scale_amount_min = 2.0
			p.scale_amount_max = 4.0
			p.color = Color(2.0, 1.2, 0.5, 0.9)
		"poussiere":
			p.position = Vector2(taille_ecran.x / 2.0, taille_ecran.y / 2.0)
			p.emission_rect_extents = Vector2(taille_ecran.x / 2.0, taille_ecran.y / 2.0)
			p.amount = 30
			p.direction = Vector2(1, 0)
			p.spread = 180.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 12.0
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.0
			p.color = Color(1.4, 1.3, 1.1, 0.45)
	add_child(p)


static func _texture_lumiere() -> GradientTexture2D:
	if _tex_lumiere == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_tex_lumiere = t
	return _tex_lumiere


# --- Barre d'information ---------------------------------------------------------

func _creer_hud() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 10
	add_child(couche)

	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", _style_plaque())
	couche.add_child(plaque)
	plaque.position = Vector2(18, 14)
	var boite := HBoxContainer.new()
	boite.add_theme_constant_override("separation", 16)
	plaque.add_child(boite)

	_hud_titre = Label.new()
	_hud_titre.text = titre
	_hud_titre.add_theme_font_override("font", POLICE_TITRE)
	_hud_titre.add_theme_font_size_override("font_size", 24)
	_hud_titre.add_theme_color_override("font_color", Color("F5C842"))
	boite.add_child(_hud_titre)

	var icone := TextureRect.new()
	icone.texture = preload("res://assets/sprites/cristal.png")
	icone.custom_minimum_size = Vector2(24, 32)
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boite.add_child(icone)
	_hud_cristaux = Label.new()
	_hud_cristaux.add_theme_font_override("font", POLICE_TEXTE)
	_hud_cristaux.add_theme_font_size_override("font_size", 24)
	_hud_cristaux.add_theme_color_override("font_color", Color.WHITE)
	boite.add_child(_hud_cristaux)

	_hud_objets = HBoxContainer.new()
	_hud_objets.add_theme_constant_override("separation", 10)
	boite.add_child(_hud_objets)

	GameState.cristaux_changes.connect(func(_n: int) -> void: _maj_hud())
	GameState.stock_change.connect(_maj_hud)
	GameState.objet_ajoute.connect(func(_n: String) -> void: _maj_hud())
	_maj_hud()


func _style_plaque() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.106, 0.122, 0.231, 0.88)
	s.border_color = Color("F4F1EA")
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _maj_hud() -> void:
	_hud_cristaux.text = str(GameState.cristaux)
	for c in _hud_objets.get_children():
		c.queue_free()
	var articles := []
	if GameState.a_objet("Coton hydrophile"):
		articles.append(["coton", 1])
	if GameState.stock["bonbon"] > 0:
		articles.append(["bonbon", GameState.stock["bonbon"]])
	if GameState.stock["loupe"] > 0:
		articles.append(["loupe", GameState.stock["loupe"]])
	if GameState.a_chocolat:
		articles.append(["chocolat", 1])
	for a in articles:
		var ic := TextureRect.new()
		ic.texture = load("res://assets/sprites/%s.png" % a[0])
		ic.custom_minimum_size = Vector2(30, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hud_objets.add_child(ic)
		if a[1] > 1:
			var n := Label.new()
			n.text = "x%d" % a[1]
			n.add_theme_font_override("font", POLICE_TEXTE)
			n.add_theme_font_size_override("font_size", 20)
			n.add_theme_color_override("font_color", Color.WHITE)
			_hud_objets.add_child(n)
