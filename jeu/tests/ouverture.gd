extends Node
## La séquence d'ouverture : elle va au bout, on peut la passer, et elle mène toujours au menu.

var echecs := 0

func ok(nom: String, vrai: bool) -> void:
	print(("  ok     " if vrai else "  ECHEC  ") + nom)
	echecs += 0 if vrai else 1

func _ready() -> void:
	Partie.chemin_sauvegarde = "user://essai_ouverture_%d.cfg" % OS.get_process_id()
	ok("le jeu démarre par l'ouverture", ProjectSettings.get_setting("application/run/main_scene") == "res://jeu/interface/ouverture.tscn")
	get_tree().current_scene = null  # le test survit aux changements de scène
	await get_tree().process_frame
	await get_tree().process_frame
	# 1. jusqu'au bout, sans toucher à rien
	var o := await ouvrir()
	var titre := false
	var textes := {}
	for k in 60 * 50:
		await get_tree().process_frame
		if not is_instance_valid(o) or o.finie:
			break
		titre = titre or o._calque.has_node("Titre")
		for l in o._calque.get_children():
			if l is Label and l.text != "" and l.modulate.a > 0.9:
				textes[l.text] = true
	ok("tous les plans et le titre sont passés", titre and o.finie and o._suite.is_empty())
	ok("les textes sont lisibles (%d)" % textes.size(), textes.size() >= 6)
	ok("puis le menu", await menu())
	# 2. une touche la passe, à n'importe quel moment
	for moment in [0.6, 6.5, 19.6, 29.3, 34.2]:
		o = await ouvrir()
		o.t = moment
		await attendre(12)
		var e := InputEventKey.new()
		e.keycode = KEY_SPACE
		e.pressed = true
		Input.parse_input_event(e)
		ok("passée à %.1f s : menu" % moment, await menu())
		ok("le menu n'a pas reçu la touche", get_tree().current_scene.get("_accueil") == true and Engine.time_scale == 1.0)
	# 3. au doigt
	o = await ouvrir()
	await attendre(40)
	var doigt := InputEventScreenTouch.new()
	doigt.pressed = true
	doigt.position = Vector2(300, 300)
	Input.parse_input_event(doigt)
	ok("un doigt la passe aussi", await menu())
	# 4. effets réduits
	Partie.effets_reduits = true
	o = await ouvrir()
	o.t = 6.0
	var fort := 0.0
	for k in 90:
		await get_tree().process_frame
		fort = maxf(fort, o._eclat.color.a)
	ok("effets réduits : éclairs doux (%.2f)" % fort, fort <= 0.26)
	print("RESULTAT : %d échec(s)" % echecs)
	get_tree().quit(1 if echecs else 0)

func attendre(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func ouvrir() -> Ouverture:
	get_tree().change_scene_to_file("res://jeu/interface/ouverture.tscn")
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 15000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s is Ouverture and s._lancee:
			return s
	return null

func menu() -> bool:
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 15000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == Partie.MENU and not Partie._en_transition:
			await attendre(5)
			return true
	return false
