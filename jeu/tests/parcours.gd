extends Node
## Vrai parcours, avec les vrais changements de scène : menu, intro, niveau 1, victoire, cinématique, niveau 2, fin.
var d := ""
var echecs := 0
var guide := false

func _ready() -> void:
	if not guide:  # se recopie à la racine pour survivre aux changements de scène
		var g := Node.new()
		g.set_script(get_script())
		g.guide = true
		get_tree().root.add_child.call_deferred(g)
		return
	d = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""
	Partie.chemin_sauvegarde = "user://essai_parcours.cfg"
	Partie.effacer_progression()
	if d:
		get_window().size = Vector2i(1280, 720)
	Partie.aller(Partie.MENU)
	await scene("Menu")
	await photo("p_menu")
	Partie.commencer()
	ok("Jouer lance l'introduction", await scene("Cinematique") and Partie.histoire == "intro")
	await pause(0.8)
	get_tree().current_scene._boite.passer()
	ok("puis le niveau 1", await niveau(0))
	await pause(2.8)
	var n := Partie.niveau
	for i in 5:
		var o: Node2D = load("res://jeu/scenes/%s.tscn" % ["piece", "etoile", "coeur", "grenades", "munitions"][i]).instantiate()
		o.position = n.joueur.position + Vector2(120 + i * 55, -30)
		n.objets.add_child(o)
	var b: Node2D = load("res://jeu/scenes/baril_explosif.tscn").instantiate()
	b.position = n.joueur.position + Vector2(-70, 0)
	n.objets.add_child(b)
	await photo("p_objets")
	n.gagner()
	await pause(1.8)
	n.hud._panneau.find_children("*", "Button", true, false)[0].pressed.emit()
	ok("niveau suivant : cinématique", await scene("Cinematique") and Partie.histoire == "vers1")
	await pause(0.8)
	get_tree().current_scene._boite.passer()
	ok("puis le niveau 2", await niveau(1))
	Partie.jouer_niveau(5)
	ok("niveau 6", await niveau(5))
	await pause(0.5)
	Partie.niveau.gagner()
	await pause(1.8)
	Partie.niveau.hud._panneau.find_children("*", "Button", true, false)[0].pressed.emit()
	ok("après le Destructeur : l'histoire continue", await scene("Cinematique") and Partie.histoire == "vers6")
	await pause(0.8)
	get_tree().current_scene._boite.passer()
	ok("puis le niveau 7", await niveau(6))
	Partie.jouer_survie()
	ok("le mode Survie s'ouvre", await scene("Niveau") and Partie.niveau is Survie)
	await pause(0.5)
	Partie.niveau.recommencer()
	await pause(1.5)
	ok("et se relance", await scene("Niveau") and Partie.niveau is Survie)
	Partie.jouer_niveau(8)
	ok("niveau 9", await niveau(8))
	await pause(0.5)
	Partie.niveau.gagner()
	await pause(1.8)
	Partie.niveau.hud._panneau.find_children("*", "Button", true, false)[0].pressed.emit()
	ok("après le Faucheur : le Cratère", await scene("Cinematique") and Partie.histoire == "vers9")
	await pause(0.8)
	get_tree().current_scene._boite.passer()
	ok("puis le niveau 10", await niveau(9))
	Partie.jouer_niveau(11)
	ok("niveau 12", await niveau(11))
	await pause(0.5)
	Partie.niveau.gagner()
	await pause(1.8)
	Partie.niveau.hud._panneau.find_children("*", "Button", true, false)[0].pressed.emit()
	ok("après MÈRE : le choix", await scene("Cinematique") and Partie.histoire == "fin")
	await pause(0.8)
	get_tree().current_scene._boite.passer()
	await pause(1.8)
	await photo("p_choix")
	get_tree().current_scene.find_child("silence", true, false).pressed.emit()
	await pause(1.6)
	get_tree().current_scene._boite.passer()
	ok("retour au menu", await scene("Menu"))
	get_tree().current_scene.histoire()
	await photo("p_histoire")
	ok("tout à revoir, sauf la fin pas encore choisie", Partie.histoires_vues() == Histoire.ORDRE.size() - 1 and Partie.fins.has("silence"))
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func ok(nom: String, vrai: bool) -> void:
	print(("  ok     " if vrai else "  ECHEC  ") + nom)
	echecs += 0 if vrai else 1

func pause(s: float) -> void:
	await get_tree().create_timer(s).timeout

func scene(nom: String) -> bool:
	var limite := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c and c.name == nom and not Partie._en_transition:
			return true
	return false

func niveau(i: int) -> bool:
	var limite := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c is Niveau and c.scene_file_path == Partie.NIVEAUX[i].scene and not Partie._en_transition:
			return true
	return false

func photo(nom: String) -> void:
	await pause(0.5)
	if d:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [d, nom])
