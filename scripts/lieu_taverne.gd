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
