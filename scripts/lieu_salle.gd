extends Lieu
## La salle blanche (carte du jeu) : Aeliora, la boutique, trois portes et la porte dorée.

@onready var _aeliora: Pnj = $Aeliora
@onready var _comptoir: Interactif = $Comptoir


func _ready() -> void:
	super._ready()
	_aeliora.dialogue_dynamique = _dialogue_conseil
	_comptoir.active.connect(_ouvrir_boutique)


## Le conseil d'Aeliora dépend de l'avancement.
func _dialogue_conseil() -> String:
	if GameState.a_drapeau("minijeu_tentation_reussi"):
		return "ange_conseil_3"
	if GameState.a_drapeau("minijeu_pari_reussi"):
		return "ange_conseil_2"
	if GameState.a_drapeau("minijeu_ivresse_reussi"):
		return "ange_conseil_1"
	return "ange_conseil_0"


func _arrivee_terminee() -> void:
	if not GameState.a_drapeau("regles_vues"):
		GameState.poser_drapeau("regles_vues")
		await Dialogue.jouer("ange_regles")


func _ouvrir_boutique() -> void:
	if not GameState.a_drapeau("boutique_vue"):
		GameState.poser_drapeau("boutique_vue")
		await Dialogue.jouer("ange_boutique")
	Boutique.ouvrir(self)


## Événements déclenchés avant une porte (voir Sortie.evenement_avant).
func evenement(nom: String) -> void:
	if nom == "offre_loupe":
		await _offre_loupe()


## CHOIX À CONSÉQUENCES n°1 : Aeliora propose une loupe avant la porte d'ambre.
##   Acheter  : -15 cristaux, +1 loupe (révèle le verre le plus fort). Vyrelle s'en moque.
##   Refuser  : on garde ses cristaux ; +15 cristaux si la porte est vaincue sans loupe.
##   Voler    : 45 % de réussite. Raté : -10 cristaux, loupe plus chère, Aeliora se méfie.
##              Réussi : loupe gratuite, mais Aeliora a vu... et s'en souviendra à la fin.
func _offre_loupe() -> void:
	var cible := Vector2(clampf(joueur.position.x - 90.0, 60.0, 1220.0), clampf(joueur.position.y + 56.0, 280.0, 640.0))
	await _aeliora.aller_vers(cible, 190.0)
	_aeliora.sprite.regarder_vers(_aeliora.position, joueur.position)
	joueur.sprite.regarder_vers(joueur.position, _aeliora.position)
	await Dialogue.jouer("offre_loupe")
	var prix := GameState.prix("loupe")
	var choix := await Dialogue.choisir("Aeliora", "Alors, Eldrion ? Cette loupe, tu la prends ?", [
		{"t": "Acheter la loupe", "info": "%d cristaux" % prix, "actif": GameState.cristaux >= prix},
		{"t": "Je m'en passerai", "info": "garder mes cristaux"},
		{"t": "Tenter de la lui dérober", "info": "risqué"},
	])
	match choix:
		0:
			GameState.acheter("loupe")
			GameState.faire_choix("loupe", "achetee")
			Sfx.jouer("piece")
			await Dialogue.jouer("loupe_achat")
		1:
			GameState.faire_choix("loupe", "refusee", 1)
			await Dialogue.jouer("loupe_refus")
		2:
			if randf() < 0.45:
				GameState.stock["loupe"] = int(GameState.stock["loupe"]) + 1
				GameState.stock_change.emit()
				GameState.faire_choix("loupe", "volee", -1)
				Sfx.jouer("notification")
				await Dialogue.jouer("loupe_vol_reussi")
			else:
				GameState.ajouter_cristaux(-10)
				GameState.surcout_loupe = 10
				GameState.faire_choix("loupe", "vol_rate", -1)
				Sfx.jouer("rate")
				await Dialogue.jouer("loupe_vol_rate")
	await _aeliora.rentrer()
