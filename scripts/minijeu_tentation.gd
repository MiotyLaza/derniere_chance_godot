class_name MinijeuTentation
extends Minijeu
## Minijeu 3 : « Le couloir de l'oubli » (porte 3, Sylmara).
##
## Eldrion traverse, de gauche à droite, un couloir de pierre rouge au bord d'un
## ravin. Toutes les 8 s une illusion (Elowen, sa mère, son père...) apparaît.
## Pendant chaque illusion, 3 boutons ronds surgissent avec un anneau qui
## rétrécit : il faut cliquer dessus à temps. Bouton cliqué : tentation -10.
## Bouton manqué : tentation +25. À 100 %, Eldrion saute dans le ravin.
## Touche X : le bonbon dissipe l'illusion en cours (usage unique).
## Victoire : atteindre la porte avec une tentation < 100 %.

# --- Réglages de jeu ---------------------------------------------------------
const X_DEBUT := 110.0
const X_FIN := 1150.0            # porte de sortie
const VITESSE := 19.0            # px/s : traversée ~55 s (43 s avec le chocolat)
const Y_MIN := 390.0
const ILLUSIONS_MAX := 5
const PREMIERE_ILLUSION := 5.0   # s (temps réel) avant la première illusion
const INTERVALLE := 8.0
const NB_BOUTONS := 3
const DELAI_BOUTON := 0.9        # apparition du 1er bouton après l'illusion
const ECART_BOUTON := 1.3
const BAISSE_CLIC := 10.0
const HAUSSE_RATE := 25.0
const RAYON_BOUTON := 38.0
const RAYON_CLIC := 50.0
const RAYON_ANNEAU := 62.0       # épaisseur ajoutée autour du bouton au départ
const BORD_BASE := 560.0         # y du bord du ravin au début

# --- Couleurs ----------------------------------------------------------------
const PIERRE_1 := Color("2A0F1E")
const PIERRE_2 := Color("541020")
const PIERRE_3 := Color("7A1530")
const PIERRE_4 := Color("B3243B")
const SOL_1 := Color("8E3A4A")
const SOL_2 := Color("A8505E")
const RAVIN := Color("0A0A18")
const CREME := Color("F4F1EA")

enum Etat { CONSIGNE, JEU, FIN }

var _etat := Etat.CONSIGNE
var _temps := 0.0
var _temps_consigne := 0.0
var _tent := 0.0
var _etoiles := 0
var _pos := Vector2(X_DEBUT, 450.0)  # pieds d'Eldrion
var _bord := BORD_BASE
var _nb_ill := 0                 # illusions déjà lancées
var _prochain := PREMIERE_ILLUSION
var _ill_actif := false
var _ill_t := 0.0
var _ill_apparus := 0
var _ill_manque := false
var _ill_duree := 1.5
var _ill_sprite: PersonnageSprite
var _boutons: Array = []         # {pos, reste, duree}
var _effets: Array = []          # {pos, t, ok}
var _bonbon_utilise := false
var _flash := 0.0
var _bandeau_t := 0.0
var _chute := false

var _eld: PersonnageSprite
var _sylmara: PersonnageSprite
var _porte: Sprite2D
var _hud: Control
var _vignette: TextureRect
var _flash_rect: ColorRect
var _bandeau: Label
var _bandeau_fond: ColorRect
var _consigne: Control
var _tex_etoile: Texture2D = preload("res://assets/sprites/etoile.png")
var _tex_bonbon: Texture2D = preload("res://assets/sprites/bonbon.png")
const NOMS_ILL: Array[String] = ["elowen", "mere", "pere"]
var _repliques: Array[String] = [
	"Sylmara (voix d'Elowen) : Eldrion… viens, je te pardonne tout. Il suffit d'un pas.",
	"Sylmara (voix de sa mère) : Mon fils, tu as l'air si fatigué. Viens te reposer.",
	"Sylmara (voix de son père) : Je suis fier de toi, mon garçon. Approche.",
]
var _briques: Array = []
var _dalles: Array = []
var _rim: PackedVector2Array = PackedVector2Array()
var _torches := [200.0, 520.0, 840.0, 1100.0]
var _tex_lueur: GradientTexture2D


func _ready() -> void:
	nom_minijeu = "tentation"
	couleur_porte = Color("B3243B")
	RenderingServer.set_default_clear_color(RAVIN)
	Sfx.musique("musique_porte3")
	_tex_lueur = GradientTexture2D.new()
	var gl := Gradient.new()
	gl.offsets = PackedFloat32Array([0.0, 1.0])
	gl.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_tex_lueur.gradient = gl
	_tex_lueur.fill = GradientTexture2D.FILL_RADIAL
	_tex_lueur.fill_from = Vector2(0.5, 0.5)
	_tex_lueur.fill_to = Vector2(1.0, 0.5)
	_tex_lueur.width = 128
	_tex_lueur.height = 128
	_generer_decor()
	_creer_environnement()
	_creer_sprites()
	_creer_interface()


func _generer_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var teintes := [PIERRE_1, PIERRE_2, PIERRE_3, PIERRE_2]
	for rang in 6:
		var decal := 0.0 if rang % 2 == 0 else -40.0
		var x := decal
		while x < 1280.0:
			var c: Color = teintes[rng.randi() % 4]
			c = c.lerp(Color.BLACK, 0.12 * float(5 - rang) / 5.0 + rng.randf() * 0.1)
			_briques.append([Rect2(x, rang * 50.0, 80.0, 50.0), c])
			x += 80.0
	for rang in 5:
		var decal2 := 0.0 if rang % 2 == 0 else -52.0
		var x2 := decal2
		while x2 < 1280.0:
			var c2: Color = SOL_1.lerp(SOL_2, rng.randf())
			c2 = c2.lerp(Color.BLACK, 0.3 + rang * 0.04)
			_dalles.append([Rect2(x2, 300.0 + rang * 52.0, 104.0, 52.0), c2])
			x2 += 104.0
	for i in range(0, 1281, 40):
		_rim.append(Vector2(i, rng.randf_range(-6.0, 6.0)))


func _creer_environnement() -> void:
	# Le glow donne l'effet HDR sur les couleurs > 1 (flammes, boutons).
	var we := get_node_or_null("WorldEnvironment")
	if we == null:
		we = WorldEnvironment.new()
		we.name = "WorldEnvironment"
		add_child(we)
	if we.environment == null:
		var env := Environment.new()
		env.background_mode = Environment.BG_CANVAS
		env.glow_enabled = true
		env.glow_intensity = 0.8
		env.glow_hdr_threshold = 0.9
		we.environment = env


func _creer_sprites() -> void:
	_porte = Sprite2D.new()
	_porte.texture = preload("res://assets/art/porte_rouge.svg")
	_porte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_porte.position = Vector2(1195, 292)
	add_child(_porte)

	_sylmara = PersonnageSprite.new()
	_sylmara.charger("sylmara")
	_sylmara.regarder("gauche")
	_sylmara.position = Vector2(1020, 640)
	_sylmara.modulate = Color(0.45, 0.2, 0.5, 0.0)
	add_child(_sylmara)

	_eld = PersonnageSprite.new()
	_eld.charger("eldrion")
	_eld.regarder("droite")
	_eld.position = _pos
	add_child(_eld)

	_ill_sprite = PersonnageSprite.new()
	_ill_sprite.regarder("gauche")
	_ill_sprite.visible = false
	add_child(_ill_sprite)


func _creer_interface() -> void:
	# Vignette rouge (augmente avec la jauge).
	var couche_v := CanvasLayer.new()
	couche_v.layer = 3
	add_child(couche_v)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(0.6, 0, 0.05, 0), Color(0.6, 0, 0.05, 0), Color(0.55, 0, 0.06, 0.95)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	_vignette = TextureRect.new()
	_vignette.texture = gt
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche_v.add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.modulate.a = 0.0

	# HUD : jauge, étoiles, boutons à cliquer.
	var couche := CanvasLayer.new()
	couche.layer = 5
	add_child(couche)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche.add_child(_hud)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_dessiner_hud)

	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1, 0.1, 0.1, 0.35)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche.add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.modulate.a = 0.0

	# Bandeau de texte (non bloquant).
	_bandeau_fond = ColorRect.new()
	_bandeau_fond.color = Color(0.04, 0.02, 0.08, 0.82)
	_bandeau_fond.position = Vector2(110, 628)
	_bandeau_fond.size = Vector2(1060, 70)
	_bandeau_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche.add_child(_bandeau_fond)
	_bandeau = Label.new()
	_bandeau.size = Vector2(1020, 70)
	_bandeau.position = Vector2(20, 0)
	_bandeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bandeau.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bandeau.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bandeau.add_theme_font_override("font", police_texte)
	_bandeau.add_theme_font_size_override("font_size", 24)
	_bandeau.add_theme_color_override("font_color", CREME)
	_bandeau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bandeau_fond.add_child(_bandeau)
	_bandeau_fond.modulate.a = 0.0

	# Écran-consigne.
	var couche_c := CanvasLayer.new()
	couche_c.layer = 8
	add_child(couche_c)
	_consigne = ColorRect.new()
	(_consigne as ColorRect).color = Color(0.04, 0.01, 0.06, 0.82)
	_consigne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche_c.add_child(_consigne)
	_consigne.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var titre := Label.new()
	titre.text = "Le couloir de l'oubli"
	titre.position = Vector2(0, 200)
	titre.size = Vector2(1280, 80)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_override("font", police_titre)
	titre.add_theme_font_size_override("font_size", 56)
	titre.add_theme_color_override("font_color", OR)
	_consigne.add_child(titre)
	var texte := Label.new()
	texte.text = "Traverse. Quand les images apparaissent, clique sur les boutons avant qu'elles t'attirent. (X : bonbon)"
	texte.position = Vector2(200, 320)
	texte.size = Vector2(880, 160)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.add_theme_font_override("font", police_texte)
	texte.add_theme_font_size_override("font_size", 30)
	texte.add_theme_color_override("font_color", CREME)
	_consigne.add_child(texte)
	var suite := Label.new()
	suite.text = "Flèches / ZQSD pour marcher  -  clic pour continuer"
	suite.position = Vector2(0, 520)
	suite.size = Vector2(1280, 40)
	suite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	suite.add_theme_font_override("font", police_texte)
	suite.add_theme_font_size_override("font_size", 22)
	suite.add_theme_color_override("font_color", Color(0.75, 0.6, 0.65))
	_consigne.add_child(suite)


# --- Entrées -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _etat == Etat.CONSIGNE:
			if _temps_consigne > 0.5:
				_demarrer()
		elif _etat == Etat.JEU:
			_clic(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if _etat == Etat.CONSIGNE and _temps_consigne > 0.5:
			_demarrer()
		elif _etat == Etat.JEU and event.is_action_pressed("objet"):
			_utiliser_bonbon()


func _demarrer() -> void:
	if _etat != Etat.CONSIGNE:
		return
	_etat = Etat.JEU
	var tw := create_tween()
	tw.tween_property(_consigne, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_consigne.hide)


## Gestion d'un clic à la position `p` (coordonnées écran).
func _clic(p: Vector2) -> bool:
	var meilleur := -1
	for i in _boutons.size():
		var b: Dictionary = _boutons[i]
		if p.distance_to(b["pos"]) <= RAYON_CLIC:
			if meilleur < 0 or b["reste"] < _boutons[meilleur]["reste"]:
				meilleur = i
	if meilleur < 0:
		return false
	var cible: Dictionary = _boutons[meilleur]
	_boutons.remove_at(meilleur)
	_tent = maxf(0.0, _tent - BAISSE_CLIC)
	_effets.append({"pos": cible["pos"], "t": 0.0, "ok": true})
	Sfx.jouer("tic" if randf() < 0.5 else "tintement", -8.0, randf_range(0.95, 1.15))
	return true


func _utiliser_bonbon() -> void:
	if _bonbon_utilise:
		_message("Le bonbon est déjà fondu.", 2.0)
		return
	if not _ill_actif:
		_message("Aucune image à dissiper pour l'instant.", 2.0)
		return
	if int(GameState.stock.get("bonbon", 0)) <= 0 or not GameState.utiliser("bonbon"):
		_message("Tu n'as pas de bonbon…", 2.0)
		Sfx.jouer("rate", -10.0)
		return
	_bonbon_utilise = true
	Sfx.jouer("notification")
	_boutons.clear()
	_fin_illusion()


# --- Boucle de jeu -------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.25)
	_temps += delta
	if _etat == Etat.CONSIGNE:
		_temps_consigne += delta
		if _temps_consigne > 5.0:
			_demarrer()
	elif _etat == Etat.JEU:
		_maj_jeu(delta)
	_maj_visuel(delta)
	queue_redraw()
	_hud.queue_redraw()


func _maj_jeu(delta: float) -> void:
	var mult := GameState.multiplicateur_vitesse()
	# Marche.
	var v := Input.get_vector("gauche", "droite", "haut", "bas")
	var vit := VITESSE * mult
	_pos += v * vit * delta
	if _ill_actif:
		_pos.y += (8.0 + _tent * 0.25) * delta  # l'illusion tire vers le ravin
	_pos.x = clampf(_pos.x, X_DEBUT - 40.0, X_FIN + 30.0)
	_pos.y = clampf(_pos.y, Y_MIN, _bord - 8.0)
	_eld.animer(v * 100.0, delta)
	# Illusions.
	_prochain -= delta
	if _ill_actif:
		_maj_illusion(delta)
	elif _nb_ill < ILLUSIONS_MAX and _prochain <= 0.0:
		_lancer_illusion()
	# Boutons : anneaux qui rétrécissent.
	var i := _boutons.size() - 1
	while i >= 0:
		var b: Dictionary = _boutons[i]
		b["reste"] -= delta
		if b["reste"] <= 0.0:
			_boutons.remove_at(i)
			_manque(b["pos"])
		i -= 1
	if _etat != Etat.JEU:
		return
	# Fin de partie.
	if _tent >= 100.0:
		_defaite()
	elif _pos.x >= X_FIN:
		_victoire()


func _lancer_illusion() -> void:
	_ill_actif = true
	_ill_t = 0.0
	_ill_apparus = 0
	_ill_manque = false
	_ill_duree = 1.5 - 0.06 * _nb_ill
	var k := _nb_ill
	_nb_ill += 1
	_prochain += INTERVALLE * (0.8 if GameState.a_drapeau("bouteille_prise") else 1.0)  # la bouteille de Vyrelle affaiblit Eldrion
	# Plus on avance, plus l'illusion est proche et le ravin large.
	var distance := 430.0 - 75.0 * k
	var x := _pos.x + distance
	var face := 1
	if x > 1110.0:
		x = _pos.x - distance
		face = 2
	x = clampf(x, 80.0, 1130.0)
	_ill_sprite.charger(NOMS_ILL[k % 3])
	_ill_sprite.regarder("gauche" if face == 1 else "droite")
	_ill_sprite.position = Vector2(x, _bord_cible(k) + 46.0)
	_ill_sprite.modulate = Color(1.3, 0.6, 1.4, 0.0)
	_ill_sprite.visible = true
	Sfx.jouer("voix")
	_message(_repliques[k % 3], 3.0)


func _bord_cible(k: int) -> float:
	return BORD_BASE - 8.0 * float(k + 1)


func _maj_illusion(delta: float) -> void:
	_ill_t += delta
	if _ill_apparus < NB_BOUTONS and _ill_t >= DELAI_BOUTON + ECART_BOUTON * _ill_apparus:
		_ill_apparus += 1
		_boutons.append({"pos": _position_bouton(), "reste": _ill_duree, "duree": _ill_duree})
		Sfx.jouer("cristal", -12.0, 1.0 + 0.1 * _ill_apparus)
	if _ill_apparus >= NB_BOUTONS and _boutons.is_empty() and _etat == Etat.JEU:
		_fin_illusion()


func _position_bouton() -> Vector2:
	var essai := Vector2.ZERO
	for n in 12:
		essai = Vector2(randf_range(130.0, 1150.0), randf_range(130.0, 580.0))
		var ok := true
		for b in _boutons:
			if essai.distance_to(b["pos"]) < 170.0:
				ok = false
		if ok:
			break
	return essai


func _fin_illusion() -> void:
	if not _ill_actif:
		return
	_ill_actif = false
	if not _ill_manque:
		_etoiles = mini(_etoiles + 1, 5)
	_message("Eldrion : Vous n'êtes pas réels. Je ne vous suivrai plus.", 2.6)
	var tw := create_tween()
	tw.tween_property(_ill_sprite, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_ill_sprite.hide)


func _manque(p: Vector2) -> void:
	_ill_manque = true
	_tent = minf(100.0, _tent + HAUSSE_RATE)
	_flash = 1.0
	_effets.append({"pos": p, "t": 0.0, "ok": false})
	Sfx.jouer("rate")


func _defaite() -> void:
	_etat = Etat.FIN
	_chute = true
	_boutons.clear()
	_ill_actif = false
	var cible := Vector2(_pos.x + 30.0, _bord + 20.0)
	_eld.animer(Vector2.ZERO, 0.0)
	_eld.regarder("bas")
	_eld.actif = false
	var tw := create_tween()
	tw.tween_property(self, "_pos", cible, 0.45)
	tw.tween_callback(func() -> void: Sfx.jouer("chute"))
	tw.tween_property(_eld, "scale", Vector2(1.8, 1.8), 1.1)
	tw.parallel().tween_property(_eld, "rotation", 4.5, 1.1)
	tw.parallel().tween_property(self, "_pos:y", _bord + 230.0, 1.1).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_eld, "modulate:a", 0.0, 1.1)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void: terminer(false, _etoiles))


func _victoire() -> void:
	_etat = Etat.FIN
	_boutons.clear()
	if _ill_actif:
		_ill_actif = false
		_ill_sprite.visible = false
	Sfx.jouer("porte_bois")
	var tw := create_tween()
	tw.tween_property(self, "_pos", Vector2(1195.0, _pos.y - 20.0), 0.5)
	tw.parallel().tween_property(_eld, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void: terminer(true, _etoiles))


func _message(texte: String, duree: float) -> void:
	_bandeau.text = texte
	_bandeau_t = duree
	_bandeau_fond.modulate.a = 1.0


# --- Visuel --------------------------------------------------------------------

func _maj_visuel(delta: float) -> void:
	_bord = lerpf(_bord, _bord_cible(maxi(_nb_ill - 1, -1)) if _nb_ill > 0 else BORD_BASE, minf(1.0, delta * 2.0))
	# Eldrion (marche et respiration gérées par son sprite).
	var tremble := Vector2.ZERO
	if _etat == Etat.JEU and _tent > 40.0:
		tremble = Vector2(sin(_temps * 40.0), 0) * (_tent - 40.0) * 0.04
	var pli := Vector2(0, _tent * 0.1) if _etat == Etat.JEU else Vector2.ZERO
	if _etat != Etat.FIN or not _chute:
		_eld.rotation = 0.0
	_eld.position = _pos + tremble + pli
	if _etat == Etat.JEU:
		var teinte := clampf(_tent / 100.0, 0.0, 1.0)
		_eld.modulate = Color(1.0 + 0.2 * teinte, 1.0 - 0.45 * teinte, 1.0 - 0.2 * teinte, _eld.modulate.a)
	# Illusion : scintillement et ondulation.
	if _ill_sprite.visible:
		var a := _ill_sprite.modulate.a
		if _ill_actif:
			a = (0.62 + 0.14 * sin(_temps * 9.0) + 0.06 * sin(_temps * 31.0)) * clampf(_ill_t / 0.6, 0.0, 1.0)
		_ill_sprite.modulate.a = clampf(a, 0.0, 1.0) if _ill_actif else _ill_sprite.modulate.a
		_ill_sprite.rotation = 0.045 * sin(_temps * 3.0)
	# Sylmara dans l'ombre.
	var cible_a := 0.12 + (0.3 if _ill_actif else 0.0) + 0.2 * _tent / 100.0
	_sylmara.modulate.a = lerpf(_sylmara.modulate.a, cible_a, delta * 2.0)
	# Vignette et flash.
	var pulse := 0.06 * sin(_temps * 6.0) * (_tent / 100.0)
	_vignette.modulate.a = clampf(_tent / 100.0 * 0.95 + pulse, 0.0, 1.0)
	_flash = maxf(0.0, _flash - delta * 3.0)
	_flash_rect.modulate.a = _flash
	# Bandeau.
	if _bandeau_t > 0.0:
		_bandeau_t -= delta
		if _bandeau_t < 0.5:
			_bandeau_fond.modulate.a = maxf(0.0, _bandeau_t / 0.5)
	# Effets de clic.
	var j := _effets.size() - 1
	while j >= 0:
		_effets[j]["t"] += delta
		if _effets[j]["t"] > 0.45:
			_effets.remove_at(j)
		j -= 1


func _draw() -> void:
	# Mur du fond.
	for br in _briques:
		var r: Rect2 = br[0]
		draw_rect(r, br[1])
		draw_rect(r, PIERRE_1, false, 2.0)
	draw_rect(Rect2(0, 286, 1280, 14), PIERRE_4)
	draw_rect(Rect2(0, 286, 1280, 3), Color("D8506A"))
	# Sol en dalles.
	for d in _dalles:
		var rd: Rect2 = d[0]
		draw_rect(rd, d[1])
		draw_rect(rd, Color(0.2, 0.05, 0.1, 0.7), false, 2.0)
		draw_line(rd.position + Vector2(3, 3), rd.position + Vector2(rd.size.x - 3, 3), Color(1, 0.7, 0.7, 0.08), 2.0)
	# Ombre du mur sur le sol.
	for n in 6:
		draw_rect(Rect2(0, 300 + n * 7, 1280, 7), Color(0.1, 0.0, 0.05, 0.38 - n * 0.06))
	# Torches : support, flamme (HDR) et halo de lumière.
	for tx in _torches:
		var flick := 0.85 + 0.15 * sin(_temps * 11.0 + tx) + 0.05 * sin(_temps * 27.0 + tx * 2.0)
		draw_texture_rect(_tex_lueur, Rect2(tx - 260.0 * flick, 340.0 - 130.0 * flick, 520.0 * flick, 260.0 * flick), false, Color(1.0, 0.45, 0.2, 0.30))
		draw_texture_rect(_tex_lueur, Rect2(tx - 90.0 * flick, 170.0 - 90.0 * flick, 180.0 * flick, 180.0 * flick), false, Color(1.0, 0.55, 0.2, 0.45))
		draw_rect(Rect2(tx - 5, 176, 10, 38), Color("2A0F1E"))
		draw_rect(Rect2(tx - 12, 170, 24, 10), Color("4a3030"))
		var h := 30.0 * flick
		var flamme := PackedVector2Array([
			Vector2(tx - 11, 172), Vector2(tx - 7, 172 - h * 0.6), Vector2(tx + sin(_temps * 9.0 + tx) * 3.0, 172 - h),
			Vector2(tx + 8, 172 - h * 0.55), Vector2(tx + 11, 172)])
		draw_colored_polygon(flamme, Color(2.0, 0.9, 0.3))
		var coeur := PackedVector2Array([
			Vector2(tx - 5, 172), Vector2(tx, 172 - h * 0.6), Vector2(tx + 5, 172)])
		draw_colored_polygon(coeur, Color(2.4, 1.8, 0.8))
	# Ravin.
	var poly := PackedVector2Array()
	for p in _rim:
		poly.append(Vector2(p.x, _bord + p.y))
	var contour := poly.duplicate()
	poly.append(Vector2(1280, 720))
	poly.append(Vector2(0, 720))
	draw_colored_polygon(poly, RAVIN)
	draw_polyline(contour, PIERRE_2, 10.0)
	draw_polyline(contour, SOL_2.darkened(0.2), 4.0)
	# Profondeur : bandes de plus en plus sombres + rougeoiement du vide.
	for n in 5:
		var yy := _bord + 28.0 + n * 34.0
		draw_rect(Rect2(0, yy, 1280, 34), Color(0.0, 0.0, 0.03, 0.12 * n))
	draw_rect(Rect2(0, 690, 1280, 30), Color(0.6, 0.05, 0.12, 0.08 + 0.25 * _tent / 100.0))
	# Brume qui dérive.
	for n in 16:
		var bx := fposmod(n * 131.0 + _temps * (9.0 + (n % 4) * 5.0), 1500.0) - 110.0
		var by := _bord + 30.0 + float((n * 53) % 130) + sin(_temps * 0.7 + n) * 8.0
		var br2 := 46.0 + (n % 3) * 22.0
		draw_texture_rect(_tex_lueur, Rect2(bx - br2 * 2.0, by - br2, br2 * 4.0, br2 * 2.0), false, Color(0.5, 0.35, 0.6, 0.16))
	# Brume légère à la lèvre du ravin.
	draw_rect(Rect2(0, _bord - 8, 1280, 22), Color(0.5, 0.3, 0.5, 0.10))
	# Fil de tentation entre l'illusion et Eldrion.
	if _ill_actif and _ill_sprite.visible:
		var a := 0.25 + 0.15 * sin(_temps * 8.0)
		draw_dashed_line(_ill_sprite.position + Vector2(0, -20), _eld.position, Color(0.9, 0.4, 1.0, a), 3.0, 14.0)


func _dessiner_hud() -> void:
	# Boutons et anneaux.
	for b in _boutons:
		var p: Vector2 = b["pos"]
		var f: float = clampf(b["reste"] / b["duree"], 0.0, 1.0)
		var rayon := RAYON_BOUTON + RAYON_ANNEAU * f
		var couleur := Color(1.8, 0.2, 0.2).lerp(Color(2.0, 1.6, 0.5), f)
		_hud.draw_circle(p, RAYON_BOUTON + 8.0, Color(0, 0, 0, 0.35))
		_hud.draw_arc(p, rayon, 0.0, TAU, 64, couleur, 6.0, true)
		_hud.draw_circle(p, RAYON_BOUTON, Color(1.5, 1.15, 0.35))
		_hud.draw_circle(p, RAYON_BOUTON - 8.0, Color(1.1, 0.8, 0.2))
		_hud.draw_circle(p + Vector2(-9, -10), 10.0, Color(1.7, 1.6, 1.3, 0.85))
		_hud.draw_arc(p, RAYON_BOUTON, 0.0, TAU, 40, CREME, 3.0, true)
	# Effets de clic / de ratage.
	for e in _effets:
		var k: float = e["t"] / 0.45
		var c := Color(2.0, 1.7, 0.7, 1.0 - k) if e["ok"] else Color(2.0, 0.2, 0.2, 1.0 - k)
		_hud.draw_arc(e["pos"], RAYON_BOUTON + 70.0 * k, 0.0, TAU, 48, c, 5.0 * (1.0 - k) + 1.0, true)
	# Jauge de tentation.
	var bx := 380.0
	var by := 40.0
	var larg := 520.0
	var haut := 26.0
	_hud.draw_string(police_titre, Vector2(bx, by - 8.0), "Tentation", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, CREME)
	_hud.draw_rect(Rect2(bx - 4, by - 4, larg + 8, haut + 8), Color(0.04, 0.02, 0.08, 0.85))
	_hud.draw_rect(Rect2(bx - 4, by - 4, larg + 8, haut + 8), PIERRE_4, false, 3.0)
	var frac := clampf(_tent / 100.0, 0.0, 1.0)
	var cj := Color("F5C842").lerp(Color("E0203A"), frac)
	if frac > 0.0:
		_hud.draw_rect(Rect2(bx, by, larg * frac, haut), cj)
		_hud.draw_rect(Rect2(bx, by, larg * frac, 6), Color(1, 1, 1, 0.25))
	for n in range(1, 10):
		_hud.draw_line(Vector2(bx + larg * n / 10.0, by), Vector2(bx + larg * n / 10.0, by + haut), Color(0, 0, 0, 0.4), 1.0)
	_hud.draw_string(police_texte, Vector2(bx + larg + 18.0, by + 22.0), "%d %%" % int(round(_tent)), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, CREME)
	# Étoiles gagnées.
	for n in ILLUSIONS_MAX:
		var gagne := n < _etoiles
		_hud.draw_texture_rect(_tex_etoile, Rect2(1000 + n * 40, 8, 32, 32), false, Color(1.6, 1.4, 0.7) if gagne else Color(0.3, 0.2, 0.3, 0.6))
	_hud.draw_string(police_texte, Vector2(1000, 62), "Illusions : %d / %d" % [_nb_ill, ILLUSIONS_MAX], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.7, 0.75))
	# Bonbon.
	var n_b := int(GameState.stock.get("bonbon", 0))
	var dispo := n_b > 0 and not _bonbon_utilise
	_hud.draw_texture_rect(_tex_bonbon, Rect2(30, 14, 40, 40), false, Color.WHITE if dispo else Color(0.35, 0.3, 0.35, 0.6))
	_hud.draw_string(police_texte, Vector2(78, 44), "X  x%d" % n_b, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, CREME if dispo else Color(0.55, 0.45, 0.5))
