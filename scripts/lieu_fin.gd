extends Lieu
## Le trottoir enneigé devant le bar : le choix final.
## « Prendre le volant » -> mauvaise fin en boucle. « Appeler un taxi » -> bonne fin.

var _boutons: HBoxContainer


func _ready() -> void:
	super._ready()
	var ange := PersonnageSprite.new()
	ange.charger("aeliora")
	ange.position = Vector2(760, 440)
	ange.regarder("gauche")
	ange.modulate = Color(1.0, 1.0, 1.1, 0.95)
	add_child(ange)


func _arrivee_terminee() -> void:
	joueur.sprite.regarder("droite")
	_proposer_choix()


func _proposer_choix() -> void:
	GameState.ui_ouverte = true
	_boutons = HBoxContainer.new()
	_boutons.add_theme_constant_override("separation", 40)
	var couche := CanvasLayer.new()
	couche.layer = 20
	add_child(couche)
	couche.add_child(_boutons)
	_boutons.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_boutons.offset_top = -230
	_boutons.offset_left = -400
	_boutons.offset_right = 400
	_boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	_boutons.add_child(_creer_bouton("Prendre le volant", Color("B3243B"), _volant))
	_boutons.add_child(_creer_bouton("Appeler un taxi", Color("2E8B57"), _taxi))
	_boutons.get_child(1).grab_focus.call_deferred()


func _creer_bouton(texte: String, couleur: Color, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(340, 84)
	b.add_theme_font_override("font", POLICE_TITRE)
	b.add_theme_font_size_override("font_size", 28)
	for etat in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = couleur.lightened(0.15) if etat in ["hover", "focus"] else couleur
		st.border_color = Color("F5C842") if etat == "focus" else Color("F4F1EA")
		st.set_border_width_all(4)
		st.set_corner_radius_all(22)
		b.add_theme_stylebox_override(etat, st)
	b.pressed.connect(action)
	return b


func _volant() -> void:
	_boutons.get_parent().queue_free()
	Sfx.jouer("klaxon")
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 0.9, 1)
	var couche := CanvasLayer.new()
	couche.layer = 60
	add_child(couche)
	couche.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_tween().tween_property(flash, "modulate:a", 0.0, 0.9)
	GameState.ui_ouverte = false
	await Dialogue.jouer("fin_mauvaise")
	couche.queue_free()
	_proposer_choix()


func _taxi() -> void:
	_boutons.get_parent().queue_free()
	GameState.ui_ouverte = false
	var avec_etoiles := GameState.etoiles_total >= 12
	# Aeliora commente la façon dont Eldrion a joué (honnêteté, ruses).
	if GameState.confiance >= 2:
		await Dialogue.jouer("fin_bilan_haute")
	elif GameState.confiance < 0:
		await Dialogue.jouer("fin_bilan_basse")
	await Dialogue.jouer("fin_bonne_etoiles" if avec_etoiles else "fin_bonne")
	Transition.aller_vers("res://scenes/ecran_fin.tscn", 1.2, "notification")
