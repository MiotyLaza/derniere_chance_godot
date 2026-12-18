extends Lieu
## Taverne de brume (porte 1, Vyrelle).
## Le coton hydrophile apparaît sur le comptoir après la victoire et se ramasse
## avec E (dialogue porte1_coton : donne l'objet « Coton hydrophile »).

@onready var _coton: Interactif = $Coton


func _ready() -> void:
	super._ready()
	_coton.active.connect(_prendre_coton)
	_maj_coton()


func _arrivee_terminee() -> void:
	_maj_coton()
	# Après la victoire : Vyrelle propose un cadeau (choix n°3).
	if GameState.minijeu_reussi(minijeu_nom) and not GameState.a_drapeau("cadeau_vyrelle_propose"):
		GameState.poser_drapeau("cadeau_vyrelle_propose")
		await _cadeau_vyrelle()


## Vyrelle réagit au choix de la loupe, avant la partie.
func _avant_minijeu() -> void:
	if GameState.a_drapeau("vyrelle_reagit"):
		return
	GameState.poser_drapeau("vyrelle_reagit")
	match GameState.choix.get("loupe", ""):
		"achetee", "volee":
			await Dialogue.jouer("vyrelle_loupe_oui")
		"refusee":
			await Dialogue.jouer("vyrelle_loupe_non")
		"vol_rate":
			await Dialogue.jouer("vyrelle_loupe_vol")


## CHOIX À CONSÉQUENCES n°3 : la bouteille de Vyrelle.
##   La prendre : +25 cristaux, mais l'odeur te suit : les illusions de Sylmara viennent
##                20 % plus vite à la porte 3 ; Aeliora perd confiance.
##   La refuser : Vyrelle, touchée, offre un bonbon ; Aeliora gagne confiance.
func _cadeau_vyrelle() -> void:
	var c := await Dialogue.choisir("Vyrelle", "Alors, beau gosse… qu'est-ce que tu emportes ?", [
		{"t": "Prendre la bouteille d'ambre", "info": "+25 cristaux"},
		{"t": "Ne rien prendre", "info": "garder la tête claire"},
	])
	if c == 0:
		GameState.ajouter_cristaux(25)
		GameState.poser_drapeau("bouteille_prise")
		GameState.faire_choix("vyrelle", "bouteille", -1)
		Sfx.jouer("verre")
		await Dialogue.jouer("vyrelle_bouteille")
	else:
		GameState.faire_choix("vyrelle", "refus", 1)
		GameState.stock["bonbon"] = mini(GameState.MAX_CONSOMMABLES, int(GameState.stock["bonbon"]) + 1)
		GameState.stock_change.emit()
		Sfx.jouer("notification")
		await Dialogue.jouer("vyrelle_refus")


func _maj_coton() -> void:
	var dispo := GameState.minijeu_reussi(minijeu_nom) and not GameState.a_objet("Coton hydrophile")
	_coton.visible = dispo
	_coton.set_deferred("monitorable", dispo)
	if not dispo:
		_coton.set_proche(false)


func _prendre_coton() -> void:
	if Dialogue.actif:
		return
	if GameState.a_objet("Coton hydrophile"):
		_maj_coton()
		return
	await Dialogue.jouer("porte1_coton")
	_maj_coton()
