class_name Joueur
extends CharacterBody2D
## Eldrion, contrôlé par le joueur (vue de dessus).
##
## Déplacement : flèches ou ZQSD, avec inertie (accélération et freinage doux).
## Course éclair : Maj (esquive rapide avec traînée lumineuse).
## Interaction : E, Espace ou Entrée.
## Le chocolat (boutique) augmente définitivement la vitesse de 25 %.
##
## Détails de « feeling » : le personnage penche dans le sens de la marche, s'écrase
## légèrement à l'arrêt, soulève de la poussière, produit des bruits de pas et laisse
## des images rémanentes pendant la course éclair.

@export var vitesse := 240.0
@export var perso := "eldrion"

const ACCELERATION := 1700.0
const FREINAGE := 2300.0
const VITESSE_ECLAIR := 3.1          # multiplicateur pendant la course éclair
const DUREE_ECLAIR := 0.17
const RECHARGE_ECLAIR := 0.75
const PAS_SON := 0.27                # secondes entre deux bruits de pas

var sprite: PersonnageSprite
var _ombre: Sprite2D
var _poussiere: CPUParticles2D
var _eclair := 0.0                   # temps restant de la course éclair
var _recharge := 0.0
var _dir_eclair := Vector2.DOWN
var _dir_regard := Vector2.DOWN
var _image := 0.0                    # minuteur des images rémanentes
var _pas := 0.0
var _etait_en_marche := false
var _tasse := 0.0                    # écrasement à l'arrêt / à l'arrivée


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_creer_visuel()
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _creer_visuel() -> void:
	_ombre = Sprite2D.new()
	_ombre.texture = Ombre.texture()
	_ombre.position = Vector2(0, 2)
	_ombre.scale = Vector2(4, 4)
	add_child(_ombre)
	_poussiere = CPUParticles2D.new()
	_poussiere.position = Vector2(0, -2)
	_poussiere.z_index = -1
	_poussiere.amount = 10
	_poussiere.lifetime = 0.5
	_poussiere.local_coords = false
	_poussiere.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_poussiere.emission_sphere_radius = 6.0
	_poussiere.direction = Vector2(0, -1)
	_poussiere.spread = 75.0
	_poussiere.gravity = Vector2(0, -18)
	_poussiere.initial_velocity_min = 8.0
	_poussiere.initial_velocity_max = 22.0
	_poussiere.scale_amount_min = 2.0
	_poussiere.scale_amount_max = 4.5
	_poussiere.color = Color(0.95, 0.9, 0.85, 0.32)
	_poussiere.emitting = false
	add_child(_poussiere)
	sprite = PersonnageSprite.new()
	sprite.charger(perso)
	add_child(sprite)


func _bloque() -> bool:
	return Dialogue.actif or Transition.occupe or GameState.ui_ouverte


func _physics_process(delta: float) -> void:
	_recharge = maxf(0.0, _recharge - delta)
	var entree := Vector2.ZERO
	if not _bloque():
		entree = Input.get_vector("gauche", "droite", "haut", "bas")
		if entree != Vector2.ZERO:
			_dir_regard = entree.normalized()
		if Input.is_action_just_pressed("course") and _recharge <= 0.0 and _eclair <= 0.0:
			_lancer_eclair(entree if entree != Vector2.ZERO else _dir_regard)

	var vmax := vitesse * GameState.multiplicateur_vitesse()
	if _eclair > 0.0:
		_eclair -= delta
		velocity = _dir_eclair * vmax * VITESSE_ECLAIR
		_image -= delta
		if _image <= 0.0:
			_image = 0.028
			_laisser_image()
	else:
		var voulue := entree * vmax
		# Inertie : accélération douce, freinage plus ferme (jamais de glissade infinie).
		var taux := ACCELERATION if voulue != Vector2.ZERO else FREINAGE
		# Demi-tour : on freine plus vite pour que le changement de direction reste net.
		if voulue != Vector2.ZERO and velocity.dot(voulue) < 0.0:
			taux *= 1.6
		velocity = velocity.move_toward(voulue, taux * delta)
	if _bloque():
		velocity = velocity.move_toward(Vector2.ZERO, FREINAGE * 1.5 * delta)

	move_and_slide()
	var vitesse_reelle := get_real_velocity().length()
	var marche := vitesse_reelle > 12.0
	_poussiere.emitting = vitesse_reelle > 60.0
	sprite.animer(velocity if marche else Vector2.ZERO, delta)

	# Inclinaison dans le sens de la marche (vers l'avant, plus nette en course éclair).
	var penche := clampf(velocity.x / (vmax * 1.6), -1.0, 1.0) * (0.11 if _eclair > 0.0 else 0.05)
	sprite.inclinaison = lerpf(sprite.inclinaison, penche, minf(1.0, delta * 14.0))

	# Écrasement à l'arrêt (petit « poc » d'inertie).
	if _etait_en_marche and not marche:
		_tasse = 1.0
	_etait_en_marche = marche
	_tasse = maxf(0.0, _tasse - delta * 5.0)
	var t := sin(_tasse * PI)

	sprite.ecrasement = t
	_ombre.scale = Vector2(4.0, 4.0) * (1.0 + 0.12 * t)

	# Pas.
	if marche and _eclair <= 0.0:
		_pas -= delta * clampf(vitesse_reelle / vmax, 0.5, 1.4)
		if _pas <= 0.0:
			_pas = PAS_SON
			Sfx.jouer("clic", -26.0, randf_range(0.55, 0.8))
	else:
		_pas = minf(_pas, 0.08)


func _lancer_eclair(dir: Vector2) -> void:
	_dir_eclair = dir.normalized()
	_eclair = DUREE_ECLAIR
	_recharge = RECHARGE_ECLAIR
	_image = 0.0
	Sfx.jouer("lancer", -14.0, 1.4)
	_tasse = 0.0
	_poussiere.amount = 22
	_poussiere.restart()


## Image rémanente : copie translucide du sprite qui s'efface derrière le joueur.
func _laisser_image() -> void:
	if sprite.texture == null:
		return
	var f := Sprite2D.new()
	f.texture = sprite.texture
	f.hframes = sprite.hframes
	f.vframes = sprite.vframes
	f.frame = sprite.frame
	f.centered = sprite.centered
	f.offset = sprite.offset
	f.scale = sprite.scale
	f.rotation = sprite.rotation
	f.top_level = true
	f.global_position = global_position
	f.z_index = 0
	f.modulate = Color(0.75, 0.9, 1.9, 0.55)  # >1 : rayonne avec le glow
	get_parent().add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "modulate:a", 0.0, 0.28)
	tw.tween_callback(f.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if _bloque():
		return
	if event.is_action_pressed("interagir"):
		var zone: Area2D = $ZoneInteraction
		var meilleure: Area2D = null
		var dist_min := INF
		for cible in zone.get_overlapping_areas():
			if cible.has_method("interagir") and cible.visible:
				var d := global_position.distance_to(cible.global_position)
				if d < dist_min:
					dist_min = d
					meilleure = cible
		if meilleure != null:
			get_viewport().set_input_as_handled()
			velocity = Vector2.ZERO
			sprite.regarder_vers(global_position, meilleure.global_position)
			meilleure.interagir()


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)
