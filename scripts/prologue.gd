extends Node2D
## Prologue animé façon bande-annonce de film : la nuit de l'accident.
##
## Le récit du narrateur (ancien dialogue « intro_accident ») est mis en scène :
##   - bandes noires de cinéma (2,39:1), grain de pellicule, vignette, aberration chromatique ;
##   - plans illustrés en vectoriel (assets/art/pro_*.svg) avec travellings, zooms lents,
##     coups de caméra et inclinaison « dutch angle » ;
##   - intertitres qui se tapent, mots-chocs qui claquent, flashs blancs, tremblements ;
##   - battements de cœur et silence brutal avant le titre.
## Maintenir Entrée / Espace / Échap pour passer.
## Toute la chronologie est dans _lancer() : on peut changer les durées et les textes librement.

const POLICE_TITRE: Font = preload("res://assets/fonts/Cinzel.ttf")
const POLICE_TEXTE: Font = preload("res://assets/fonts/Lato-Bold.ttf")
const OR := Color("F5C842")
const CREME := Color("F4F1EA")
const NUIT := Color("1B1F3B")
const HAUTEUR_BANDE := 92.0
const CENTRE := Vector2(640, 360)

const TEX_VILLE: Texture2D = preload("res://assets/art/pro_ville.svg")
const TEX_BAR: Texture2D = preload("res://assets/art/pro_bar.svg")
const TEX_OBJETS: Texture2D = preload("res://assets/art/pro_objets.svg")
const TEX_ROUTE: Texture2D = preload("res://assets/art/pro_route.svg")
const TEX_PHARES: Texture2D = preload("res://assets/art/pro_phares.svg")
const TEX_ELDRION: Texture2D = preload("res://assets/art/pro_eldrion.svg")

var _cam: Camera2D
var _plan: Sprite2D
var _couche_texte: CanvasLayer
var _bande_haut: ColorRect
var _bande_bas: ColorRect
var _noir: ColorRect
var _flash: ColorRect
var _label_passer: Label
var _film: ShaderMaterial
var _neige_arriere: CPUParticles2D
var _neige_avant: CPUParticles2D
var _vitesse: CPUParticles2D
var _termine := false
var _passer := 0.0
var _secousse := 0.0
var _secousse_force := 0.0
var _secousse_duree := 0.01
var _temps := 0.0
var _scintille := false          # enseigne du bar qui clignote


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	_creer_monde()
	_creer_calques()
	_lancer()


# --- Construction ------------------------------------------------------------------------

func _creer_monde() -> void:
	_plan = Sprite2D.new()
	_plan.position = CENTRE
	_plan.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_plan)
	_cam = Camera2D.new()
	_cam.position = CENTRE
	add_child(_cam)

	# Halo lumineux : les éléments surexposés (>1) rayonnent.
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 1.0)
	env.set_glow_level(4, 0.6)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _creer_calques() -> void:
	# Neige : une couche fine à l'arrière, une couche de gros flocons flous au premier plan.
	var c_neige := CanvasLayer.new()
	c_neige.layer = 5
	add_child(c_neige)
	_neige_arriere = _flocons(c_neige, 140, 3.0, 60.0, 110.0, 4.0, 8.0, 0.9)
	_neige_avant = _flocons(c_neige, 26, 2.0, 160.0, 260.0, 16.0, 28.0, 0.3)
	_neige_arriere.emitting = false
	_neige_avant.emitting = false
	_vitesse = CPUParticles2D.new()
	_vitesse.position = Vector2(640, 300)
	_vitesse.amount = 90
	_vitesse.lifetime = 0.9
	_vitesse.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_vitesse.emission_sphere_radius = 30.0
	_vitesse.direction = Vector2(0, 1)
	_vitesse.spread = 180.0
	_vitesse.gravity = Vector2.ZERO
	_vitesse.initial_velocity_min = 40.0
	_vitesse.initial_velocity_max = 140.0
	_vitesse.radial_accel_min = 700.0
	_vitesse.radial_accel_max = 1300.0
	_vitesse.texture = _texture_flocon()
	_vitesse.scale_amount_min = 0.15
	_vitesse.scale_amount_max = 0.4
	_vitesse.color = Color(0.85, 0.92, 1.0, 0.6)
	_vitesse.emitting = false
	c_neige.add_child(_vitesse)

	# Passe cinéma (grain, vignette, aberration).
	var c_film := CanvasLayer.new()
	c_film.layer = 10
	add_child(c_film)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film = ShaderMaterial.new()
	_film.shader = preload("res://shaders/film.gdshader")
	_film.set_shader_parameter("grain", 0.09)
	_film.set_shader_parameter("vignette", 0.95)
	_film.set_shader_parameter("aberration", 0.0022)
	rect.material = _film
	c_film.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Bandes noires.
	var c_bandes := CanvasLayer.new()
	c_bandes.layer = 15
	add_child(c_bandes)
	_bande_haut = ColorRect.new()
	_bande_haut.color = Color.BLACK
	_bande_haut.size = Vector2(1280, HAUTEUR_BANDE)
	_bande_haut.position = Vector2(0, -HAUTEUR_BANDE)
	c_bandes.add_child(_bande_haut)
	_bande_bas = ColorRect.new()
	_bande_bas.color = Color.BLACK
	_bande_bas.size = Vector2(1280, HAUTEUR_BANDE)
	_bande_bas.position = Vector2(0, 720)
	c_bandes.add_child(_bande_bas)

	_couche_texte = CanvasLayer.new()
	_couche_texte.layer = 20
	add_child(_couche_texte)

	# Rideau noir (fondus) et flash blanc.
	# Le rideau noir passe sous les textes (calque 20) pour qu'ils restent lisibles sur fond noir.
	var c_noir := CanvasLayer.new()
	c_noir.layer = 18
	add_child(c_noir)
	_noir = ColorRect.new()
	_noir.color = Color.BLACK
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_noir.add_child(_noir)
	_noir.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c_rideau := CanvasLayer.new()
	c_rideau.layer = 25
	add_child(c_rideau)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 0.93, 1)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_rideau.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.modulate.a = 0.0

	var c_ui := CanvasLayer.new()
	c_ui.layer = 40
	add_child(c_ui)
	_label_passer = Label.new()
	_label_passer.text = "Maintenir Entrée pour passer"
	_label_passer.add_theme_font_override("font", POLICE_TEXTE)
	_label_passer.add_theme_font_size_override("font_size", 20)
	_label_passer.add_theme_color_override("font_color", CREME)
	_label_passer.add_theme_color_override("font_outline_color", Color.BLACK)
	_label_passer.add_theme_constant_override("outline_size", 6)
	_label_passer.position = Vector2(1280 - 330, 720 - 52)
	_label_passer.modulate.a = 0.0
	c_ui.add_child(_label_passer)


func _flocons(parent: Node, quantite: int, vie: float, v_min: float, v_max: float, t_min: float, t_max: float, alpha: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(760, 10)
	p.position = Vector2(640, -20)
	p.amount = quantite
	p.lifetime = 9.0 / vie * 3.0
	p.preprocess = p.lifetime
	p.direction = Vector2(0.35, 1)
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = v_min
	p.initial_velocity_max = v_max
	p.scale_amount_min = t_min
	p.scale_amount_max = t_max
	p.color = Color(1, 1, 1, alpha)
	p.texture = _texture_flocon()
	p.scale_amount_min = t_min / 16.0
	p.scale_amount_max = t_max / 16.0
	parent.add_child(p)
	return p


## Petit disque doux (16 px) pour les flocons et les étincelles.
static func _texture_flocon() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 16
	t.height = 16
	return t


# --- Boucle -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_temps += delta
	if _secousse > 0.0:
		_secousse -= delta
		var k := clampf(_secousse / _secousse_duree, 0.0, 1.0)
		_cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _secousse_force * k
	else:
		_cam.offset = Vector2.ZERO
	if _scintille:
		# Enseigne au néon qui grésille.
		var f := 1.0 - (0.35 if sin(_temps * 31.0) * sin(_temps * 7.3) > 0.82 else 0.0)
		_plan.modulate = Color(f, f, f, 1)
	# « Maintenir pour passer ».
	if Input.is_action_pressed("interagir") or Input.is_key_pressed(KEY_ESCAPE):
		_passer += delta
	else:
		_passer = maxf(0.0, _passer - delta * 2.0)
	_label_passer.modulate.a = clampf(_passer * 3.0, 0.0, 1.0)
	if _passer >= 0.9 and not _termine:
		_fin(false)


func _p(secondes: float) -> bool:
	## Attend `secondes` ; retourne faux si le prologue est terminé (saut).
	if _termine:
		return false
	await get_tree().create_timer(secondes).timeout
	return not _termine


func _secouer(force: float, duree: float) -> void:
	_secousse_force = force
	_secousse_duree = maxf(duree, 0.01)
	_secousse = duree


func _eclair(duree := 0.5, intensite := 1.0) -> void:
	_flash.modulate.a = intensite
	create_tween().tween_property(_flash, "modulate:a", 0.0, duree)


func _fondu(vers: float, duree: float) -> void:
	var tw := create_tween()
	tw.tween_property(_noir, "modulate:a", vers, duree)


func _cadrer(zoom: float, pos := CENTRE, rot := 0.0) -> void:
	_cam.zoom = Vector2(zoom, zoom)
	_cam.position = pos
	_cam.rotation = rot


func _mouvement(zoom: float, pos: Vector2, duree: float, rot := 0.0, transition := Tween.TRANS_SINE) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_cam, "zoom", Vector2(zoom, zoom), duree).set_trans(transition).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "position", pos, duree).set_trans(transition).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "rotation", rot, duree).set_trans(transition).set_ease(Tween.EASE_IN_OUT)


func _barres(ouvertes: bool, duree := 1.4) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bande_haut, "position:y", 0.0 if ouvertes else -HAUTEUR_BANDE, duree).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bande_bas, "position:y", 720.0 - HAUTEUR_BANDE if ouvertes else 720.0, duree).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _plan_image(tex: Texture2D) -> void:
	_plan.texture = tex
	_plan.modulate = Color.WHITE
	_plan.position = CENTRE
	_scintille = false


# --- Textes -------------------------------------------------------------------------------

func _etiquette(texte: String, police: Font, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", police)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", maxi(6, taille / 6))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_couche_texte.add_child(l)
	return l


## Intertitre du narrateur : se tape lettre par lettre en bas de l'image, puis s'efface.
func _narration(texte: String, tenue: float, couleur := CREME, y := 540.0, taille := 36) -> void:
	if _termine:
		return
	var l := _etiquette(texte, POLICE_TEXTE, taille, couleur)
	l.position = Vector2(110, y)
	l.size = Vector2(1060, 80)
	l.visible_characters = 0
	var duree := texte.length() / 34.0
	var tw := create_tween()
	tw.tween_property(l, "visible_characters", texte.length(), duree)
	tw.tween_interval(tenue)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	# petits tics de machine à écrire
	var tics := create_tween()
	for i in int(duree / 0.09):
		tics.tween_callback(func() -> void: Sfx.jouer("tic", -22.0, randf_range(0.8, 1.1)))
		tics.tween_interval(0.09)


## Mot-choc : claque au centre de l'écran, grand, avec secousse et grondement.
func _choc(texte: String, tenue := 1.3, taille := 110, couleur := Color(1.7, 1.4, 0.7), y := 330.0, son := true) -> void:
	if _termine:
		return
	var l := _etiquette(texte, POLICE_TITRE, taille, couleur)
	l.size = Vector2(1280, taille * 1.5)
	l.position = Vector2(0, y - l.size.y / 2.0)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(2.2, 2.2)
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.07)
	tw.parallel().tween_property(l, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(tenue)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)
	if son:
		Sfx.jouer("grave", -6.0, 0.7)
		_secouer(9.0, 0.32)


func _intertitre(texte: String, tenue: float) -> void:
	if _termine:
		return
	var l := _etiquette(texte, POLICE_TITRE, 30, OR)
	l.size = Vector2(1280, 60)
	l.position = Vector2(0, 330)
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.9)
	tw.tween_interval(tenue)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)


func _battement(fois := 2, ecart := 0.16, volume := -10.0) -> void:
	var tw := create_tween()
	for i in fois:
		tw.tween_callback(func() -> void: Sfx.jouer("grave", volume, 0.42))
		tw.tween_interval(ecart)


# --- La chronologie -----------------------------------------------------------------------

func _lancer() -> void:
	Sfx.musique("ambiance_titre")
	if not await _p(0.5): return
	Sfx.jouer("carillon", -6.0, 0.7)
	_barres(true)
	if not await _p(1.2): return
	_intertitre("24 DÉCEMBRE   ·   23 H 47", 1.6)
	if not await _p(4.0): return

	# --- Plan 1 : la ville sous la neige -------------------------------------------------
	_plan_image(TEX_VILLE)
	_cadrer(1.0, CENTRE + Vector2(70, 10))
	_neige_arriere.emitting = true
	_neige_avant.emitting = true
	_fondu(0.0, 1.4)
	_mouvement(1.16, CENTRE + Vector2(-70, -14), 8.0)
	if not await _p(1.2): return
	_narration("Nuit de Noël.", 1.0)
	if not await _p(2.6): return
	_narration("La neige tombe sur une ville endormie.", 1.8)
	if not await _p(4.6): return

	# --- Plan 2 : le bar, la sortie d'Eldrion ----------------------------------------------
	Sfx.jouer("lancer", -12.0, 0.6)
	_eclair(0.35, 0.5)
	_plan_image(TEX_BAR)
	_scintille = true
	_cadrer(1.0, CENTRE + Vector2(0, -40))
	_mouvement(1.18, CENTRE + Vector2(-10, 20), 9.0)
	var eldrion := Sprite2D.new()
	eldrion.texture = TEX_ELDRION
	eldrion.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	eldrion.position = Vector2(640, 440)
	eldrion.scale = Vector2(0.42, 0.42)
	eldrion.modulate = Color(1, 1, 1, 0)
	add_child(eldrion)
	Sfx.jouer("porte_bois", -10.0, 0.9)
	var tw_e := create_tween().set_parallel(true)
	tw_e.tween_property(eldrion, "modulate:a", 1.0, 0.8)
	tw_e.tween_property(eldrion, "position", Vector2(700, 640), 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw_e.tween_property(eldrion, "scale", Vector2(1.05, 1.05), 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if not await _p(0.9): return
	_narration("Eldrion Vaskar sort du dernier bar ouvert,", 0.5)
	if not await _p(2.4): return
	_narration("les clés en main, l'âme en miettes.", 1.5, OR)
	if not await _p(5.0): return
	var tw_f := create_tween()
	tw_f.tween_property(eldrion, "modulate:a", 0.0, 0.3)
	tw_f.tween_callback(eldrion.queue_free)

	# --- Plan 3 : trois objets, trois coups de poing ---------------------------------------
	_plan_image(TEX_OBJETS)
	_battement(2, 0.18, -12.0)
	_eclair(0.25, 0.6)
	_cadrer(1.5, Vector2(200, 430))
	_mouvement(1.7, Vector2(210, 440), 2.6, 0.0, Tween.TRANS_LINEAR)
	_choc("PLUS DE FORTUNE.", 1.5, 92, Color(1.7, 1.4, 0.7), 150.0)
	if not await _p(2.6): return
	Sfx.jouer("clic", -4.0, 0.6)
	_eclair(0.25, 0.7)
	_cadrer(1.6, Vector2(640, 540))
	_mouvement(1.85, Vector2(640, 548), 2.4, 0.0, Tween.TRANS_LINEAR)
	_choc("PLUS D'ÉPOUSE.", 1.4, 92, Color(1.7, 1.4, 0.7), 150.0)
	if not await _p(2.5): return
	Sfx.jouer("clic", -4.0, 0.6)
	_eclair(0.25, 0.7)
	_cadrer(1.55, Vector2(1060, 500), -0.03)
	_mouvement(1.8, Vector2(1070, 506), 4.4, -0.03, Tween.TRANS_LINEAR)
	_choc("IL LUI RESTE UNE VOITURE,", 1.6, 70, Color(1.7, 1.4, 0.7), 140.0)
	if not await _p(2.3): return
	_narration("et assez d'alcool pour oublier les freins.", 1.6, Color(1.5, 0.75, 0.7), 540.0)
	if not await _p(4.2): return

	# --- Plan 4 : la route, la vitesse, les phares ------------------------------------------
	_fondu(1.0, 0.18)
	if not await _p(0.22): return
	_neige_arriere.emitting = true
	_neige_avant.emitting = true
	_plan_image(TEX_ROUTE)
	_cadrer(1.28, CENTRE + Vector2(0, 40))
	_vitesse.emitting = true
	_fondu(0.0, 0.2)
	_mouvement(1.0, CENTRE, 6.0, 0.0, Tween.TRANS_QUAD)
	_film.set_shader_parameter("aberration", 0.004)
	_battement(2, 0.2, -9.0)
	if not await _p(1.3): return
	_battement(2, 0.16, -7.0)
	if not await _p(1.3): return
	_battement(2, 0.13, -5.0)
	if not await _p(1.0): return

	# Les phares.
	Sfx.jouer("klaxon", -2.0)
	_plan_image(TEX_PHARES)
	_vitesse.emitting = false
	_cadrer(1.0)
	_mouvement(1.25, CENTRE, 1.2, 0.0, Tween.TRANS_EXPO)
	_eclair(0.7, 0.9)
	_secouer(22.0, 0.9)
	_choc("LES PHARES.", 1.0, 120, Color(2.0, 0.55, 0.5), 560.0)
	if not await _p(1.2): return

	# La glace : le monde glisse, l'image se renverse.
	Sfx.jouer("chute", -4.0, 0.7)
	_plan_image(TEX_ROUTE)
	_vitesse.emitting = true
	_cadrer(1.25, CENTRE + Vector2(60, 20), 0.0)
	_mouvement(1.5, CENTRE + Vector2(-80, 30), 1.4, -0.42, Tween.TRANS_QUAD)
	_film.set_shader_parameter("glitch", 0.9)
	_choc("LA GLACE.", 0.9, 120, Color(0.8, 1.5, 2.0), 560.0)
	if not await _p(1.3): return
	_film.set_shader_parameter("glitch", 0.0)

	# Le virage… puis le noir.
	Sfx.jouer("klaxon", -2.0, 0.8)
	_eclair(0.4, 1.0)
	_secouer(30.0, 0.5)
	_fondu(1.0, 0.04)
	Sfx.arreter_musique()
	_vitesse.emitting = false
	_neige_arriere.emitting = false
	_neige_avant.emitting = false
	_film.set_shader_parameter("aberration", 0.0016)
	if not await _p(0.5): return
	Sfx.jouer("grave", 0.0, 0.35)
	_narration("Le virage…", 1.0, CREME, 330.0, 44)
	if not await _p(2.4): return

	# Silence : un cœur qui ralentit.
	_battement(2, 0.3, -8.0)
	if not await _p(1.2): return
	_battement(2, 0.42, -11.0)
	if not await _p(1.7): return
	_narration("Puis le silence.", 2.0, OR, 330.0, 50)
	if not await _p(3.6): return

	# Titre.
	Sfx.jouer("grave", 0.0, 0.5)
	Sfx.jouer("carillon", -4.0, 0.5)
	_choc("DERNIÈRE TOURNÉE", 2.6, 92, Color(1.7, 1.4, 0.7), 320.0, false)
	_eclair(1.2, 0.35)
	_secouer(6.0, 0.6)
	if not await _p(1.6): return
	var sous := _etiquette("Une seconde chance. Trois portes.", POLICE_TEXTE, 30, CREME)
	sous.size = Vector2(1280, 50)
	sous.position = Vector2(0, 392)
	sous.modulate.a = 0.0
	var tw_s := create_tween()
	tw_s.tween_property(sous, "modulate:a", 1.0, 0.9)
	tw_s.tween_interval(1.6)
	tw_s.tween_property(sous, "modulate:a", 0.0, 0.6)
	if not await _p(3.8): return
	_fin(true)


## Sortie du prologue : éblouissement puis arrivée dans les Limbes.
func _fin(complet: bool) -> void:
	if _termine:
		return
	_termine = true
	Sfx.jouer("grave")
	if not complet:
		Sfx.jouer("klaxon", -8.0)
	_eclair(1.2, 1.0)
	_flash.modulate.a = 1.0
	GameState.point_arrivee = "Depart"
	Transition.aller_vers("res://scenes/carte.tscn", 1.0, "")
