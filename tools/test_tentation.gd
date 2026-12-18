extends SceneTree
## Test auto-joueur du minijeu « Le couloir de l'oubli ».
## Usage : Godot_console.exe --headless --path . -s tools/test_tentation.gd
## Scénarios : parfait (victoire), jamais de clic (défaite), 3 ratés (victoire),
## 5 ratés (défaite), immobile qui clique (pas de blocage), bonbon, chocolat.

const SCENE := "res://scenes/minijeux/minijeu_tentation.tscn"
var _scenarios := ["parfait", "jamais_clic", "rate_3", "rate_5", "immobile", "bonbon", "chocolat"]
var _i := -1
var _jeu: Node
var _t := 0.0
var _resultat: Array = []
var _fini := false
var _rates := 0
var _echecs := 0
var _vus := {}
var _bonbon_ok := false


func _initialize() -> void:
	Engine.time_scale = 6.0
	pass


func _suivant() -> void:
	Input.action_release("droite")
	if _jeu:
		_jeu.queue_free()
		_jeu = null
	_i += 1
	if _i >= _scenarios.size():
		print("ECHECS : ", _echecs)
		quit(1 if _echecs > 0 else 0)
		return
	_gs().stock["bonbon"] = 1 if _scenarios[_i] == "bonbon" else 0
	_gs().a_chocolat = _scenarios[_i] == "chocolat"
	_t = 0.0
	_fini = false
	_rates = 0
	_vus = {}
	_bonbon_ok = false
	_jeu = (load(SCENE) as PackedScene).instantiate()
	root.add_child(_jeu)
	_jeu.fini.connect(func(r: bool, e: int) -> void:
		_fini = true
		_resultat = [r, e])
	if _scenarios[_i] != "immobile":
		Input.action_press("droite")
	print("--- ", _scenarios[_i])


func _verifie(nom: String, cond: bool, detail := "") -> void:
	print(("OK    " if cond else "ECHEC ") + nom + " " + detail)
	if not cond:
		_echecs += 1


func _process(delta: float) -> bool:
	if _i < 0:
		_i = -1
		_suivant()
		return false
	if _jeu == null:
		return false
	_t += delta
	var sc: String = _scenarios[_i]
	if _jeu._etat == 0 and _t > 0.3:
		_jeu._demarrer()
	# Clics.
	var boutons: Array = _jeu._boutons.duplicate()
	for b in boutons:
		var cliquer := false
		match sc:
			"parfait", "immobile", "chocolat", "bonbon":
				cliquer = true
			"rate_3", "rate_5":
				# On laisse passer N boutons au total.
				var cle: int = int(b["pos"].x * 1000.0 + b["pos"].y)
				if not _vus.has(cle):
					_vus[cle] = _rates < (3 if sc == "rate_3" else 5)
					if _vus[cle]:
						_rates += 1
				cliquer = not _vus[cle]
		if sc == "bonbon" and not _jeu._bonbon_utilise:
			cliquer = false
		if cliquer:
			_jeu._clic(b["pos"])
	if sc == "bonbon" and _jeu._ill_actif and _jeu._etat == 1 and not _jeu._bonbon_utilise and _jeu._ill_t > 1.0:
		_jeu._utiliser_bonbon()
		_bonbon_ok = _jeu._boutons.is_empty() and not _jeu._ill_actif
	if sc == "immobile" and _t > 80.0 and not _fini:
		_verifie("immobile : 5 illusions lancées, jeu non bloqué", _jeu._nb_ill == 5 and _jeu._etat == 1, "ill=%d etat=%d t=%.0f" % [_jeu._nb_ill, _jeu._etat, _t])
		_verifie("immobile : étoiles = 5", _jeu._etoiles == 5, str(_jeu._etoiles))
		_suivant()
		return false
	if _fini:
		var r: bool = _resultat[0]
		var e: int = _resultat[1]
		var txt := "résultat=%s étoiles=%d tent=%.0f t=%.1f s ill=%d" % [r, e, _jeu._tent, _t, _jeu._nb_ill]
		match sc:
			"parfait":
				_verifie("parfait : victoire 5 étoiles", r and e == 5, txt)
			"jamais_clic":
				_verifie("jamais_clic : défaite", not r, txt)
			"rate_3":
				_verifie("3 ratés : victoire (75 %)", r, txt)
			"rate_5":
				_verifie("5 ratés : défaite", not r, txt)
			"bonbon":
				_verifie("bonbon : dissipe sans clic et reste 0 tentation", _bonbon_ok and _jeu._tent == 0.0, txt)
				_verifie("bonbon : consommé (stock 0)", _gs().stock["bonbon"] == 0)
			"chocolat":
				_verifie("chocolat : victoire plus rapide", r and e == 5 and _t < 47.0, txt)
		_suivant()
		return false
	if _t > 150.0:
		_verifie(sc + " : pas de fin (blocage)", false, "t=%.0f" % _t)
		_suivant()
	return false


func _gs() -> Node:
	return root.get_node("GameState")
