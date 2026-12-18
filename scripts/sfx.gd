extends Node
## Sons et musique (autoload « Sfx »).
## Usage : Sfx.jouer("clic")   Sfx.musique("musique_porte1")
## Les fichiers sont dans res://assets/sfx/ en .wav ou .mp3.
## Les boucles d'ambiance sont dans assets/sfx/*.wav (tools/gen_sfx.py).
## Les musiques des défis sont musique_porte1/2/3.mp3 (pack de sons).

const DOSSIER := "res://assets/sfx/"
const EXTENSIONS := [".wav", ".mp3"]

var _cache: Dictionary = {}
var _voix: Array[AudioStreamPlayer] = []
var _musique: AudioStreamPlayer
var _musique_nom := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voix.append(p)
	_musique = AudioStreamPlayer.new()
	_musique.volume_db = -12.0
	add_child(_musique)


func _charger(nom: String) -> AudioStream:
	if not _cache.has(nom):
		var flux: AudioStream = null
		for ext: String in EXTENSIONS:
			var chemin: String = DOSSIER + nom + ext
			if ResourceLoader.exists(chemin):
				flux = load(chemin)
				break
		_cache[nom] = flux
	return _cache[nom]


func jouer(nom: String, volume_db := -6.0, hauteur := 1.0) -> void:
	var flux := _charger(nom)
	if flux == null:
		return
	for p in _voix:
		if not p.playing:
			p.stream = flux
			p.volume_db = volume_db
			p.pitch_scale = hauteur
			p.play()
			return


## Lance une boucle de musique (ne redémarre pas si c'est déjà la bonne).
func musique(nom: String) -> void:
	if nom == _musique_nom and _musique.playing:
		return
	_musique_nom = nom
	var flux := _charger(nom)
	if flux == null:
		_musique.stop()
		return
	if flux is AudioStreamWAV:
		var copie := flux.duplicate() as AudioStreamWAV
		copie.loop_mode = AudioStreamWAV.LOOP_FORWARD
		copie.loop_begin = 0
		copie.loop_end = copie.data.size() / 2
		_musique.stream = copie
	elif flux is AudioStreamMP3:
		var copie_mp3 := flux.duplicate() as AudioStreamMP3
		copie_mp3.loop = true
		_musique.stream = copie_mp3
	else:
		_musique.stream = flux
	_musique.play()


func arreter_musique() -> void:
	_musique_nom = ""
	_musique.stop()
