class_name Interactif
extends Area2D
## Objet avec lequel le joueur interagit en appuyant sur E.
## Le signal « active » permet de brancher n'importe quelle action
## (la boutique, le coton à ramasser...).
## Une bulle « E » apparaît au-dessus quand le joueur est à portée.

signal active

@export var libelle := ""
## Image affichée (facultative) à l'échelle `echelle`.
@export var icone: Texture2D
@export var echelle := 4.0
@export var rayon := 36.0
@export var decalage_invite := Vector2(0, -90)

## Vrai quand le joueur est à portée (mis à jour par le joueur).
var proche := false
var _bulle: StyleBoxFlat


func _ready() -> void:
	_creer_forme()
	_bulle = StyleBoxFlat.new()
	_bulle.bg_color = Color("1B1F3B")
	_bulle.border_color = Color("F5C842")
	_bulle.set_border_width_all(3)
	_bulle.set_corner_radius_all(8)
	if icone != null:
		var s := Sprite2D.new()
		s.texture = icone
		s.scale = Vector2(echelle, echelle)
		if echelle <= 1.5:
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # image vectorielle : filtrage doux
		s.position = Vector2(0, -icone.get_height() * echelle / 2.0)
		add_child(s)
	set_process(false)


func _creer_forme() -> void:
	if get_node_or_null("Forme") != null:
		return
	var f := CollisionShape2D.new()
	f.name = "Forme"
	var c := CircleShape2D.new()
	c.radius = rayon
	f.shape = c
	add_child(f)


func interagir() -> void:
	active.emit()


func set_proche(valeur: bool) -> void:
	proche = valeur
	set_process(valeur)
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_dessiner_invite()


func _dessiner_invite() -> void:
	if not proche:
		return
	var haut := sin(Time.get_ticks_msec() / 220.0) * 3.0
	var c := decalage_invite + Vector2(0, haut)
	draw_style_box(_bulle, Rect2(c - Vector2(18, 18), Vector2(36, 36)))
	draw_string(ThemeDB.fallback_font, c + Vector2(-18, 8), "E", HORIZONTAL_ALIGNMENT_CENTER, 36, 24, Color("F5C842"))
	if libelle != "":
		draw_string(ThemeDB.fallback_font, c + Vector2(-80, -26), libelle, HORIZONTAL_ALIGNMENT_CENTER, 160, 20, Color.WHITE)
