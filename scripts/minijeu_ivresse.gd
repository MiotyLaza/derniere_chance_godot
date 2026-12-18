extends Minijeu
## Minijeu 1 « Tournée d'ambre » (porte 1, Vyrelle).
## Lancer une balle dans les verres pour faire boire Vyrelle avant qu'elle ne
## te fasse boire. Les degrés des verres sont cachés (seule la loupe les révèle).

enum Phase { CONSIGNE, VISER, VOL, FIN }

const TOURS_MAX := 8
const DEGRES := [5, 10, 15, 20, 25, 30]
const NB_VERRES := 6
const X0 := 380.0
const ECART := 104.0
const Y_BASE := 432.0
# Positions des pieds (les sprites sont ancrés aux pieds).
const POS_ELDRION := Vector2(150, 456)
const POS_VYRELLE := Vector2(1130, 456)
const MAIN_ELDRION := Vector2(212, 394)
const MAIN_VYRELLE := Vector2(1068, 394)

## Précision : d = écart au centre (0..1). Vert si d < ZONE_VERTE, orange ensuite.
const ZONE_VERTE := 0.30
const ZONE_ORANGE := 0.25
const CHANCE_VYRELLE := 0.55
const VITESSE_CURSEUR := 1.15
const DELAI_VISER_MAX := 9.0

const BARRE := Rect2(440, 590, 400, 34)
const BOIS_SOMBRE := Color("2A1A14")
const BOIS := Color("5B3A22")
const BOIS_CLAIR := Color("8A5A32")
const AMBRE := Color("E0902B")
const ROUGE := Color("C8412F")
const VERT := Color("6BBF59")

var tex_verre: Texture2D = preload("res://assets/sprites/verre.png")
var tex_balle: Texture2D = preload("res://assets/sprites/balle.png")
var tex_etoile: Texture2D = preload("res://assets/sprites/etoile.png")
var tex_loupe: Texture2D = preload("res://assets/sprites/loupe.png")

var phase := Phase.CONSIGNE
var tour := 0
var choix := 2
var curseur := 0.5
var _sens := 1.0
var degres: Array = [5, 10, 15, 20, 25, 30]
var jauges := [0.0, 0.0]  # 0 = Eldrion, 1 = Vyrelle
var _aff := [0.0, 0.0]
var _flash := [0.0, 0.0]
var verre_etoile := 0
var etoiles := 0
var loupe_active := false
var _verre_fort := 0
var _temps := 0.0
var _t_viser := 0.0
var _t_consigne := 0.0
var _message := ""
var _t_message := 0.0
var _loupes := 0

var _dessous: Node2D
var _dessus: Node2D
var _verres: Array[Sprite2D] = []
var _etoile: Sprite2D
var _perso_e: PersonnageSprite
var _perso_v: PersonnageSprite
var _balle: Sprite2D


func _ready() -> void:
	couleur_porte = Color("E0902B")
	Sfx.musique("musique_porte1")
	randomize()
	_dessous = Node2D.new()
	add_child(_dessous)
	_dessous.draw.connect(_dessiner_dessous)
	for i in NB_VERRES:
		var s := Sprite2D.new()
		s.texture = tex_verre
		s.scale = Vector2(4, 4)
		s.position = Vector2(_x_verre(i), Y_BASE - 36)
		add_child(s)
		_verres.append(s)
	_etoile = Sprite2D.new()
	_etoile.texture = tex_etoile
	_etoile.scale = Vector2(4, 4)
	_etoile.modulate = Color(1.6, 1.4, 0.8)
	add_child(_etoile)
	_perso_e = _creer_perso("eldrion", POS_ELDRION, "droite")
	_perso_v = _creer_perso("vyrelle", POS_VYRELLE, "gauche")
	_dessus = Node2D.new()
	add_child(_dessus)
	_dessus.draw.connect(_dessiner_dessus)
	_balle = Sprite2D.new()
	_balle.texture = tex_balle
	_balle.scale = Vector2(4, 4)
	_balle.visible = false
	add_child(_balle)
	_loupes = int(GameState.stock.get("loupe", 0))
	GameState.stock_change.connect(_sur_stock)
	_melanger()
	_placer_etoile()


func _exit_tree() -> void:
	if GameState.stock_change.is_connected(_sur_stock):
		GameState.stock_change.disconnect(_sur_stock)


func _sur_stock() -> void:
	_loupes = int(GameState.stock.get("loupe", 0))


func _creer_perso(nom: String, pos: Vector2, regard: String) -> PersonnageSprite:
	var s := PersonnageSprite.new()
	s.charger(nom)
	s.regarder(regard)
	s.position = pos
	add_child(s)
	return s


func _x_verre(i: int) -> float:
	return X0 + i * ECART


# ---------------------------------------------------------------- logique

func _melanger() -> void:
	degres = DEGRES.duplicate()
	degres.shuffle()
	_verre_fort = degres.find(30)
	verre_etoile = randi() % NB_VERRES


## 0 = verte, 1 = orange, 2 = rouge pour une position de curseur t (0..1).
func zone_de(t: float) -> int:
	var d := absf(t - 0.5) * 2.0
	if d < ZONE_VERTE:
		return 0
	if d < ZONE_VERTE + ZONE_ORANGE:
		return 1
	return 2


## Verre réellement touché (-1 = raté) pour un tir visant `cible` avec le curseur t.
func verre_touche(cible: int, t: float) -> int:
	match zone_de(t):
		0:
			return cible
		1:
			var v := cible - 1 if t < 0.5 else cible + 1
			if v < 0 or v >= NB_VERRES:
				v = cible + 1 if v < 0 else cible - 1
			return v
	return -1


func _commencer_tour() -> void:
	tour += 1
	_melanger()
	_placer_etoile()
	loupe_active = false
	curseur = randf()
	_sens = 1.0 if randf() < 0.5 else -1.0
	_t_viser = 0.0
	phase = Phase.VISER
	if tour == 1:
		_dire("Aeliora : « Cherche le verre le plus fort, et vise-le. »", 7.0)
	else:
		_dire("", 0.0)


func _placer_etoile() -> void:
	_etoile.position = Vector2(_x_verre(verre_etoile), 304)


func _dire(texte: String, duree: float) -> void:
	_message = texte
	_t_message = duree


# ---------------------------------------------------------------- entrées

func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.CONSIGNE:
		if (event is InputEventKey and event.pressed and not event.echo) \
				or (event is InputEventJoypadButton and event.pressed) \
				or (event is InputEventMouseButton and event.pressed) or event.is_action_pressed("interagir"):
			_demarrer()
		return
	if phase != Phase.VISER:
		return
	if event.is_action_pressed("gauche", true):
		_viser(choix - 1)
	elif event.is_action_pressed("droite", true):
		_viser(choix + 1)
	elif event.is_action_pressed("interagir"):
		lancer()
	elif event.is_action_pressed("objet"):
		utiliser_loupe()


func _viser(i: int) -> void:
	i = clampi(i, 0, NB_VERRES - 1)
	if i != choix:
		choix = i
		Sfx.jouer("clic", -10.0)


func _demarrer() -> void:
	if phase != Phase.CONSIGNE:
		return
	Sfx.jouer("menu_clic")
	_commencer_tour()


func utiliser_loupe() -> void:
	if loupe_active or phase != Phase.VISER:
		return
	if GameState.utiliser("loupe"):
		loupe_active = true
		Sfx.jouer("cristal")
		_dire("La loupe révèle le verre le plus fort.", 2.5)
	else:
		Sfx.jouer("rate", -10.0)
		_dire("Tu n'as pas de loupe.", 2.0)


# ---------------------------------------------------------------- boucle

func _process(delta: float) -> void:
	_temps += delta
	if phase == Phase.CONSIGNE:
		_t_consigne += delta
		if _t_consigne > 7.0 or Input.is_action_just_pressed("interagir"):
			_demarrer()
	elif phase == Phase.VISER:
		curseur += _sens * VITESSE_CURSEUR * delta
		if curseur >= 1.0:
			curseur = 1.0 - (curseur - 1.0)
			_sens = -1.0
		elif curseur <= 0.0:
			curseur = -curseur
			_sens = 1.0
		_t_viser += delta
		if _t_viser > DELAI_VISER_MAX:
			lancer()
	if _t_message > 0.0:
		_t_message -= delta
		if _t_message <= 0.0:
			_message = ""
	for i in 2:
		_flash[i] = maxf(0.0, _flash[i] - delta * 2.5)
	for i in NB_VERRES:
		var s := _verres[i]
		var cible_y := Y_BASE - 36 - (8.0 if (i == choix and phase == Phase.VISER) else 0.0)
		s.position.y = lerpf(s.position.y, cible_y, minf(1.0, delta * 18.0))
		var halo := loupe_active and i == _verre_fort
		s.modulate = Color(1.5, 1.3, 0.85) if halo else Color.WHITE
	_etoile.position.y = 304 + sin(_temps * 3.0) * 5.0
	_etoile.rotation = sin(_temps * 2.0) * 0.12
	_dessous.queue_redraw()
	_dessus.queue_redraw()
	queue_redraw()


# ---------------------------------------------------------------- tirs

func lancer(t_force := -1.0) -> void:
	if phase != Phase.VISER:
		return
	phase = Phase.VOL
	var t := curseur if t_force < 0.0 else t_force
	var cible := choix
	var touche := verre_touche(cible, t)
	Sfx.jouer("lancer")
	_saut(_perso_e)
	await _vol_balle(MAIN_ELDRION, cible, touche)
	if touche >= 0:
		var gain: int = degres[touche]
		_ajouter_jauge(1, gain, touche)
		_perso_e.saluer()
		if touche == verre_etoile:
			etoiles += 1
			_etoile_gagnee()
		elif zone_de(t) == 1:
			_texte_flottant("Verre voisin !", Vector2(_x_verre(touche), 330), Color("F4F1EA"))
	else:
		_texte_flottant("Raté !", Vector2(_x_verre(cible), 330), Color("FF8A8A"))
	await get_tree().create_timer(0.8).timeout
	if jauges[1] >= 100.0:
		_finir(true)
		return
	await _tour_vyrelle()


func _tour_vyrelle() -> void:
	_dire("Tour de Vyrelle…", 2.0)
	await get_tree().create_timer(0.6).timeout
	var cible := randi() % NB_VERRES
	var touche := cible if randf() < CHANCE_VYRELLE else -1
	Sfx.jouer("lancer", -6.0, 0.85)
	_saut(_perso_v)
	await _vol_balle(MAIN_VYRELLE, cible, touche)
	if touche >= 0:
		_ajouter_jauge(0, degres[touche], touche)
		_perso_v.saluer()
	else:
		_texte_flottant("Raté !", Vector2(_x_verre(cible), 330), Color("F4F1EA"))
	await get_tree().create_timer(0.8).timeout
	if jauges[0] >= 100.0:
		_finir(false)
		return
	if tour >= TOURS_MAX:
		_finir(jauges[0] <= jauges[1])
		return
	_commencer_tour()


func _finir(victoire: bool) -> void:
	phase = Phase.FIN
	_dire("Vyrelle s'effondre sur la table !" if victoire else "Tu as trop bu…", 5.0)
	if victoire:
		_perso_e.saluer()
		_tomber(_perso_v, 1.15)
	else:
		_tomber(_perso_e, -1.15)
	terminer(victoire, etoiles)


## Le perdant bascule sur le côté.
func _tomber(p: PersonnageSprite, angle: float) -> void:
	p.actif = false
	var tw := create_tween()
	tw.tween_property(p, "rotation", angle, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "position:y", p.position.y + 10.0, 0.5)


func _ajouter_jauge(qui: int, gain: int, verre: int) -> void:
	jauges[qui] = minf(100.0, jauges[qui] + gain)
	_flash[qui] = 1.0
	var tw := create_tween()
	tw.tween_method(func(v: float): _aff[qui] = v, _aff[qui], jauges[qui], 0.5)
	var col := Color("FFD27A") if qui == 1 else Color("FF8A8A")
	_texte_flottant("+%d %%" % gain, Vector2(_x_verre(verre), 320), col)
	Sfx.jouer("tintement", -8.0)


func _etoile_gagnee() -> void:
	Sfx.jouer("notification", -8.0)
	_texte_flottant("Étoile !", _etoile.position + Vector2(0, -50), Color(1.6, 1.4, 0.8))
	var tw := create_tween()
	tw.tween_property(_etoile, "scale", Vector2(7, 7), 0.15)
	tw.tween_property(_etoile, "scale", Vector2(4, 4), 0.2)


func _saut(s: PersonnageSprite) -> void:
	var y0 := s.position.y
	var tw := create_tween()
	tw.tween_property(s, "position:y", y0 - 14, 0.1)
	tw.tween_property(s, "position:y", y0, 0.15)


## Anime la balle de `depart` vers le verre `touche` (ou ratée près de `cible`).
func _vol_balle(depart: Vector2, cible: int, touche: int) -> void:
	_balle.visible = true
	_balle.modulate = Color.WHITE
	_balle.position = depart
	var arrivee: Vector2
	if touche >= 0:
		arrivee = Vector2(_x_verre(touche), Y_BASE - 66)
	else:
		arrivee = Vector2(_x_verre(cible) + randf_range(-30, 30), 500)
	var duree := 0.55 + absf(arrivee.x - depart.x) / 1500.0
	var haut := 130.0
	var tw := create_tween()
	tw.tween_method(func(u: float):
		_balle.position = depart.lerp(arrivee, u) + Vector2(0, -4.0 * haut * u * (1.0 - u))
		_balle.rotation = u * 10.0, 0.0, 1.0, duree)
	await tw.finished
	if touche >= 0:
		_balle.visible = false
		Sfx.jouer("verre")
		_eclaboussure(arrivee)
		var s := _verres[touche]
		var tw2 := create_tween()
		tw2.tween_property(s, "rotation", 0.12, 0.06)
		tw2.tween_property(s, "rotation", -0.1, 0.08)
		tw2.tween_property(s, "rotation", 0.0, 0.08)
	else:
		Sfx.jouer("rate")
		var tw3 := create_tween()
		tw3.tween_property(_balle, "position", arrivee + Vector2(randf_range(-20, 20), 120), 0.4)
		tw3.parallel().tween_property(_balle, "modulate:a", 0.0, 0.4)
		await tw3.finished
		_balle.visible = false


func _eclaboussure(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = 22
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.direction = Vector2(0, -1)
	p.spread = 65.0
	p.gravity = Vector2(0, 700)
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 280.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color(1.6, 1.0, 0.35)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _texte_flottant(texte: String, pos: Vector2, couleur: Color) -> void:
	var l := creer_label(texte, pos, 34, couleur)
	l.add_theme_font_override("font", police_titre)
	l.add_theme_color_override("font_outline_color", NUIT)
	l.add_theme_constant_override("outline_size", 8)
	l.size = Vector2(200, 50)
	l.position = pos - Vector2(100, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 5
	var tw := create_tween()
	tw.tween_property(l, "position:y", pos.y - 50, 1.1)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- dessin

func _texte(cv: CanvasItem, police: Font, txt: String, pos: Vector2, taille: int,
		couleur: Color, largeur := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, contour := true) -> void:
	if contour:
		cv.draw_string_outline(police, pos, txt, align, largeur, taille, 6, NUIT)
	cv.draw_string(police, pos, txt, align, largeur, taille, couleur)


func _draw() -> void:
	# Mur sombre en bois
	draw_rect(Rect2(0, 0, 1280, 720), BOIS_SOMBRE)
	for i in 20:
		var x := i * 64.0
		draw_rect(Rect2(x, 0, 64, 480), BOIS_SOMBRE.lightened(0.04 if i % 2 == 0 else 0.0))
		draw_rect(Rect2(x, 0, 4, 480), BOIS_SOMBRE.darkened(0.35))
	# Étagère de bouteilles
	for k in 2:
		var ox := 90.0 + k * 840.0
		draw_rect(Rect2(ox, 215, 270, 12), BOIS)
		draw_rect(Rect2(ox, 227, 270, 4), BOIS.darkened(0.4))
		for b in 6:
			var bx := ox + 16 + b * 42.0
			var h := 44.0 + (b * 7) % 18
			var c := Color("7A3B1E") if b % 2 == 0 else Color("3E5B3A")
			draw_rect(Rect2(bx, 215 - h, 20, h), c)
			draw_rect(Rect2(bx + 6, 215 - h - 14, 8, 14), c.darkened(0.2))
			draw_rect(Rect2(bx + 3, 215 - h + 6, 4, h - 12), c.lightened(0.3))
	# Lampes suspendues et halos chauds
	for lx in [330.0, 640.0, 950.0]:
		draw_circle(Vector2(lx, 100), 110, Color(0.88, 0.56, 0.17, 0.07))
		draw_circle(Vector2(lx, 100), 70, Color(0.88, 0.56, 0.17, 0.09))
	# Sol
	draw_rect(Rect2(0, 470, 1280, 250), Color("3A2316"))
	for i in 12:
		draw_rect(Rect2(0, 470 + i * 24.0, 1280, 3), Color("2A1A14"))
	draw_rect(Rect2(0, 466, 1280, 6), NUIT)
	# Table : plateau, tranche, façade, pieds
	draw_rect(Rect2(296, 416, 688, 26), BOIS_CLAIR)
	draw_rect(Rect2(296, 416, 688, 5), BOIS_CLAIR.lightened(0.25))
	draw_rect(Rect2(296, 442, 688, 12), BOIS.darkened(0.2))
	draw_rect(Rect2(312, 454, 656, 84), BOIS)
	for i in 5:
		draw_rect(Rect2(312 + (i + 1) * 109.0, 454, 3, 84), BOIS.darkened(0.3))
	draw_rect(Rect2(312, 454, 656, 4), BOIS.darkened(0.45))
	draw_rect(Rect2(328, 538, 28, 60), BOIS.darkened(0.3))
	draw_rect(Rect2(924, 538, 28, 60), BOIS.darkened(0.3))
	draw_rect(Rect2(296, 416, 688, 38), NUIT, false, 3.0)
	# Reflets sous les verres sélectionnés
	if phase == Phase.VISER:
		var cx := _x_verre(choix)
		draw_rect(Rect2(cx - 34, 424, 68, 8), Color(0.96, 0.78, 0.26, 0.55))


func _dessiner_dessous() -> void:
	var cv := _dessous
	if loupe_active:
		var c := Vector2(_x_verre(_verre_fort), Y_BASE - 36)
		var pulse := 0.8 + 0.2 * sin(_temps * 6.0)
		cv.draw_circle(c, 62 * pulse, Color(1.5, 1.2, 0.5, 0.22))
		cv.draw_circle(c, 48 * pulse, Color(1.6, 1.3, 0.6, 0.30))
		cv.draw_arc(c, 54, 0, TAU, 40, Color(1.6, 1.35, 0.6), 4.0)


func _dessiner_jauge(cv: CanvasItem, qui: int, nom: String, x: float, couleur_nom: Color) -> void:
	var y := 62.0
	var w := 420.0
	var dec: Vector2 = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(_flash[qui]) * 5.0
	var o: Vector2 = Vector2(x, y) + dec
	_texte(cv, police_titre, nom, o + Vector2(0, -10), 26, couleur_nom)
	_texte(cv, police_texte, "%d %%" % int(round(_aff[qui])), o + Vector2(w - 90, -10), 24,
		Color("F4F1EA"), 90, HORIZONTAL_ALIGNMENT_RIGHT)
	cv.draw_rect(Rect2(o - Vector2(4, 4), Vector2(w + 8, 36)), NUIT)
	cv.draw_rect(Rect2(o, Vector2(w, 28)), Color("0F1127"))
	var f: float = clampf(_aff[qui] / 100.0, 0.0, 1.0)
	var col := AMBRE.lerp(ROUGE, clampf((_aff[qui] - 60.0) / 40.0, 0.0, 1.0))
	cv.draw_rect(Rect2(o, Vector2(w * f, 28)), col)
	cv.draw_rect(Rect2(o, Vector2(w * f, 8)), col.lightened(0.3))
	for k in range(1, 4):
		cv.draw_rect(Rect2(o + Vector2(w * k / 4.0 - 1, 0), Vector2(2, 28)), Color(0, 0, 0, 0.35))
	if _flash[qui] > 0.0:
		cv.draw_rect(Rect2(o, Vector2(w * f, 28)), Color(1, 1, 1, _flash[qui] * 0.6))


func _dessiner_dessus() -> void:
	var cv := _dessus
	_dessiner_jauge(cv, 0, "ELDRION", 40, Color("F4F1EA"))
	_dessiner_jauge(cv, 1, "VYRELLE", 820, Color("FFC070"))
	# Compteur de tours
	_texte(cv, police_titre, "Tour %d / %d" % [maxi(tour, 1), TOURS_MAX], Vector2(440, 40), 24,
		Color(OR), 400, HORIZONTAL_ALIGNMENT_CENTER)
	var etoiles_txt := "Étoiles : %d" % etoiles
	_texte(cv, police_texte, etoiles_txt, Vector2(440, 76), 22, Color("F4F1EA"), 400, HORIZONTAL_ALIGNMENT_CENTER)
	# Flèche de sélection
	if phase == Phase.VISER:
		var cx := _x_verre(choix)
		var b := sin(_temps * 8.0) * 4.0
		var pts := PackedVector2Array([Vector2(cx - 14, 340 + b), Vector2(cx + 14, 340 + b), Vector2(cx, 362 + b)])
		cv.draw_colored_polygon(pts, Color(1.5, 1.25, 0.5))
		cv.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), NUIT, 3.0)
	# Barre de précision
	var actif := phase == Phase.VISER
	var al := 1.0 if actif else 0.45
	var r := BARRE
	cv.draw_rect(Rect2(r.position - Vector2(5, 5), r.size + Vector2(10, 10)), Color(NUIT, al))
	var wv := r.size.x * ZONE_VERTE * 0.5
	var wo := r.size.x * ZONE_ORANGE * 0.5
	var mid := r.position.x + r.size.x * 0.5
	cv.draw_rect(r, Color(ROUGE, al))
	cv.draw_rect(Rect2(mid - wv - wo, r.position.y, (wv + wo) * 2.0, r.size.y), Color(AMBRE, al))
	cv.draw_rect(Rect2(mid - wv, r.position.y, wv * 2.0, r.size.y), Color(VERT, al))
	cv.draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), Color(1, 1, 1, 0.18 * al))
	var cx2 := r.position.x + curseur * r.size.x
	if actif or phase == Phase.VOL:
		cv.draw_rect(Rect2(cx2 - 6, r.position.y - 10, 12, r.size.y + 20), NUIT)
		cv.draw_rect(Rect2(cx2 - 3, r.position.y - 8, 6, r.size.y + 16), Color(1.4, 1.35, 1.2))
	_texte(cv, police_texte, "Précision", Vector2(r.position.x, r.position.y - 14), 18, Color("F4F1EA"), -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	_texte(cv, police_texte, "←→ viser   Espace lancer   X loupe", Vector2(r.end.x - 360, r.position.y - 14), 18,
		Color("F4F1EA"), 360, HORIZONTAL_ALIGNMENT_RIGHT)
	# Loupes possédées
	cv.draw_texture_rect(tex_loupe, Rect2(60, 580, 56, 56), false, Color(1.4, 1.3, 0.9) if _loupes > 0 else Color(0.5, 0.5, 0.5))
	_texte(cv, police_texte, "X  ×%d" % _loupes, Vector2(126, 620), 28, Color("F4F1EA"))
	# Bandeau de message (Aeliora, annonces)
	if _message != "":
		cv.draw_rect(Rect2(230, 644, 820, 56), NUIT)
		cv.draw_rect(Rect2(234, 648, 812, 48), Color("F4F1EA"))
		_texte(cv, police_texte, _message, Vector2(234, 681), 24, NUIT, 812, HORIZONTAL_ALIGNMENT_CENTER, false)
	# Écran-consigne
	if phase == Phase.CONSIGNE:
		cv.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.03, 0.03, 0.82))
		cv.draw_rect(Rect2(250, 170, 780, 380), NUIT)
		cv.draw_rect(Rect2(258, 178, 764, 364), Color("F4F1EA"))
		cv.draw_rect(Rect2(266, 186, 748, 348), Color("2A1A14"), false, 3.0)
		_texte(cv, police_titre, "Tournée d'ambre", Vector2(250, 250), 48, AMBRE, 780, HORIZONTAL_ALIGNMENT_CENTER, false)
		var lignes := ["Fais boire Vyrelle avant qu'elle ne te fasse boire !",
			"Vise avec ← →, lance avec Espace, X = loupe.",
			"Chaque verre cache son degré : seule la loupe le révèle.",
			"Une étoile brille au-dessus d'un verre : touche-le pour un bonus."]
		for i in lignes.size():
			_texte(cv, police_texte, lignes[i], Vector2(250, 320 + i * 42.0), 24, NUIT, 780, HORIZONTAL_ALIGNMENT_CENTER, false)
		if int(_temps * 2.0) % 2 == 0:
			_texte(cv, police_texte, "Appuie sur une touche", Vector2(250, 510), 22, Color("8A5A32"), 780, HORIZONTAL_ALIGNMENT_CENTER, false)
