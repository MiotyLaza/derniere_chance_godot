extends SceneTree
## Vérifie les animations des personnages (respiration, marche, ailes, salut,
## regard des PNJ) sans affichage.
## Usage : Godot --headless --fixed-fps 60 --path . -s tools/test_animations.gd

var _echecs := 0


func _initialize() -> void:
	_lancer.call_deferred()


func _verifie(nom: String, cond: bool, detail := "") -> void:
	print(("OK    " if cond else "ECHEC ") + nom + " " + detail)
	if not cond:
		_echecs += 1


func _attendre(secondes: float) -> void:
	await create_timer(secondes).timeout


func _sprite(nom: String, pos := Vector2.ZERO) -> PersonnageSprite:
	var s := PersonnageSprite.new()
	s.charger(nom)
	s.position = pos
	root.add_child(s)
	return s


func _lancer() -> void:
	# --- Aeliora : respiration, vol, ailes par shader, salut, gel.
	var a := _sprite("aeliora")
	await process_frame
	_verifie("Aeliora : shader d'ailes", a.material is ShaderMaterial)
	var mat := a.material as ShaderMaterial
	var b0 = mat.get_shader_parameter("battement")
	var echelles := {}
	var offsets := {}
	for i in 30:
		await _attendre(0.1)
		echelles[snappedf(a.scale.y, 0.0005)] = true
		offsets[snappedf(a.offset.y, 0.01)] = true
	var b1 = mat.get_shader_parameter("battement")
	var a_bouge: bool = b0 == null or b1 == null or absf(float(b1) - float(b0)) > 0.01
	_verifie("Aeliora : ailes qui battent", a_bouge and b1 != null, "%s -> %s" % [str(b0), str(b1)])
	_verifie("Aeliora : respiration", echelles.size() >= 4, str(echelles.size()) + " échelles")
	_verifie("Aeliora : flottement", offsets.size() >= 4, str(offsets.size()) + " hauteurs")
	var y_repos := a.offset.y
	a.saluer()
	await _attendre(0.22)
	_verifie("Aeliora : saut de salut", a.offset.y < y_repos - 2.0, "%.1f -> %.1f" % [y_repos, a.offset.y])
	a.regarder("haut")
	_verifie("Aeliora : orientation haut", a.frame == 9, str(a.frame))
	a.actif = false
	var e_figee := a.scale
	await _attendre(0.3)
	_verifie("Aeliora : gel (actif = false)", a.scale == e_figee)
	a.queue_free()

	# --- Vyrelle : ailes de démon (2 sprites) et animation.
	var v := _sprite("vyrelle", Vector2(300, 300))
	await process_frame
	var ailes: Array = []
	for c in v.get_children():
		if c is Sprite2D:
			ailes.append(c)
	_verifie("Vyrelle : deux ailes", ailes.size() == 2, str(ailes.size()))
	var images := {}
	if ailes.size() == 2:
		for i in 12:
			await _attendre(0.05)
			images[ailes[0].frame] = true
			images[ailes[1].frame] = true
		_verifie("Vyrelle : images de battement", images.size() >= 6, str(images.keys()))
		_verifie("Vyrelle : ailes derrière au repos", ailes[0].show_behind_parent and ailes[1].show_behind_parent)
		v.regarder("haut")
		_verifie("Vyrelle : ailes devant de dos", not ailes[0].show_behind_parent and not ailes[1].show_behind_parent)
		v.regarder("bas")
		_verifie("Vyrelle : ailes derrière de face", ailes[0].show_behind_parent and ailes[1].show_behind_parent)
	v.queue_free()

	# --- Sylmara : ailes violettes.
	var s := _sprite("sylmara")
	await process_frame
	_verifie("Sylmara : ailes de démon", s.get_child_count() == 2)
	s.queue_free()

	# --- Ozmaros : pas d'ailes, texture complète, respiration lente.
	var o := _sprite("ozmaros")
	await process_frame
	_verifie("Ozmaros : aucune aile", o.get_child_count() == 0)
	_verifie("Ozmaros : feuille 3x4", o.texture != null and o.hframes == 3 and o.vframes == 4)
	var oy := o.scale.y
	await _attendre(0.8)
	_verifie("Ozmaros : respiration", absf(o.scale.y - oy) > 0.002, "%.3f -> %.3f" % [oy, o.scale.y])
	o.queue_free()

	# --- Marche : cycle des colonnes, direction, retour au repos.
	var j := _sprite("eldrion", Vector2(100, 100))
	await process_frame
	_verifie("Eldrion : repos au départ", j.frame == 0)
	j.animer(Vector2(240, 0), 0.1)
	j.animer(Vector2(240, 0), 0.1)
	_verifie("Eldrion : marche à droite", j.frame == 2 * 3 + j._colonne and j.direction == "droite", "frame=%d" % j.frame)
	j.animer(Vector2(0, -240), 0.1)
	_verifie("Eldrion : marche vers le haut", j.frame == 3 * 3 + j._colonne and j.direction == "haut", "frame=%d" % j.frame)
	j.animer(Vector2.ZERO, 0.1)
	_verifie("Eldrion : repos", j.frame == 3 * 3, "frame=%d" % j.frame)
	j.queue_free()

	# --- PnJ : regarde le joueur qui approche puis revient à son regard.
	var lieu := Node2D.new()
	root.add_child(lieu)
	var joueur := Node2D.new()
	joueur.add_to_group("joueur")
	lieu.add_child(joueur)
	var pnj = (load("res://scenes/pnj.tscn") as PackedScene).instantiate()
	pnj.perso = "aeliora"
	pnj.regard = "gauche"
	lieu.add_child(pnj)
	joueur.position = Vector2(500, 0)
	await _attendre(0.1)
	_verifie("PnJ : regard de départ", pnj.sprite.direction == "gauche", pnj.sprite.direction)
	joueur.position = Vector2(100, 0)
	await _attendre(0.1)
	_verifie("PnJ : se tourne vers le joueur", pnj.sprite.direction == "droite", pnj.sprite.direction)
	joueur.position = Vector2(500, 0)
	await _attendre(0.1)
	_verifie("PnJ : revient à son regard", pnj.sprite.direction == "gauche", pnj.sprite.direction)
	lieu.queue_free()

	print("ECHECS : ", _echecs)
	quit(1 if _echecs > 0 else 0)
