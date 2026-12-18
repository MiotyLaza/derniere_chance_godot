extends Minijeu
## Minijeu 2 : « Le verre qui déborde » (porte 2, Ozmaros, salon de jeu).
##
## Ozmaros pose 5 pièces par manche (+40) : son verre déborde à la 3e manche.
## Le verre d'Eldrion est truqué (90) et une pièce ajoute 8. Par tour :
##   1) tamponner avec le coton (facultatif, 4 usages en tout, barre de timing) ;
##   2) poser UNE pièce (en poser plus = débordement immédiat) ;
##   puis les verres changent de place.
## Victoire : le verre d'Ozmaros déborde le premier. Étoile = tamponnage parfait.

const TEX_PIECE: Texture2D = preload("res://assets/sprites/piece.png")
const TEX_COTON: Texture2D = preload("res://assets/sprites/coton.png")
const TEX_ETOILE: Texture2D = preload("res://assets/sprites/etoile.png")

const EMERAUDE := Color("2E8B57")
const CREME := Color("F4F1EA")
const OR_LUMINEUX := Color(1.7, 1.35, 0.5)

const NIVEAU_DEPART_E := 90
const NIVEAU_DEPART_O := 20
const VALEUR_PIECE := 8
const PIECES_OZMAROS := 5
const MANCHES := 3
const COTONS_MAX := 4
const NIVEAU_MAX := 100
const VITESSE_CURSEUR := 1.7  # unités de barre par seconde (barre de -1 à 1)
const ZONE_VERTE := 0.14
const ZONE_JAUNE := 0.45

const SLOT_G := Vector2(400, 545)
const SLOT_D := Vector2(880, 545)
const HAUT_VERRE := 250.0

enum Etat { CONSIGNE, CHOIX, TIMING, ANIM, FIN }

var _etat: Etat = Etat.CONSIGNE
var _manche := 1
var _cotons := COTONS_MAX
var _etoiles := 0
var _niv_e := NIVEAU_DEPART_E
var _niv_o := NIVEAU_DEPART_O
var _nb_pieces := 1
var _dir := 1.0

var _verre_e: VerreVue
var _verre_o: VerreVue
var _barre: BarreTiming
var _coton_sprite: Sprite2D
var _icones_coton: Array[Sprite2D] = []
var _lbl_manche: Label
var _lbl_msg: Label
var _lbl_pieces: Label
var _lbl_aide: Label
var _lbl_coton_titre: Label
var _couche_consigne: CanvasLayer
var _eldrion: PersonnageSprite
var _ozmaros: PersonnageSprite


# ---------------------------------------------------------------- vues internes

class Decor:
	extends Node2D
	var temps := 0.0

	func _process(delta: float) -> void:
		temps += delta
		queue_redraw()

	func _draw() -> void:
		# Mur : dégradé vertical sombre.
		var haut := Color("0E1A16")
		var bas := Color("14261E")
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 545), Vector2(0, 545)]),
			PackedColorArray([haut, haut, bas, bas])
		)
		# Boiseries : colonnes émeraude sombre.
		for i in 11:
			var x := 20.0 + i * 120.0
			draw_rect(Rect2(x, 90, 80, 400), Color(0.18, 0.55, 0.34, 0.07))
			draw_rect(Rect2(x, 90, 80, 400), Color(0.18, 0.55, 0.34, 0.18), false, 2.0)
		draw_rect(Rect2(0, 80, 1280, 6), Color(0.96, 0.78, 0.26, 0.55))
		draw_rect(Rect2(0, 495, 1280, 6), Color(0.96, 0.78, 0.26, 0.4))
		# Halo de lustre au centre.
		for k in 6:
			var r := 380.0 - k * 55.0
			draw_circle(Vector2(640, 300), r, Color(0.18, 0.6, 0.4, 0.025))
		# Table de jeu en feutre vert.
		draw_rect(Rect2(0, 545, 1280, 175), Color("1A5A40"))
		draw_rect(Rect2(0, 545, 1280, 175), Color(0, 0, 0, 0.12))
		draw_rect(Rect2(0, 535, 1280, 14), Color("5C3B1E"))
		draw_rect(Rect2(0, 535, 1280, 3), Color(1.6, 1.3, 0.5))
		for i in 9:
			draw_line(Vector2(0, 580 + i * 18), Vector2(1280, 580 + i * 18), Color(0, 0, 0, 0.06), 2.0)
		# Liseré doré sur le feutre.
		draw_rect(Rect2(60, 570, 1160, 130), Color(0.96, 0.78, 0.26, 0.28), false, 3.0)


class VerreVue:
	extends Node2D
	var nom := ""
	var couleur_nom := Color.WHITE
	var police: Font
	var police_texte: Font
	var niveau := 0.0:
		set(v):
			niveau = v
			queue_redraw()
	var onde := 0.0
	var coule := 0.0
	var flaque := 0.0
	var debord := false
	var temps := 0.0
	var gouttes: Array = []

	const H := 250.0

	func _demi(h: float) -> float:
		return lerpf(54.0, 74.0, h / H)

	func _process(delta: float) -> void:
		temps += delta
		if debord:
			for i in 3:
				var cote := -1.0 if randf() < 0.5 else 1.0
				gouttes.append([Vector2(cote * 76.0, -H), Vector2(cote * randf_range(30, 160), randf_range(-220, -60))])
		for g in gouttes:
			g[1].y += 900.0 * delta
			g[0] += g[1] * delta
		gouttes = gouttes.filter(func(g: Array) -> bool: return g[0].y < 4.0)
		queue_redraw()

	func _draw() -> void:
		# Flaque sur la table.
		if flaque > 0.01:
			var pts := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				pts.append(Vector2(cos(a) * (90.0 + 170.0 * flaque), 6.0 + sin(a) * (12.0 + 26.0 * flaque)))
			draw_colored_polygon(pts, Color(0.3, 0.6, 1.0, 0.45))
		# Ombre portée.
		draw_colored_polygon(
			PackedVector2Array([Vector2(-64, 4), Vector2(64, 4), Vector2(72, 12), Vector2(-72, 12)]),
			Color(0, 0, 0, 0.3)
		)
		# Verre (fond translucide).
		var contour := PackedVector2Array(
			[Vector2(-54, 0), Vector2(54, 0), Vector2(74, -H), Vector2(-74, -H)]
		)
		draw_colored_polygon(contour, Color(0.75, 0.92, 1.0, 0.1))
		# Eau.
		var n := clampf(niveau, 0.0, 100.0) / 100.0
		var hw := (H - 14.0) * n
		if hw > 1.0:
			var pts2 := PackedVector2Array()
			var cols := PackedColorArray()
			var d0 := _demi(0.0) - 3.0
			pts2.append(Vector2(-d0, -2))
			cols.append(Color(0.1, 0.3, 0.75, 0.9))
			pts2.append(Vector2(d0, -2))
			cols.append(Color(0.1, 0.3, 0.75, 0.9))
			var d1 := _demi(hw) - 3.0
			var amp := 1.2 + onde * 6.0
			for i in 17:
				var t := i / 16.0
				var x := lerpf(d1, -d1, t)
				pts2.append(Vector2(x, -hw - sin(temps * 3.0 + i * 0.9) * amp))
				cols.append(Color(0.35, 0.68, 1.0, 0.85))
			draw_polygon(pts2, cols)
			draw_polyline(
				PackedVector2Array(pts2.slice(2)), Color(0.85, 0.97, 1.0, 0.9), 2.0
			)
		# Reflets.
		draw_line(Vector2(-60, -H + 26), Vector2(-52, -70), Color(1, 1, 1, 0.35), 5.0)
		draw_line(Vector2(-47, -H + 30), Vector2(-45, -H + 70), Color(1, 1, 1, 0.3), 4.0)
		draw_line(Vector2(50, -H + 40), Vector2(46, -H + 90), Color(1, 1, 1, 0.18), 3.0)
		# Graduations.
		for i in range(1, 5):
			var yy := -(H - 14.0) * i / 4.0
			draw_line(Vector2(_demi(-yy) - 14.0, yy), Vector2(_demi(-yy) - 3.0, yy), Color(1, 1, 1, 0.45), 2.0)
		# Contour.
		draw_polyline(
			PackedVector2Array([contour[3], contour[0], contour[1], contour[2]]),
			Color(0.9, 0.97, 1.0, 0.85),
			4.0
		)
		draw_line(Vector2(-76, -H), Vector2(76, -H), Color(1.7, 1.35, 0.5), 5.0)
		# Eau qui coule par-dessus.
		if coule > 0.01:
			var l := H * coule
			for cote in [-1.0, 1.0]:
				var x0: float = cote * 76.0
				draw_line(Vector2(x0, -H), Vector2(x0 + cote * 6.0, -H + l), Color(0.4, 0.72, 1.0, 0.9), 9.0)
				draw_line(Vector2(x0 + cote * 2.0, -H), Vector2(x0 + cote * 8.0, -H + l), Color(0.85, 0.97, 1.0, 0.6), 3.0)
			draw_line(Vector2(-78, -H - 5), Vector2(78, -H - 5), Color(0.4, 0.72, 1.0, 0.8), 8.0)
		for g in gouttes:
			draw_circle(g[0], 4.0, Color(0.5, 0.78, 1.0, 0.9))
		# Nom et barre de niveau numérique.
		var barre_y := -H - 46.0
		draw_string(
			police, Vector2(-120, barre_y - 12), nom, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 24, couleur_nom
		)
		draw_rect(Rect2(-80, barre_y, 160, 22), Color(0.05, 0.08, 0.08, 0.85))
		var f := clampf(niveau / 100.0, 0.0, 1.0)
		var c := Color("4FC27A").lerp(Color("F5C842"), clampf((f - 0.5) / 0.3, 0.0, 1.0))
		c = c.lerp(Color("E04848"), clampf((f - 0.8) / 0.2, 0.0, 1.0))
		draw_rect(Rect2(-78, barre_y + 2, 156.0 * f, 18), c)
		draw_rect(Rect2(-80, barre_y, 160, 22), Color(0.96, 0.78, 0.26), false, 2.0)
		draw_string_outline(
			police_texte, Vector2(-80, barre_y + 17), "%d / 100" % int(round(niveau)),
			HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, 5, Color(0.03, 0.06, 0.05)
		)
		draw_string(
			police_texte, Vector2(-80, barre_y + 17), "%d / 100" % int(round(niveau)),
			HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, Color(1, 1, 1)
		)


class BarreTiming:
	extends Node2D
	var curseur := 0.0
	const L := 460.0
	const Ht := 36.0

	func _draw() -> void:
		var r := Rect2(-L / 2.0, -Ht / 2.0, L, Ht)
		draw_rect(r, Color("C0392B"))
		var wj := L / 2.0 * 0.45
		draw_rect(Rect2(-wj, -Ht / 2.0, wj * 2.0, Ht), Color("E8B923"))
		var wv := L / 2.0 * 0.14
		draw_rect(Rect2(-wv, -Ht / 2.0, wv * 2.0, Ht), Color(0.3, 1.5, 0.6))
		draw_rect(r, Color(1.7, 1.35, 0.5), false, 3.0)
		var x := curseur * L / 2.0
		draw_rect(Rect2(x - 3, -Ht / 2.0 - 8, 6, Ht + 16), Color(1.5, 1.5, 1.5))
		draw_colored_polygon(
			PackedVector2Array([Vector2(x - 9, -Ht / 2.0 - 16), Vector2(x + 9, -Ht / 2.0 - 16), Vector2(x, -Ht / 2.0 - 4)]),
			Color(1.5, 1.5, 1.5)
		)


# ------------------------------------------------------------------ mise en place

func _ready() -> void:
	couleur_porte = EMERAUDE
	if nom_minijeu == "minijeu":
		nom_minijeu = "pari"
	RenderingServer.set_default_clear_color(Color("0E1A16"))
	Sfx.musique("musique_porte2")
	_construire()
	_afficher_consigne()


func _construire() -> void:
	add_child(Decor.new())

	_verre_e = _creer_verre("ELDRION", Color("8FD8FF"), SLOT_G, NIVEAU_DEPART_E)
	_verre_o = _creer_verre("OZMAROS", Color("FF9A7A"), SLOT_D, NIVEAU_DEPART_O)

	_eldrion = _creer_perso("eldrion", Vector2(135, 520), "droite")
	_ozmaros = _creer_perso("ozmaros", Vector2(1145, 520), "gauche")

	_barre = BarreTiming.new()
	_barre.position = Vector2(640, 628)
	_barre.visible = false
	add_child(_barre)

	_coton_sprite = Sprite2D.new()
	_coton_sprite.texture = TEX_COTON
	_coton_sprite.scale = Vector2(4, 4)
	_coton_sprite.z_index = 6
	_coton_sprite.visible = false
	add_child(_coton_sprite)

	# Interface.
	var titre := _lbl("Le verre qui déborde", Vector2(0, 14), 34, CREME, 1280, true, true)
	titre.modulate = Color(1.3, 1.2, 0.9)
	_lbl_manche = _lbl("", Vector2(900, 24), 24, OR, 360, false)
	_lbl_manche.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_coton_titre = _lbl("COTON", Vector2(28, 14), 18, CREME, 120, false)
	for i in COTONS_MAX:
		var s := Sprite2D.new()
		s.texture = TEX_COTON
		s.scale = Vector2(2.5, 2.5)
		s.position = Vector2(48 + i * 44, 58)
		add_child(s)
		_icones_coton.append(s)
	_lbl_msg = _lbl("", Vector2(0, 108), 30, OR, 1280, true)
	_lbl_pieces = _lbl("", Vector2(0, 566), 22, CREME, 1280, true)
	_lbl_aide = _lbl("", Vector2(0, 676), 20, CREME, 1280, true)
	_maj_hud()


func _creer_verre(nom: String, couleur: Color, pos: Vector2, niv: int) -> VerreVue:
	var v := VerreVue.new()
	v.nom = nom
	v.couleur_nom = couleur
	v.police = police_titre
	v.police_texte = police_texte
	v.position = pos
	v.niveau = float(niv)
	v.z_index = 1
	add_child(v)
	return v


func _creer_perso(nom: String, pos: Vector2, regard: String) -> PersonnageSprite:
	var s := PersonnageSprite.new()
	s.charger(nom)
	s.regarder(regard)
	s.position = pos
	add_child(s)
	return s


func _lbl(texte: String, pos: Vector2, taille: int, couleur: Color, largeur: float, centre := true, titre := false) -> Label:
	var l := creer_label(texte, pos, taille, couleur)
	if titre:
		l.add_theme_font_override("font", police_titre)
	l.custom_minimum_size = Vector2(largeur, 0)
	l.size = Vector2(largeur, 0)
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _afficher_consigne() -> void:
	_etat = Etat.CONSIGNE
	_couche_consigne = CanvasLayer.new()
	_couche_consigne.layer = 10
	add_child(_couche_consigne)
	var fond := ColorRect.new()
	fond.color = Color(0.04, 0.08, 0.065, 0.95)
	fond.size = Vector2(1280, 720)
	_couche_consigne.add_child(fond)
	var cadre := ColorRect.new()
	cadre.color = Color(0, 0, 0, 0)
	cadre.position = Vector2(90, 60)
	cadre.size = Vector2(1100, 600)
	_couche_consigne.add_child(cadre)
	var ligne := ColorRect.new()
	ligne.color = Color(0.96, 0.78, 0.26, 0.8)
	ligne.position = Vector2(90, 60)
	ligne.size = Vector2(1100, 3)
	_couche_consigne.add_child(ligne)
	var ligne2 := ColorRect.new()
	ligne2.color = ligne.color
	ligne2.position = Vector2(90, 657)
	ligne2.size = Vector2(1100, 3)
	_couche_consigne.add_child(ligne2)

	var textes: Array = [
		["Le verre qui déborde", 56, OR_LUMINEUX, 90, true],
		["Ozmaros te défie : fais déborder SON verre avant le tien.", 28, CREME, 190, false],
		["Chaque pièce fait monter l'eau de 8. Ton verre est déjà presque plein...", 24, CREME, 250, false],
		["Le coton absorbe l'eau (4 fois en tout) : Espace pour tamponner,", 24, CREME, 320, false],
		["puis Espace encore pour arrêter le curseur, le plus près du vert.", 24, CREME, 356, false],
		["Entrée ou E : poser ta pièce et finir ton tour.   Haut / Bas : nombre de pièces.", 24, CREME, 410, false],
		["Une seule pièce par tour !", 32, OR_LUMINEUX, 480, false],
		["Aeliora : « Tamponne, doucement, petit à petit. Garde ton sang-froid. »", 24, Color("8FE0B0"), 550, false],
		["Appuie sur Entrée pour commencer", 26, CREME, 608, false],
	]
	for t in textes:
		var l := Label.new()
		l.text = t[0]
		l.position = Vector2(0, t[3])
		l.size = Vector2(1280, 40)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", police_titre if t[4] else police_texte)
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", t[2])
		_couche_consigne.add_child(l)
		if t[0].begins_with("Appuie"):
			var tw := l.create_tween().set_loops()
			tw.tween_property(l, "modulate:a", 0.35, 0.7)
			tw.tween_property(l, "modulate:a", 1.0, 0.7)


# ------------------------------------------------------------------------ entrées

func _unhandled_input(event: InputEvent) -> void:
	if _etat == Etat.CONSIGNE and event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		commencer()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		var valider := k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_E
		if _etat == Etat.CONSIGNE:
			if valider or k == KEY_SPACE:
				get_viewport().set_input_as_handled()
				commencer()
			return
		if k == KEY_SPACE:
			get_viewport().set_input_as_handled()
			if _etat == Etat.CHOIX:
				tamponner()
			elif _etat == Etat.TIMING:
				arreter_tampon()
		elif valider:
			get_viewport().set_input_as_handled()
			poser()
	if _etat == Etat.CHOIX:
		if event.is_action_pressed("haut"):
			changer_pieces(1)
		elif event.is_action_pressed("bas"):
			changer_pieces(-1)


func _process(delta: float) -> void:
	if _etat == Etat.TIMING:
		_barre.curseur += _dir * VITESSE_CURSEUR * delta
		if _barre.curseur >= 1.0:
			_barre.curseur = 1.0
			_dir = -1.0
		elif _barre.curseur <= -1.0:
			_barre.curseur = -1.0
			_dir = 1.0
		_barre.queue_redraw()


# ------------------------------------------------------------- actions du joueur

func commencer() -> void:
	if _etat != Etat.CONSIGNE:
		return
	Sfx.jouer("menu_clic")
	_couche_consigne.queue_free()
	_nouveau_tour()


func _nouveau_tour() -> void:
	_etat = Etat.CHOIX
	_nb_pieces = 1
	_barre.visible = false
	_maj_hud()
	_msg("Ton tour. Tamponne si tu l'oses, puis pose ta pièce.", CREME)


func changer_pieces(delta: int) -> void:
	if _etat != Etat.CHOIX:
		return
	var n := clampi(_nb_pieces + delta, 1, 3)
	if n != _nb_pieces:
		_nb_pieces = n
		Sfx.jouer("clic")
		_maj_hud()


## Lance la barre de timing (Espace pendant le choix).
func tamponner() -> void:
	if _etat != Etat.CHOIX:
		return
	if _cotons <= 0:
		Sfx.jouer("rate")
		_msg("Plus de coton !", Color("FF9A7A"))
		return
	_etat = Etat.TIMING
	_dir = 1.0 if randf() < 0.5 else -1.0
	_barre.curseur = -_dir
	_barre.visible = true
	_maj_hud()


## Arrête le curseur (Espace pendant la barre) et applique le tamponnage.
func arreter_tampon() -> void:
	if _etat != Etat.TIMING:
		return
	_etat = Etat.ANIM
	var p := absf(_barre.curseur)
	var zone := 2
	if p <= ZONE_VERTE:
		zone = 0
	elif p <= ZONE_JAUNE:
		zone = 1
	_cotons -= 1
	_maj_hud()
	await _anim_tampon(zone)


func poser() -> void:
	if _etat != Etat.CHOIX:
		return
	_etat = Etat.ANIM
	_maj_hud()
	await _tour_eldrion_pose(_nb_pieces)


# --------------------------------------------------------------- déroulé du jeu

func _anim_tampon(zone: int) -> void:
	var v := _verre_e
	var cote := 1.0 if v.position.x < 640.0 else -1.0
	var surface_y := v.position.y - (HAUT_VERRE - 14.0) * clampf(float(_niv_e), 0.0, 100.0) / 100.0
	_coton_sprite.visible = true
	_coton_sprite.modulate = Color.WHITE
	_coton_sprite.position = Vector2(v.position.x + cote * 90.0, v.position.y - HAUT_VERRE - 70.0)
	var tw := create_tween()
	tw.tween_property(_coton_sprite, "position", Vector2(v.position.x, surface_y - 14.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_inside_tree():
		return
	var vers_haut := Vector2(v.position.x + cote * 40.0, v.position.y - HAUT_VERRE - 60.0)
	if zone == 2:
		Sfx.jouer("rate")
		_msg("Raté ! Le coton goutte : +4", Color("FF8A8A"))
		_niv_e += 4
		_tween_niveau(v, _niv_e, 0.4)
		v.onde = 1.0
		create_tween().tween_property(v, "onde", 0.0, 0.8)
		_flotte("+4", v.position + Vector2(0, -HAUT_VERRE + 90), Color("FF8A8A"))
		var tw2 := create_tween()
		tw2.tween_property(_coton_sprite, "position", vers_haut, 0.4)
		_gouttes_coton(_coton_sprite.position, v.position.x)
		await tw2.finished
	else:
		var delta := 20 if zone == 0 else 10
		_niv_e = maxi(0, _niv_e - delta)
		_tween_niveau(v, _niv_e, 0.6)
		if zone == 0:
			_etoiles += 1
			Sfx.jouer("cristal")
			_msg("Parfait ! Niveau -20", Color("8FE0B0"))
			_flotte("-20", v.position + Vector2(0, -HAUT_VERRE + 90), Color("8FE0B0"))
			_etoile_flotte(v.position + Vector2(0, -HAUT_VERRE - 20))
		else:
			Sfx.jouer("tintement")
			_msg("Bien. Niveau -10", OR)
			_flotte("-10", v.position + Vector2(0, -HAUT_VERRE + 90), OR)
		var tw3 := create_tween()
		tw3.tween_property(_coton_sprite, "modulate", Color(0.6, 0.8, 1.3), 0.3)
		tw3.tween_property(_coton_sprite, "position", vers_haut, 0.4)
		await tw3.finished
	if not is_inside_tree():
		return
	var tw4 := create_tween()
	tw4.tween_property(_coton_sprite, "modulate:a", 0.0, 0.2)
	await tw4.finished
	_coton_sprite.visible = false
	_barre.visible = false
	if _niv_e > NIVEAU_MAX:
		await _defaite("Le coton a goutté de trop : ton verre déborde !")
		return
	_etat = Etat.CHOIX
	_maj_hud()


func _tour_eldrion_pose(n: int) -> void:
	var v := _verre_e
	_eldrion.saluer()
	for i in n:
		_niv_e += VALEUR_PIECE
		await _lancer_piece(v, _niv_e if n == 1 else v.niveau + VALEUR_PIECE)
		if not is_inside_tree():
			return
	if n > 1:
		_niv_e = maxi(_niv_e, 108)
		_tween_niveau(v, _niv_e, 0.3)
		await _defaite("Une seule pièce par tour ! Ton verre truqué déborde.")
		return
	if _niv_e > NIVEAU_MAX:
		await _defaite("Ton verre déborde !")
		return
	await _tour_ozmaros()


func _tour_ozmaros() -> void:
	_msg("Ozmaros pose 5 pièces d'un coup. Il triche !", Color("FF9A7A"))
	_ozmaros.saluer()
	await get_tree().create_timer(0.7).timeout
	for i in PIECES_OZMAROS:
		_niv_o += VALEUR_PIECE
		await _lancer_piece(_verre_o, _niv_o, 0.18, false)
		if not is_inside_tree():
			return
	if _niv_o > NIVEAU_MAX:
		await _victoire()
		return
	await get_tree().create_timer(0.4).timeout
	await _echanger()
	_manche += 1
	_nouveau_tour()


## Pièce qui tombe dans `v`, onde sur l'eau, niveau qui monte vers `cible`.
func _lancer_piece(v: VerreVue, cible: float, attente := 0.5, son_fort := true) -> void:
	var s := Sprite2D.new()
	s.texture = TEX_PIECE
	s.scale = Vector2(4, 4)
	s.modulate = Color(1.5, 1.3, 0.8)
	s.z_index = 5
	var surface_y := v.position.y - (HAUT_VERRE - 14.0) * clampf(v.niveau, 0.0, 100.0) / 100.0
	s.position = Vector2(v.position.x + randf_range(-18, 18), v.position.y - HAUT_VERRE - 150.0)
	add_child(s)
	Sfx.jouer("lancer", -12.0, randf_range(0.9, 1.2))
	var tw := create_tween()
	tw.tween_property(s, "position:y", minf(surface_y, v.position.y - HAUT_VERRE + 30.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_inside_tree():
		return
	Sfx.jouer("piece", -6.0 if son_fort else -9.0, randf_range(0.95, 1.15))
	v.onde = 1.0
	create_tween().tween_property(v, "onde", 0.0, 0.8)
	_tween_niveau(v, cible, 0.35)
	var tw2 := create_tween()
	tw2.tween_property(s, "position:y", s.position.y + 40.0, 0.2)
	tw2.parallel().tween_property(s, "modulate:a", 0.0, 0.2)
	tw2.tween_callback(s.queue_free)
	await get_tree().create_timer(attente).timeout


func _echanger() -> void:
	Sfx.jouer("verre", -6.0)
	_msg("Les verres changent de place...", CREME)
	var a := _verre_e.position
	var b := _verre_o.position
	var tw := create_tween()
	tw.tween_method(
		func(t: float) -> void:
			_verre_e.position = a.lerp(b, t) + Vector2(0, -90.0 * sin(PI * t))
			_verre_o.position = b.lerp(a, t) + Vector2(0, -20.0 * sin(PI * t)),
		0.0, 1.0, 0.9
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _deborder(v: VerreVue) -> void:
	Sfx.jouer("clapotis")
	Sfx.jouer("eclaboussure", -6.0)
	v.debord = true
	var tw := create_tween()
	tw.tween_property(v, "coule", 1.0, 1.0)
	tw.parallel().tween_property(v, "flaque", 1.0, 2.0)
	var pos0 := v.position
	var tws := create_tween()
	for i in 6:
		tws.tween_property(v, "position", pos0 + Vector2(randf_range(-5, 5), 0), 0.05)
	tws.tween_property(v, "position", pos0, 0.05)
	await get_tree().create_timer(1.4).timeout


func _victoire() -> void:
	_etat = Etat.FIN
	_maj_hud()
	_msg("Le verre d'Ozmaros déborde le premier !", Color("8FE0B0"))
	_eldrion.saluer()
	_secouer(_ozmaros)  # il ne supporte pas de perdre
	await _deborder(_verre_o)
	if is_inside_tree():
		terminer(true, _etoiles)


func _defaite(texte: String) -> void:
	_etat = Etat.FIN
	_maj_hud()
	_msg(texte, Color("FF8A8A"))
	_ozmaros.saluer()
	await _deborder(_verre_e)
	if is_inside_tree():
		terminer(false, 0)


## Colère contenue : petits tremblements sur place.
func _secouer(p: PersonnageSprite, amplitude := 7.0) -> void:
	var x0 := p.position.x
	var tw := create_tween()
	for i in 8:
		var sens := 1.0 if i % 2 == 0 else -1.0
		tw.tween_property(p, "position:x", x0 + sens * amplitude * (1.0 - i / 8.0), 0.05)
	tw.tween_property(p, "position:x", x0, 0.05)


# ---------------------------------------------------------------------- utilitaires

func _tween_niveau(v: VerreVue, cible: float, duree: float) -> void:
	create_tween().tween_property(v, "niveau", float(cible), duree)


func _msg(texte: String, couleur: Color) -> void:
	_lbl_msg.text = texte
	_lbl_msg.add_theme_color_override("font_color", couleur)
	_lbl_msg.modulate.a = 0.0
	create_tween().tween_property(_lbl_msg, "modulate:a", 1.0, 0.2)


func _flotte(texte: String, pos: Vector2, couleur: Color) -> void:
	var l := _lbl(texte, pos - Vector2(100, 0), 40, couleur, 200, true, true)
	l.z_index = 8
	var tw := create_tween()
	tw.tween_property(l, "position:y", pos.y - 50.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func _etoile_flotte(pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = TEX_ETOILE
	s.scale = Vector2(4, 4)
	s.modulate = Color(1.8, 1.5, 0.7)
	s.position = pos
	s.z_index = 8
	add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "position", Vector2(48 + (_etoiles - 1) * 44, 100), 0.7).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(s, "rotation", TAU, 0.7)
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.tween_callback(s.queue_free)


func _gouttes_coton(depuis: Vector2, x_verre: float) -> void:
	for i in 4:
		var g := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 8:
			pts.append(Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0)) * 4.0)
		g.polygon = pts
		g.color = Color(0.5, 0.78, 1.0)
		g.position = depuis + Vector2(randf_range(-14, 14), 10)
		g.z_index = 7
		add_child(g)
		var tw := create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(g, "position:y", g.position.y + 90.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(g.queue_free)


func _maj_hud() -> void:
	_lbl_manche.text = "Manche %d / %d" % [mini(_manche, MANCHES), MANCHES]
	for i in _icones_coton.size():
		_icones_coton[i].modulate = Color.WHITE if i < _cotons else Color(0.3, 0.3, 0.3, 0.35)
	match _etat:
		Etat.CHOIX:
			_lbl_pieces.visible = true
			if _nb_pieces == 1:
				_lbl_pieces.text = "Pièces à poser : 1"
				_lbl_pieces.add_theme_color_override("font_color", CREME)
			else:
				_lbl_pieces.text = "Pièces à poser : %d   (à tes risques !)" % _nb_pieces
				_lbl_pieces.add_theme_color_override("font_color", Color("FF9A7A"))
			_lbl_aide.text = "Espace : tamponner   •   Haut / Bas : pièces   •   Entrée : poser la pièce   •   Une seule pièce par tour !"
		Etat.TIMING:
			_lbl_pieces.visible = false
			_lbl_aide.text = "Espace : arrête le curseur dans le vert !"
		_:
			_lbl_pieces.visible = false
			_lbl_aide.text = ""
