extends Node
## État global du jeu (autoload « GameState »).
## Mémoire de la partie : drapeaux, objets, cristaux d'âme, résultats des portes.
## Définit aussi les touches du jeu (voir _creer_actions).

signal drapeau_pose(nom: String)
signal objet_ajoute(nom: String)
signal cristaux_changes(total: int)
signal stock_change

const CRISTAUX_DEPART := 30
const MAX_CONSOMMABLES := 3
const PRIX := {"bonbon": 15, "chocolat": 20, "loupe": 15}

## Drapeaux : petites informations vrai/faux (ex. "vu_salle").
var drapeaux: Dictionary = {}
## Objets de quête collectés (ex. « Coton hydrophile »).
var inventaire: Array[String] = []
## Résultats des minijeux : nom -> { "reussi": bool, "score": int, "tentatives": int }
var minijeux: Dictionary = {}

## Cristaux d'âme (monnaie de la boutique).
var cristaux := CRISTAUX_DEPART
## Consommables : bonbon (porte 3, touche X), loupe (porte 1, touche X).
var stock := {"bonbon": 0, "loupe": 0}
## Le chocolat est permanent : vitesse +25 %.
var a_chocolat := false
## Étoiles ramassées au total (seconde fin).
var etoiles_total := 0
## Vrai pendant qu'une interface (boutique, choix final) est ouverte : le joueur ne bouge pas.
var ui_ouverte := false
## Récompense du dernier minijeu, pour l'écran de fin de minijeu.
var derniere_recompense := 0

## Repère (Marker2D) où le joueur apparaît dans la prochaine scène.
var point_arrivee := ""
## Scène à rejoindre à la fin d'un minijeu.
var lieu_retour := ""
## Nom du minijeu en cours (fixé par le lieu avant le lancement).
var minijeu_en_cours := ""


func _ready() -> void:
	_creer_actions()


# --- Drapeaux ---------------------------------------------------------------

func poser_drapeau(nom: String, valeur: bool = true) -> void:
	drapeaux[nom] = valeur
	drapeau_pose.emit(nom)


func a_drapeau(nom: String) -> bool:
	return drapeaux.get(nom, false)


# --- Objets de quête ----------------------------------------------------------

func ajouter_objet(nom: String) -> void:
	if nom in inventaire:
		return
	inventaire.append(nom)
	objet_ajoute.emit(nom)


func a_objet(nom: String) -> bool:
	return nom in inventaire


func retirer_objet(nom: String) -> void:
	inventaire.erase(nom)
	objet_ajoute.emit(nom)


# --- Cristaux et boutique -----------------------------------------------------

func ajouter_cristaux(n: int) -> void:
	cristaux = maxi(0, cristaux + n)
	cristaux_changes.emit(cristaux)


## Achète un article de la boutique. Retourne "ok", "pauvre" ou "plein".
func acheter(article: String) -> String:
	var prix: int = PRIX[article]
	if article == "chocolat":
		if a_chocolat:
			return "plein"
	elif stock[article] >= MAX_CONSOMMABLES:
		return "plein"
	if cristaux < prix:
		return "pauvre"
	ajouter_cristaux(-prix)
	if article == "chocolat":
		a_chocolat = true
	else:
		stock[article] += 1
	stock_change.emit()
	return "ok"


## Consomme un objet (bonbon, loupe). Retourne vrai s'il y en avait un.
func utiliser(article: String) -> bool:
	if stock.get(article, 0) <= 0:
		return false
	stock[article] -= 1
	stock_change.emit()
	return true


func multiplicateur_vitesse() -> float:
	return 1.25 if a_chocolat else 1.0


# --- Minijeux ---------------------------------------------------------------

## Appelée par un minijeu à sa fin. Pose aussi le drapeau
## "minijeu_<nom>_reussi" quand le défi est réussi.
## `etoiles` : nombre d'étoiles ramassées (5 cristaux chacune).
func enregistrer_minijeu(nom: String, reussi: bool, etoiles: int) -> void:
	var ancien: Dictionary = minijeux.get(nom, {"reussi": false, "score": 0, "tentatives": 0})
	var deja_reussi: bool = ancien["reussi"]
	minijeux[nom] = {
		"reussi": reussi or deja_reussi,
		"score": maxi(int(ancien["score"]), etoiles),
		"tentatives": int(ancien["tentatives"]) + 1,
	}
	if reussi:
		derniere_recompense = 20 + 5 * etoiles
		etoiles_total += etoiles
		poser_drapeau(drapeau_minijeu(nom))
	else:
		derniere_recompense = 5
	ajouter_cristaux(derniere_recompense)


func minijeu_tente(nom: String) -> bool:
	return minijeux.has(nom)


func minijeu_reussi(nom: String) -> bool:
	if not minijeux.has(nom):
		return false
	return minijeux[nom]["reussi"]


func drapeau_minijeu(nom: String) -> String:
	return "minijeu_" + nom + "_reussi"


# --- Divers -----------------------------------------------------------------

func reinitialiser() -> void:
	drapeaux.clear()
	inventaire.clear()
	minijeux.clear()
	cristaux = CRISTAUX_DEPART
	stock = {"bonbon": 0, "loupe": 0}
	a_chocolat = false
	etoiles_total = 0
	derniere_recompense = 0
	ui_ouverte = false
	point_arrivee = ""
	lieu_retour = ""
	minijeu_en_cours = ""
	cristaux_changes.emit(cristaux)
	stock_change.emit()


## Définit les touches par code : flèches, ZQSD/WASD (position physique des
## touches, donc valable en AZERTY et en QWERTY), E / Espace / Entrée, X.
func _creer_actions() -> void:
	var touches := {
		"haut": [KEY_UP, KEY_W],
		"bas": [KEY_DOWN, KEY_S],
		"gauche": [KEY_LEFT, KEY_A],
		"droite": [KEY_RIGHT, KEY_D],
		"interagir": [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],
		"objet": [KEY_X],
	}
	for action in touches:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in touches[action]:
			var evenement := InputEventKey.new()
			evenement.physical_keycode = code as Key
			InputMap.action_add_event(action, evenement)
