extends Lieu
## Salon de jeu (porte 2, Ozmaros). Avant la partie, Ozmaros propose un pari.


## CHOIX À CONSÉQUENCES n°2 : miser des cristaux d'âme contre Ozmaros.
##   La mise est rendue x3 si Eldrion gagne la première partie, et perdue s'il échoue.
func _avant_minijeu() -> void:
	if GameState.a_drapeau("mise_proposee"):
		return
	GameState.poser_drapeau("mise_proposee")
	await Dialogue.jouer("pari_offre")
	var c := GameState.cristaux
	var choix := await Dialogue.choisir("Ozmaros", "Alors, monsieur Vaskar : quelle mise ?", [
		{"t": "Miser 10 cristaux", "info": "gain : 30", "actif": c >= 10},
		{"t": "Miser 25 cristaux", "info": "gain : 75", "actif": c >= 25},
		{"t": "Jouer sans miser", "info": "aucun risque"},
	])
	match choix:
		0, 1:
			var mise := 10 if choix == 0 else 25
			GameState.mise = mise
			GameState.ajouter_cristaux(-mise)
			Sfx.jouer("piece")
			await Dialogue.jouer("pari_mise")
		2:
			GameState.choix["pari"] = "aucune mise"
			await Dialogue.jouer("pari_sans_mise")


func _arrivee_terminee() -> void:
	if GameState.choix.has("pari") and not GameState.a_drapeau("pari_bilan_vu") and "gagnés" in str(GameState.choix["pari"]):
		GameState.poser_drapeau("pari_bilan_vu")
		await Dialogue.jouer("pari_gain")
