class_name Joueur
extends CharacterBody2D
## Eldrion, contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
## Le chocolat (boutique) augmente définitivement la vitesse de 25 %.

@export var vitesse := 240.0
@export var perso := "eldrion"

var sprite: PersonnageSprite
var _ombre: Sprite2D
var _poussiere: CPUParticles2D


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
	_poussiere.amount = 8
	_poussiere.lifetime = 0.45
	_poussiere.local_coords = false
	_poussiere.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_poussiere.emission_sphere_radius = 6.0
	_poussiere.direction = Vector2(0, -1)
	_poussiere.spread = 75.0
	_poussiere.gravity = Vector2(0, -18)
	_poussiere.initial_velocity_min = 8.0
	_poussiere.initial_velocity_max = 22.0
	_poussiere.scale_amount_min = 2.0
	_poussiere.scale_amount_max = 4.0
	_poussiere.color = Color(0.95, 0.9, 0.85, 0.32)
	_poussiere.emitting = false
	add_child(_poussiere)
	sprite = PersonnageSprite.new()
	sprite.charger(perso)
	add_child(sprite)


func _physics_process(delta: float) -> void:
	if Dialogue.actif or Transition.occupe or GameState.ui_ouverte:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas") * vitesse * GameState.multiplicateur_vitesse()
	move_and_slide()
	_poussiere.emitting = velocity.length() > 5.0
	sprite.animer(velocity, delta)


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe or GameState.ui_ouverte:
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
			sprite.regarder_vers(global_position, meilleure.global_position)
			meilleure.interagir()


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)
