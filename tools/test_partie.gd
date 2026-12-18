extends SceneTree
## Test automatique d'une partie complète : titre -> 3 portes -> choix final -> écran de fin.
## Usage : Godot --headless --path . -s tools/test_partie.gd
## Les minijeux sont « gagnés » par appel direct de terminer(true, 2). On vérifie que la
## progression (drapeaux, coton, verrous) ne bloque jamais.

var _frame := 0
var _log: Array[String] = []
var _derniere := ""
var _echec_une_fois := false
var _cote := {}


func _initialize() -> void:
	Engine.time_scale = 4.0
	change_scene_to_file("res://scenes/ecran_titre.tscn")


func _scene() -> Node:
	return current_scene


func _appui(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func _process(_delta: float) -> bool:
	_frame += 1
	var gs = root.get_node("GameState")
	var dlg = root.get_node("Dialogue")
	var tr = root.get_node("Transition")
	var s := _scene()
	if s == null:
		return false
	var nom := s.scene_file_path.get_file()
	if nom != _derniere:
		_derniere = nom
		_log.append("[%d] %s | cristaux=%d" % [_frame, nom, gs.cristaux]); print(_log[-1])
	if _frame % 600 == 0:
		print("frame ", _frame, " ", nom, " dlg=", dlg.actif, " tr=", tr.occupe)
	if _frame > 20000:
		print("ÉCHEC : trop long, bloqué dans ", nom)
		print("\n".join(_log))
		quit(1)
		return true
	if dlg.actif:
		if _frame % 12 == 0:
			_appui("interagir")
		return false
	if tr.occupe or _frame % 6 != 0:
		return false
	if s.has_method("terminer") and s.has_method("retour"):
		if not s._termine:
			# premier essai de la porte 1 : on échoue pour tester la reprise
			var gagne := true
			if nom == "minijeu_ivresse.tscn" and not _echec_une_fois:
				_echec_une_fois = true
				gagne = false
			s.terminer(gagne, 2)
		return false
	match nom:
		"ecran_titre.tscn":
			_appui("interagir")
		"ecran_fin.tscn":
			print("OK : partie terminée. Étapes :")
			print("\n".join(_log))
			print("cristaux=%d étoiles=%d" % [gs.cristaux, gs.etoiles_total])
			quit(0)
			return true
		"carte.tscn":
			var cible := ""
			if not gs.a_drapeau("minijeu_ivresse_reussi"):
				cible = "Porte1"
			elif not gs.a_drapeau("minijeu_pari_reussi"):
				cible = "Porte2"
			elif not gs.a_drapeau("minijeu_tentation_reussi"):
				cible = "Porte3"
			else:
				cible = "PorteFin"
			_aller(s, cible)
		"lieu_1_taverne.tscn":
			if not gs.a_objet("Coton hydrophile") and gs.a_drapeau("minijeu_ivresse_reussi"):
				var c := s.get_node("Coton")
				if c.visible:
					s.get_node("Joueur").position = c.position + Vector2(0, 50)
					_appui("interagir")
			elif gs.a_objet("Coton hydrophile"):
				_aller(s, "Retour")
		"lieu_2_salon.tscn", "lieu_3_couloir.tscn":
			if gs.minijeu_reussi(s.minijeu_nom):
				_aller(s, "Retour")
		"lieu_fin.tscn":
			for b in s.find_children("*", "Button", true, false):
				if b.text == "Appeler un taxi":
					b.pressed.emit()
	return false


func _aller(s: Node, cible: String) -> void:
	var n: Node2D = s.get_node(cible)
	var j: Node2D = s.get_node("Joueur")
	j.position = n.position + Vector2(0, -20)
