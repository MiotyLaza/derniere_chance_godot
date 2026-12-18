extends SceneTree
## Test auto-joueur du minijeu « Le verre qui déborde ».
## Usage : Godot --headless --path . -s tools/test_pari.gd

const SCENE := "res://scenes/minijeux/minijeu_pari.tscn"
var _resultat := []


func _initialize() -> void:
	Engine.time_scale = 6.0
	_lancer.call_deferred()


func _lancer() -> void:
	var ok := true
	ok = await _essai("optimale", func(jeu: Node, manche: int) -> void: await _tour_optimal(jeu, manche), true, 1) and ok
	ok = await _essai("sans coton", func(jeu: Node, _m: int) -> void: await _tour_sans_coton(jeu), false, 0) and ok
	ok = await _essai("2 pieces", func(jeu: Node, _m: int) -> void: await _tour_deux(jeu), false, 0) and ok
	ok = await _essai("jaune seulement", func(jeu: Node, manche: int) -> void: await _tour_jaune(jeu, manche), true, 0) and ok
	ok = await _essai("rouge partout", func(jeu: Node, _m: int) -> void: await _tour_rouge(jeu), false, 0) and ok
	print("RESULTAT GLOBAL : ", "OK" if ok else "ECHEC")
	quit(0 if ok else 1)


func _essai(nom: String, strat: Callable, attendu_reussi: bool, min_etoiles: int) -> bool:
	var jeu: Node = (load(SCENE) as PackedScene).instantiate()
	var res := {"appel": 0, "reussi": false, "etoiles": -1}
	jeu.fini.connect(func(r: bool, e: int) -> void:
		res["appel"] += 1
		res["reussi"] = r
		res["etoiles"] = e)
	root.add_child(jeu)
	await process_frame
	jeu.commencer()
	var manche := 0
	var garde := 0
	while res["appel"] == 0 and garde < 2000:
		garde += 1
		if jeu._etat == jeu.Etat.CHOIX:
			manche += 1
			await strat.call(jeu, manche)
		await process_frame
	var bon: bool = res["appel"] == 1 and res["reussi"] == attendu_reussi and res["etoiles"] >= min_etoiles
	print("%s : terminer x%d reussi=%s etoiles=%d manche=%d -> %s" % [nom, res["appel"], res["reussi"], res["etoiles"], manche, "OK" if bon else "ECHEC"])
	jeu.queue_free()
	await process_frame
	return bon


func _attendre_choix(jeu: Node) -> void:
	var g := 0
	while jeu._etat != jeu.Etat.CHOIX and jeu._etat != jeu.Etat.FIN and g < 1000:
		g += 1
		await process_frame


func _tamponner(jeu: Node, curseur: float) -> void:
	jeu.tamponner()
	jeu._barre.curseur = curseur
	jeu.arreter_tampon()
	await _attendre_choix(jeu)


func _tour_optimal(jeu: Node, manche: int) -> void:
	await _tamponner(jeu, 0.0)
	if manche == 1 and jeu._etat == jeu.Etat.CHOIX:
		await _tamponner(jeu, 0.0)
	if jeu._etat == jeu.Etat.CHOIX:
		jeu.poser()


func _tour_sans_coton(jeu: Node) -> void:
	jeu.poser()


func _tour_deux(jeu: Node) -> void:
	jeu.changer_pieces(1)
	jeu.poser()


func _tour_jaune(jeu: Node, manche: int) -> void:
	# Un seul jaune par tour : 90-10+8=88, 86, 84 : tient sans étoile.
	await _tamponner(jeu, 0.3)
	if jeu._etat == jeu.Etat.CHOIX:
		jeu.poser()


func _tour_rouge(jeu: Node) -> void:
	await _tamponner(jeu, 0.9)
	if jeu._etat == jeu.Etat.CHOIX:
		jeu.poser()
