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
