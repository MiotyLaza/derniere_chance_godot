class_name PersonnageSprite
extends Sprite2D
## Sprite de personnage animé : feuille normalisée de 3 colonnes (repos, pas A,
## pas B) x 4 lignes (bas, gauche, droite, haut), cases de 80x112, échelle 1.
## Les feuilles sont produites par tools/prepare_personnages.py.
## Les pieds sont placés sur l'origine du nœud (offset vers le haut).
##
## Animations « vivantes » :
##   - respiration au repos (le corps s'écrase et s'étire doucement) ;
##   - léger balancement et flottement pour les personnages aériens ;
##   - ailes : battement par shader pour Aeliora (ses ailes sont dans sa
##     feuille), ailes de chauve-souris ajoutées pour Vyrelle et Sylmara ;
##   - petit saut de salut (`saluer`) quand on leur parle ;
##   - marche en 4 temps avec rebond du corps.
## `actif = false` fige l'animation (ex. chute d'Eldrion dans le ravin).

const LIGNES := {"bas": 0, "gauche": 1, "droite": 2, "haut": 3}
const HAUTEUR_CASE := 112.0
const CYCLE_PAS := [1, 0, 2, 0]
const DUREE_PAS := 0.14
const AILES_DEMON: Texture2D = preload("res://assets/sprites/ailes_demon.png")
const LARGEUR_AILE := 56.0
const HAUTEUR_AILE := 64.0
const RACINE_AILE_DROITE := 8.0
const RACINE_AILE_GAUCHE := 47.0
const RACINE_AILE_Y := 38.0
const EPAULE_X := 11.0
const EPAULE_Y := -72.0

## Profils : période de respiration (s), amplitude, flottement (px),
## ailes ("demon" ou ""), teinte des ailes, balancement (rad).
const PROFILS := {
	"aeliora": {"periode": 3.2, "souffle": 0.035, "flotte": 4.0, "ailes": "ange"},
	"vyrelle": {"periode": 2.4, "souffle": 0.040, "flotte": 0.0, "ailes": "demon", "teinte": Color(0.88, 0.20, 0.26), "balance": 0.025},
	"sylmara": {"periode": 3.0, "souffle": 0.035, "flotte": 3.0, "ailes": "demon", "teinte": Color(0.62, 0.26, 0.74), "balance": 0.015},
	"ozmaros": {"periode": 4.2, "souffle": 0.030, "flotte": 0.0, "balance": 0.010},
	"eldrion": {"periode": 2.3, "souffle": 0.035, "flotte": 0.0},
	"elowen": {"periode": 2.8, "souffle": 0.035, "flotte": 0.0, "balance": 0.020},
	"mere": {"periode": 2.8, "souffle": 0.030, "flotte": 0.0},
	"pere": {"periode": 2.8, "souffle": 0.030, "flotte": 0.0},
}

const SHADER_AILES := """
shader_type canvas_item;
uniform float battement = 0.0;
varying vec4 teinte;
const vec2 CADRE = vec2(80.0, 112.0);
const vec2 GRILLE = vec2(3.0, 4.0);
const float BORD_G = 24.0;
const float BORD_D = 56.0;
const float HAUT = 18.0;
const float BAS = 64.0;

void vertex() {
	teinte = COLOR;
}

void fragment() {
	vec2 pos = UV * GRILLE;
	vec2 cellule = clamp(floor(pos), vec2(0.0), GRILLE - vec2(1.0));
	vec2 local = clamp(pos - cellule, vec2(0.0), vec2(0.9999)) * CADRE;
	vec2 src = local;
	bool aile = local.y >= HAUT && local.y <= BAS && (local.x < BORD_G || local.x > BORD_D);
	if (aile) {
		bool gauche = local.x < BORD_G;
		vec2 pivot = vec2(gauche ? BORD_G - 1.0 : BORD_D + 1.0, 43.0);
		float a = battement * (gauche ? 1.0 : -1.0);
		vec2 d = local - pivot;
		src = pivot + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	}
	vec2 uv = (cellule + clamp(src / CADRE, vec2(0.0001), vec2(0.9999))) / GRILLE;
	vec4 c = texture(TEXTURE, uv);
	if (aile) {
		// L'aile passe derrière le corps et ne sort pas de sa zone.
		if ((src.x > BORD_G - 1.0 && src.x < BORD_D + 1.0) || src.y < HAUT || src.y > BAS) {
			c = vec4(0.0);
		}
	}
	COLOR = c * teinte;
}
"""

## Vrai tant que l'animation procédurale est active.
var actif := true
var direction := "bas"
## Inclinaison supplémentaire (radians) : le joueur penche dans le sens de la course.
var inclinaison := 0.0
## Écrasement ponctuel (0 à 1) : le corps s'aplatit puis reprend sa forme.
var ecrasement := 0.0

var _profil: Dictionary = {}
var _temps := 0.0
var _phase := 0.0
var _marche := false
var _colonne := 0
var _phase_pas := 0.0
var _salut := 0.0
var _ailes_phase := 0.0
var _ailes: Array[Sprite2D] = []
var _type_ailes := ""
var _teinte_ailes := Color.WHITE
var _mat_ailes: ShaderMaterial
var _echelle_base := Vector2.ONE
var _configure := false


func _init() -> void:
	hframes = 3
	vframes = 4
	scale = Vector2(1, 1)
	centered = true
	offset = Vector2(0, -HAUTEUR_CASE / 2.0)  # pieds à l'origine du parent
	_phase = randf() * TAU


func charger(nom: String) -> void:
	texture = load("res://assets/sprites/perso_%s.png" % nom)
	_profil = PROFILS.get(nom, {})
	_configure = false
	if is_inside_tree():
		_configurer()
	_maj_frame(0)


func _ready() -> void:
	_echelle_base = scale
	_configurer()


func _configurer() -> void:
	if _configure:
		return
	_configure = true
	_type_ailes = str(_profil.get("ailes", ""))
	_teinte_ailes = _profil.get("teinte", Color.WHITE)
	if _type_ailes == "ange" and _mat_ailes == null:
		var shader := Shader.new()
		shader.code = SHADER_AILES
		_mat_ailes = ShaderMaterial.new()
		_mat_ailes.shader = shader
		material = _mat_ailes
	elif _type_ailes == "demon" and _ailes.is_empty():
		for cote in 2:
			var a := Sprite2D.new()
			a.texture = AILES_DEMON
			a.hframes = 8
			a.vframes = 1
			a.centered = true
			a.self_modulate = _teinte_ailes
			a.show_behind_parent = true
			a.z_index = -1
			if cote == 0:
				a.position = Vector2(-EPAULE_X, EPAULE_Y)
				a.offset = Vector2(LARGEUR_AILE / 2.0 - RACINE_AILE_GAUCHE, HAUTEUR_AILE / 2.0 - RACINE_AILE_Y)
			else:
				a.position = Vector2(EPAULE_X, EPAULE_Y)
				a.offset = Vector2(LARGEUR_AILE / 2.0 - RACINE_AILE_DROITE, HAUTEUR_AILE / 2.0 - RACINE_AILE_Y)
			add_child(a)
			_ailes.append(a)
	_maj_position_ailes(0.0)


func regarder(dir: String) -> void:
	if LIGNES.has(dir):
		direction = dir
		_maj_frame(0 if not _marche else _colonne)
		if _type_ailes == "demon":
			_maj_position_ailes(0.0)


## Oriente vers un point.
func regarder_vers(depuis: Vector2, cible: Vector2) -> void:
	var v := cible - depuis
	if absf(v.x) > absf(v.y):
		regarder("droite" if v.x > 0 else "gauche")
	else:
		regarder("bas" if v.y > 0 else "haut")


## Marche : direction selon la vitesse, cycle de pas et rebond.
func animer(velocite: Vector2, delta: float) -> void:
	if velocite.length() > 5.0:
		if absf(velocite.x) > absf(velocite.y):
			direction = "droite" if velocite.x > 0 else "gauche"
		else:
			direction = "bas" if velocite.y > 0 else "haut"
		_marche = true
		_phase_pas += delta * clampf(velocite.length() / 240.0, 0.8, 1.3)
		_colonne = CYCLE_PAS[int(_phase_pas / DUREE_PAS) % CYCLE_PAS.size()]
		_maj_frame(_colonne)
	elif _marche:
		_marche = false
		_colonne = 0
		_maj_frame(0)


## Petit saut de salut (parler, gagner, lancer...).
func saluer() -> void:
	_salut = 1.0


func _process(delta: float) -> void:
	if not actif:
		return
	_temps += delta
	if _salut > 0.0:
		_salut = maxf(0.0, _salut - delta / 0.45)
	var periode: float = maxf(0.5, float(_profil.get("periode", 2.6)))
	var souffle: float = float(_profil.get("souffle", 0.032))
	var flotte: float = float(_profil.get("flotte", 0.0))
	var balance: float = float(_profil.get("balance", 0.0))
	var onde := sin((_temps / periode) * TAU + _phase)
	var rythme := 1.5 if (_marche or _salut > 0.0) else 1.0

	# Respiration : s'écrase (large et bas) puis s'étire (fin et haut).
	var b := -onde * souffle * (0.35 if _marche else 1.0)
	var sx := 1.0 - b * 0.7
	var sy := 1.0 + b
	var dy := flotte * onde * 0.6
	# Rebond des pas.
	if _marche and _colonne != 0:
		dy -= 2.0
	# Balancement très léger autour des pieds.
	rotation = balance * sin((_temps / (periode * 1.7)) * TAU + _phase) + inclinaison
	# Saut de salut : contraction puis extension.
	if _salut > 0.0:
		var hop := sin((1.0 - _salut) * PI)
		dy -= 7.0 * hop
		sy *= 1.0 + 0.07 * hop
		sx *= 1.0 - 0.035 * hop
	sx *= 1.0 + 0.07 * ecrasement
	sy *= 1.0 - 0.09 * ecrasement
	scale = _echelle_base * Vector2(sx, sy)
	offset = Vector2(0, -HAUTEUR_CASE / 2.0 + dy)

	# Ailes.
	if _type_ailes == "ange" and _mat_ailes != null:
		_ailes_phase += delta * 7.0 * rythme
		_mat_ailes.set_shader_parameter("battement", sin(_ailes_phase) * 0.40)
	elif not _ailes.is_empty():
		_ailes_phase += delta * 10.0 * rythme
		var image := int(_ailes_phase) % 4
		_ailes[0].frame = 4 + image
		_ailes[1].frame = image
		_maj_position_ailes(dy)


func _maj_position_ailes(dy: float) -> void:
	if _ailes.is_empty():
		return
	var haut := direction == "haut"
	var y := EPAULE_Y + dy - (4.0 if haut else 0.0)
	_ailes[0].position.y = y
	_ailes[1].position.y = y
	for a in _ailes:
		a.z_index = 0 if haut else -1
		a.show_behind_parent = not haut


func _maj_frame(colonne: int) -> void:
	frame = LIGNES[direction] * 3 + colonne
