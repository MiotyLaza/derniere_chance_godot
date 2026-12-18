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

## Choix à conséquences : identifiant -> texte résumé (affiché dans le bilan de fin).
var choix: Dictionary = {}
## Confiance d'Aeliora : monte quand Eldrion est honnête, baisse quand il triche.
var confiance := 0
## Cristaux misés auprès d'Ozmaros (rendus x3 en cas de victoire, perdus sinon).
var mise := 0
## Supplément de prix de la loupe si Aeliora a surpris Eldrion en train de la voler.
var surcout_loupe := 0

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


## Prix actuel d'un article (la loupe coûte plus cher si Eldrion a tenté de la voler).
func prix(article: String) -> int:
	var p: int = PRIX[article]
	if article == "loupe":
		p += surcout_loupe
	return p


## Texte du bilan de fin : une ligne par choix fait pendant la partie.
func resume_choix() -> Array[String]:
	var lignes: Array[String] = []
	match choix.get("loupe", ""):
		"achetee": lignes.append("La loupe d'Aeliora : achetée (-15 cristaux)")
		"refusee":
			if a_drapeau("fierte_loupe"):
				lignes.append("La loupe d'Aeliora : refusée, et la porte d'ambre vaincue sans elle (+15)")
			else:
				lignes.append("La loupe d'Aeliora : refusée")
		"volee": lignes.append("La loupe d'Aeliora : dérobée, sans qu'elle dise rien")
		"vol_rate": lignes.append("La loupe d'Aeliora : vol raté (-10 cristaux, prix majoré)")
	if choix.has("pari"):
		lignes.append("Le pari d'Ozmaros : " + str(choix["pari"]))
	match choix.get("vyrelle", ""):
		"bouteille": lignes.append("Le cadeau de Vyrelle : la bouteille emportée (+25 cristaux)")
		"refus": lignes.append("Le cadeau de Vyrelle : refusé, un bonbon offert")
	return lignes


## Enregistre un choix à conséquences (pour le bilan de fin) et ajuste la confiance.
func faire_choix(id: String, resume: String, delta_confiance := 0) -> void:
	choix[id] = resume
	confiance += delta_confiance
	poser_drapeau("choix_" + id)


## Achète un article de la boutique. Retourne "ok", "pauvre" ou "plein".
func acheter(article: String) -> String:
	var prix: int = self.prix(article)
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
	if article == "loupe":
		poser_drapeau("loupe_utilisee")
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
	var bonus := 0
	# Pari d'Ozmaros : la mise est rendue x3 à la première victoire, perdue au premier échec.
	if nom == "pari" and mise > 0:
		if reussi:
			bonus = mise * 3
			choix["pari"] = "%d cristaux misés, gagnés (+%d)" % [mise, bonus]
		else:
			choix["pari"] = "%d cristaux misés, perdus" % mise
		mise = 0
	# Porte 1 sans loupe : la fierté paie.
	if nom == "ivresse" and reussi and not deja_reussi \
			and choix.get("loupe", "") == "refusee" and not a_drapeau("loupe_utilisee"):
		bonus += 15
		poser_drapeau("fierte_loupe")
	minijeux[nom] = {
		"reussi": reussi or deja_reussi,
		"score": maxi(int(ancien["score"]), etoiles),
		"tentatives": int(ancien["tentatives"]) + 1,
	}
	if reussi:
		derniere_recompense = 20 + 5 * etoiles + bonus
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
	choix.clear()
	confiance = 0
	mise = 0
	surcout_loupe = 0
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
		"course": [KEY_SHIFT],
	}
	for action in touches:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in touches[action]:
			var evenement := InputEventKey.new()
			evenement.physical_keycode = code as Key
			InputMap.action_add_event(action, evenement)
