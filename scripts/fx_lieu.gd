class_name FxLieu
extends Node2D
## Effets d'ambiance animés d'un lieu : tout ce qui bouge dans le décor en dehors des
## personnages. Créé par Lieu._creer_fx() selon la propriété `fx` du lieu.
##
##   "limbes"  : tourbillon du vide, débris flottants, rayons, déchirures de réalité,
##               poussière d'or, tremblements et glitchs (la salle blanche en plein chaos)
##   "taverne" : flammes qui vacillent, fumée, poussière dans les rayons des lanternes
##   "salon"   : scintillements d'or, balayage lumineux, brume des lustres
##   "couloir" : brume violette du ravin, braises du gouffre, torches qui crépitent
##   "neige"   : le trottoir du bar (lampadaires qui vacillent, brume de froid)
##
## Les images viennent de assets/art/*.svg (vectoriel) : aucun dessin n'est calculé ici,
## ce script ne fait que les animer.

const TEX_VORTEX: Texture2D = preload("res://assets/art/limbes_vortex.svg")
const TEX_DEBRIS: Array[Texture2D] = [
	preload("res://assets/art/debris_dalle.svg"),
	preload("res://assets/art/debris_colonne.svg"),
	preload("res://assets/art/debris_horloge.svg"),
	preload("res://assets/art/debris_eclat.svg"),
	preload("res://assets/art/debris_cadre.svg"),
]

var mode := ""
var lieu: Lieu

var _t := 0.0
var _vortex: Array[Sprite2D] = []
var _debris: Array[Dictionary] = []
var _rayons: Array[Polygon2D] = []
var _lampes: Array[Dictionary] = []     # {noeud, base}
var _brumes: Array[Dictionary] = []
var _prochaine_dechirure := 3.0
var _prochain_tremblement := 14.0
var _prochain_glitch := 5.0
var _film: ShaderMaterial


func demarrer(p_lieu: Lieu, p_mode: String, film: ShaderMaterial) -> void:
	lieu = p_lieu
	mode = p_mode
	_film = film
	for l in lieu.lumieres_noeuds:
		_lampes.append({"noeud": l, "base": l.energy, "phase": randf() * TAU})
	match mode:
		"limbes":
			_construire_limbes()
		"taverne":
			_construire_brume(Color(1.0, 0.78, 0.45, 0.10), 7, Rect2(0, 120, 1280, 480))
			_construire_poussiere(Color(1.6, 1.25, 0.7, 0.55), 26)
			_film.set_shader_parameter("grain", 0.07)
			_film.set_shader_parameter("onde", 0.0006)
		"salon":
			_construire_brume(Color(0.55, 1.0, 0.8, 0.07), 6, Rect2(0, 180, 1280, 500))
			_construire_poussiere(Color(1.7, 1.45, 0.7, 0.6), 34)
			_construire_balayage()
		"couloir":
			_construire_brume(Color(0.75, 0.35, 1.0, 0.20), 9, Rect2(0, 520, 1280, 200))
			_construire_braises_gouffre()
			_film.set_shader_parameter("onde", 0.0012)
			_film.set_shader_parameter("grain", 0.07)
		"neige":
			_construire_brume(Color(0.7, 0.8, 1.0, 0.10), 6, Rect2(0, 300, 1280, 360))
			_film.set_shader_parameter("grain", 0.06)


func _process(delta: float) -> void:
	_t += delta
	_animer_lampes()
	_animer_brumes(delta)
	if mode == "limbes":
		_animer_limbes(delta)
	elif mode == "salon":
		_animer_balayage()


# --- Outils communs ----------------------------------------------------------------------

func _sprite(tex: Texture2D, pos: Vector2, z: int, echelle := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.scale = Vector2(echelle, echelle)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	return s


func _additif(n: CanvasItem) -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	n.material = m


func _animer_lampes() -> void:
	# Vacillement des flammes : bruit rapide + respiration lente, jamais le même deux fois.
	for l in _lampes:
		var n: PointLight2D = l["noeud"]
		var f := 1.0 + 0.10 * sin(_t * 9.0 + l["phase"]) + 0.07 * sin(_t * 23.0 + l["phase"] * 2.0) \
				+ 0.04 * sin(_t * 1.3 + l["phase"])
		n.energy = float(l["base"]) * (f if mode != "limbes" else 1.0 + 0.2 * sin(_t * 0.9 + l["phase"]))


func _construire_brume(couleur: Color, nombre: int, zone: Rect2) -> void:
	for i in nombre:
		var s := _sprite(Lieu._texture_lumiere(), zone.position + Vector2(randf() * zone.size.x, randf() * zone.size.y), 40, randf_range(2.4, 4.8))
		s.modulate = couleur
		s.scale.y *= 0.5
		_brumes.append({"s": s, "v": Vector2(randf_range(8.0, 22.0) * (1.0 if randf() > 0.5 else -1.0), randf_range(-3.0, 3.0)), "zone": zone, "ph": randf() * TAU})


func _animer_brumes(delta: float) -> void:
	for b in _brumes:
		var s: Sprite2D = b["s"]
		s.position += b["v"] * delta
		var z: Rect2 = b["zone"]
		var marge := 500.0
		if s.position.x > z.end.x + marge:
			s.position.x = z.position.x - marge
		elif s.position.x < z.position.x - marge:
			s.position.x = z.end.x + marge
		s.modulate.a = float(s.get_meta("a", s.modulate.a))
		if not s.has_meta("a"):
			s.set_meta("a", s.modulate.a)
		s.modulate.a = float(s.get_meta("a")) * (0.65 + 0.35 * sin(_t * 0.4 + b["ph"]))


func _construire_poussiere(couleur: Color, nombre: int) -> void:
	var p := CPUParticles2D.new()
	p.z_index = 45
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 330)
	p.position = Vector2(640, 380)
	p.amount = nombre
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.direction = Vector2(0.2, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -2)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.2
	p.color = couleur
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0))
	courbe.add_point(Vector2(0.25, 1))
	courbe.add_point(Vector2(0.75, 1))
	courbe.add_point(Vector2(1, 0))
	p.scale_amount_curve = courbe
	add_child(p)


func _construire_braises_gouffre() -> void:
	var p := CPUParticles2D.new()
	p.z_index = -60
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 40)
	p.position = Vector2(640, 660)
	p.amount = 44
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.direction = Vector2(0.1, -1)
	p.spread = 25.0
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 22.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = Color(1.6, 0.6, 1.8, 0.8)
	add_child(p)


# --- Salon : balayage de lumière ---------------------------------------------------------

var _balayage: Polygon2D


func _construire_balayage() -> void:
	_balayage = Polygon2D.new()
	_balayage.polygon = PackedVector2Array([Vector2(-60, 0), Vector2(60, 0), Vector2(220, 520), Vector2(-220, 520)])
	_balayage.vertex_colors = PackedColorArray([Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.9, 0.55, 0.0)])
	_balayage.color = Color(1, 0.92, 0.6, 0.10)
	_balayage.position = Vector2(300, 190)
	_balayage.z_index = 30
	_additif(_balayage)
	add_child(_balayage)


func _animer_balayage() -> void:
	if _balayage:
		_balayage.position.x = 640.0 + sin(_t * 0.28) * 520.0
		_balayage.rotation = sin(_t * 0.28 + 1.0) * 0.22
		_balayage.color.a = 0.05 + 0.04 * sin(_t * 0.9)


# --- Limbes : le chaos -------------------------------------------------------------------

func _construire_limbes() -> void:
	# Tourbillon du vide, derrière tout (deux couches qui tournent en sens inverse).
	var v1 := _sprite(TEX_VORTEX, Vector2(640, 280), -220, 0.95)
	var v2 := _sprite(TEX_VORTEX, Vector2(640, 280), -219, 0.62)
	v2.modulate = Color(1, 1, 1, 0.55)
	_additif(v2)
	_vortex = [v1, v2]

	# Débris flottants, à l'arrière-plan : visibles dans les trous du mur et sous l'île.
	var arriere := [
		[0, Vector2(70, 650), 0.9, 0.35, 14.0],
		[1, Vector2(1215, 610), 0.8, -0.25, 12.0],
		[2, Vector2(352, 96), 0.55, 0.5, 10.0],
		[3, Vector2(930, 90), 0.9, -0.4, 14.0],
		[4, Vector2(62, 95), 0.6, 0.3, 9.0],
		[0, Vector2(560, 706), 0.7, -0.5, 10.0],
		[3, Vector2(1225, 100), 0.6, 0.6, 8.0],
		[1, Vector2(870, 712), 0.55, 0.45, 9.0],
		[0, Vector2(300, 716), 0.5, -0.3, 9.0],
		[2, Vector2(18, 540), 0.5, 0.2, 7.0],
	]
	for d in arriere:
		_ajouter_debris(d[0], d[1], d[2], d[3], d[4], -160, 1.0)

	# Débris au premier plan (flous et sombres : profondeur de champ), aux coins uniquement.
	var avant := [
		[0, Vector2(40, 706), 1.7, 0.18, 16.0],
		[1, Vector2(1262, 690), 1.5, -0.2, 14.0],
		[3, Vector2(1180, 40), 1.4, 0.3, 10.0],
		[4, Vector2(640, 760), 1.3, 0.1, 10.0],
	]
	for d in avant:
		_ajouter_debris(d[0], d[1], d[2], d[3], d[4], 85, 0.55)

	# Rayons de lumière qui tombent de l'oculus.
	for i in 5:
		var rayon := Polygon2D.new()
		var largeur := randf_range(26.0, 60.0)
		rayon.polygon = PackedVector2Array([Vector2(-largeur * 0.3, 0), Vector2(largeur * 0.3, 0), Vector2(largeur * 2.4, 560), Vector2(-largeur * 2.4, 560)])
		rayon.vertex_colors = PackedColorArray([Color(1, 0.95, 0.7, 0.55), Color(1, 0.95, 0.7, 0.55), Color(1, 0.95, 0.7, 0.0), Color(1, 0.95, 0.7, 0.0)])
		rayon.position = Vector2(640, 110)
		rayon.rotation = lerpf(-0.9, 0.9, float(i) / 4.0)
		rayon.z_index = -90
		rayon.set_meta("base", rayon.rotation)
		rayon.set_meta("ph", randf() * TAU)
		_additif(rayon)
		add_child(rayon)
		_rayons.append(rayon)

	# Poussière d'or qui remonte vers l'oculus.
	var p := CPUParticles2D.new()
	p.z_index = 60
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 20)
	p.position = Vector2(640, 735)
	p.amount = 70
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.direction = Vector2(0, -1)
	p.spread = 24.0
	p.gravity = Vector2(0, -4)
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 75.0
	p.scale_amount_min = 1.6
	p.scale_amount_max = 4.0
	p.color = Color(2.0, 1.7, 0.8, 0.8)
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	add_child(p)

	# Cendres bleutées qui tombent des trous du mur.
	var c := CPUParticles2D.new()
	c.z_index = 60
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(640, 10)
	c.position = Vector2(640, -8)
	c.amount = 36
	c.lifetime = 10.0
	c.preprocess = 10.0
	c.direction = Vector2(-0.3, 1)
	c.spread = 20.0
	c.gravity = Vector2.ZERO
	c.initial_velocity_min = 14.0
	c.initial_velocity_max = 40.0
	c.scale_amount_min = 1.5
	c.scale_amount_max = 3.0
	c.color = Color(0.7, 0.8, 1.6, 0.55)
	add_child(c)

	_film.set_shader_parameter("onde", 0.0007)
	_film.set_shader_parameter("grain", 0.04)
	_film.set_shader_parameter("aberration", 0.0022)


func _ajouter_debris(i: int, pos: Vector2, echelle: float, rot: float, amp: float, z: int, alpha: float) -> void:
	var s := _sprite(TEX_DEBRIS[i % TEX_DEBRIS.size()], pos, z, echelle)
	s.modulate = Color(1, 1, 1, alpha) if z < 0 else Color(0.55, 0.55, 0.75, alpha)
	s.rotation = randf() * TAU
	_debris.append({"s": s, "base": pos, "rot": rot, "amp": amp, "per": randf_range(3.5, 7.0), "ph": randf() * TAU, "ech": echelle})


func _animer_limbes(delta: float) -> void:
	_vortex[0].rotation += delta * 0.035
	_vortex[1].rotation -= delta * 0.06
	for d in _debris:
		var s: Sprite2D = d["s"]
		s.rotation += float(d["rot"]) * delta * 0.5
		s.position = d["base"] + Vector2(
			sin(_t / float(d["per"]) * TAU + float(d["ph"])) * float(d["amp"]) * 0.7,
			cos(_t / float(d["per"]) * TAU * 0.8 + float(d["ph"])) * float(d["amp"]))
	for r in _rayons:
		r.rotation = float(r.get_meta("base")) + sin(_t * 0.25 + float(r.get_meta("ph"))) * 0.12
		r.color.a = 0.0
		var a := 0.26 * (0.55 + 0.45 * sin(_t * 0.7 + float(r.get_meta("ph")) * 2.0))
		r.vertex_colors = PackedColorArray([Color(1, 0.95, 0.7, a), Color(1, 0.95, 0.7, a), Color(1, 0.95, 0.7, 0.0), Color(1, 0.95, 0.7, 0.0)])

	_prochaine_dechirure -= delta
	if _prochaine_dechirure <= 0.0:
		_prochaine_dechirure = randf_range(2.5, 6.0)
		_dechirure()
	_prochain_glitch -= delta
	if _prochain_glitch <= 0.0:
		_prochain_glitch = randf_range(4.0, 9.0)
		_impulsion_glitch()
	_prochain_tremblement -= delta
	if _prochain_tremblement <= 0.0:
		_prochain_tremblement = randf_range(18.0, 32.0)
		_tremblement()


## Une fissure de lumière traverse brièvement l'écran : la réalité se déchire.
func _dechirure() -> void:
	var ligne := Line2D.new()
	var x := randf_range(80.0, 1200.0)
	var y := randf_range(230.0, 640.0)
	var angle := randf_range(-0.6, 0.6) + (PI / 2.0 if randf() > 0.5 else 0.0)
	var pts := PackedVector2Array()
	var pos := Vector2(x, y)
	for i in 9:
		pts.append(pos)
		pos += Vector2.from_angle(angle + randf_range(-0.7, 0.7)) * randf_range(26.0, 60.0)
	ligne.points = pts
	ligne.width = 3.0
	ligne.default_color = Color(2.2, 1.8, 0.9, 1.0)   # >1 : rayonne avec le glow
	ligne.joint_mode = Line2D.LINE_JOINT_SHARP
	ligne.z_index = 70
	var c := Curve.new()
	c.add_point(Vector2(0, 0.1))
	c.add_point(Vector2(0.5, 1.0))
	c.add_point(Vector2(1, 0.1))
	ligne.width_curve = c
	add_child(ligne)
	Sfx.jouer("cristal", -22.0, randf_range(1.4, 2.0))
	var tw := ligne.create_tween()
	tw.tween_property(ligne, "width", 9.0, 0.09)
	tw.tween_property(ligne, "modulate:a", 0.0, randf_range(0.25, 0.5))
	tw.tween_callback(ligne.queue_free)


func _impulsion_glitch() -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _film.set_shader_parameter("glitch", v), 0.0, 1.0, 0.06)
	tw.tween_interval(0.12)
	tw.tween_method(func(v: float) -> void: _film.set_shader_parameter("glitch", v), 1.0, 0.0, 0.16)


func _tremblement() -> void:
	Sfx.jouer("grave", -12.0, 0.55)
	lieu.trembler(7.0, 0.7)
	_impulsion_glitch()
