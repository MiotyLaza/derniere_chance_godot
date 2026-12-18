extends SceneTree
## Test auto-joueur du minijeu « Tournée d'ambre ».
## Usage : Godot_console.exe --headless --path . -s tools/test_ivresse.gd
## 1) Statistiques rapides (logique pure, beaucoup de parties).
## 2) Quelques parties complètes avec animations accélérées (vérifie terminer()).

var _inst: Node
var _fini := false
var _resultat := []
var _strategie_loupe := false
var _parties_restantes := 4
var _debut := 0.0
var _attente := 0.0
var _bilan := []


func _initialize() -> void:
	var packed := load("res://scenes/minijeux/minijeu_ivresse.tscn") as PackedScene
	var m := packed.instantiate()
	root.add_child(m)
	for loupe in [false, true]:
		var vic := 0
		var etoiles := 0
		var n := 4000
		for _p in n:
			var r := _partie_logique(m, loupe)
			vic += 1 if r[0] else 0
			etoiles += r[1]
		print("Logique | loupe=%s | victoires %.1f %% | étoiles/partie %.2f" % [loupe, 100.0 * vic / n, float(etoiles) / n])
	m.queue_free()
	Engine.time_scale = 10.0
	_lancer_partie()


func _partie_logique(m: Node, loupe: bool) -> Array:
	var j := [0.0, 0.0]
	var etoiles := 0
	for tour in range(1, 9):
		var degres: Array = m.DEGRES.duplicate()
		degres.shuffle()
		var etoile := randi() % 6
		var cible := degres.find(30) if loupe else randi() % 6
		var t := randf()
		var v: int = m.verre_touche(cible, t)
		if v >= 0:
			j[1] = minf(100.0, j[1] + degres[v])
			if v == etoile:
				etoiles += 1
			if j[1] >= 100.0:
				return [true, etoiles]
		if randf() < m.CHANCE_VYRELLE:
			j[0] = minf(100.0, j[0] + degres[randi() % 6])
			if j[0] >= 100.0:
				return [false, etoiles]
	return [j[0] <= j[1], etoiles]


func _lancer_partie() -> void:
	_fini = false
	var gs := root.get_node("GameState")
	gs.stock["loupe"] = 99 if _strategie_loupe else 0
	gs.stock_change.emit()
	var packed := load("res://scenes/minijeux/minijeu_ivresse.tscn") as PackedScene
	_inst = packed.instantiate()
	root.add_child(_inst)
	_inst.fini.connect(_sur_fini)
	_debut = Time.get_ticks_msec()
	_attente = 0.0


func _sur_fini(reussi: bool, etoiles: int) -> void:
	_fini = true
	var duree_jeu: float = (Time.get_ticks_msec() - _debut) / 1000.0 * Engine.time_scale
	print("Partie complète | loupe=%s | réussi=%s | étoiles=%d | tours=%d | durée de jeu ≈ %.0f s | jauges %s" % [
		_strategie_loupe, reussi, etoiles, _inst.tour, duree_jeu, _inst.jauges])
	_inst.queue_free()
	_parties_restantes -= 1
	if _parties_restantes == 2:
		_strategie_loupe = true
	if _parties_restantes <= 0:
		print("TEST TERMINÉ")
		quit(0)
		return
	_lancer_partie()


func _process(delta: float) -> bool:
	if _inst == null or _fini or not is_instance_valid(_inst):
		return false
	_attente += delta
	if _attente > 400.0:
		print("BLOCAGE : partie non terminée")
		quit(1)
		return false
	if _inst.phase == 0:
		_inst._demarrer()
	elif _inst.phase == 1:  # VISER
		if _strategie_loupe:
			_inst.utiliser_loupe()
			_inst.choix = _inst.degres.find(30)
		else:
			_inst.choix = randi() % 6
		_inst.lancer(randf())
	return false

