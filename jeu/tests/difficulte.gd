extends "res://jeu/tests/verifications.gd"
## Vérifie que chaque difficulté change bien le jeu, qu'elle est gardée, et que le menu la propose.
## Avec « -- dossier », photographie les menus.

func _ready() -> void:
	Partie.chemin_sauvegarde = "user://essai_diff.cfg"
	Partie.cinematiques = false
	Partie.effacer_progression()
	var d := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""
	var r := []
	for i in 4:
		Partie.difficulte = i
		Partie.niveau_actuel = 0
		await ouvrir(0, false)
		var elites_1 := _elites()
		Partie.niveau_actuel = 3
		await ouvrir(3, false)
		var pv := 0
		for e in n.get_node("Ennemis").get_children():
			pv += e.vie
		var elites := _elites()
		j.invulnerable = 0.0
		j.prendre_degats(20)
		var perdu := 100 - j.vie
		var vies := n.vies
		var reprises := n.continues
		Partie.niveau_actuel = 5
		await ouvrir(5, false)
		r.append({"elites_1": elites_1, "elites": elites, "pv": pv, "perdu": perdu, "vies": vies, "reprises": reprises, "boss": n.boss.vie, "boss_max": n.boss._vie_max})
		print("    %s : %s" % [Difficulte.LISTE[i].nom, r[i]])
	ok("dégâts reçus : 12, 20, 28, 38", r.map(func(x): return x.perdu) == [12, 20, 28, 38])
	ok("vies : 5, 3, 3, 2", r.map(func(x): return x.vies) == [5, 3, 3, 2])
	ok("reprises : 4, 2, 1, 0", r.map(func(x): return x.reprises) == [4, 2, 1, 0])
	ok("ennemis de plus en plus solides", r[0].pv < r[1].pv and r[1].pv < r[2].pv and r[2].pv < r[3].pv)
	ok("élites : aucune en Facile, de plus en plus ensuite", r[0].elites == 0 and r[1].elites < r[2].elites and r[2].elites < r[3].elites)
	ok("élites dès le niveau 1 à partir de Difficile", r[1].elites_1 == 0 and r[2].elites_1 > 0)
	ok("boss : 77, 110, 138, 165", r.map(func(x): return x.boss_max) == [77, 110, 138, 165])
	# Cauchemar : game over sans reprise
	Partie.niveau_actuel = 0
	await ouvrir(0)
	n.vies = 1
	j.invulnerable = 0.0
	j.prendre_degats(999)
	await att(100)
	var textes: Array = n.hud._panneau.find_children("*", "Button", true, false).map(func(b): return b.text)
	ok("Cauchemar : pas de reprise proposée", n.fini and textes.size() == 2)
	n.free()
	# Sauvegarde
	Partie.sauvegarder()
	Partie.difficulte = 0
	Partie.charger()
	ok("difficulté gardée après redémarrage", Partie.difficulte == 3)
	# Menu
	Partie.difficulte = 1
	if d:
		get_window().size = Vector2i(1280, 720)
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	add_child(m)
	await att(3)
	_bouton(m, "Jouer").pressed.emit()
	await att(3)
	ok("nouvelle partie : on choisit d'abord", _bouton(m, "Cauchemar") != null and _bouton(m, "> Normal <") != null)
	await _photo(d, "d_choix")
	m.reglages()
	await att(3)
	await _photo(d, "d_reglages")
	_bouton(m, "Difficulté : Normal").pressed.emit()
	await att(3)
	_bouton(m, "Difficile").pressed.emit()
	await att(3)
	ok("changée dans les réglages", Partie.difficulte == 2 and _bouton(m, "Difficulté : Difficile") != null)
	Partie.debloques = 3
	Partie.etoiles = {0: 2, 1: 3}
	m.accueil()
	await att(3)
	await _photo(d, "d_accueil")
	m.free()
	if d:
		Partie.niveau_actuel = 0
		await ouvrir(0)
		await att(150)
		n.hud.pause()
		await _photo(d, "d_pause")
		get_tree().paused = false
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func _elites() -> int:
	return n.get_node("Ennemis").get_children().filter(func(e): return e.elite).size()

func _bouton(m: Node, texte: String) -> Button:
	for b in m.find_children("*", "Button", true, false):
		if b.text == texte and not b.is_queued_for_deletion() and m._page.is_ancestor_of(b):
			return b
	return null

func _photo(d: String, nom: String) -> void:
	if d == "":
		return
	for k in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [d, nom])
