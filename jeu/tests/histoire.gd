extends Node
## Déroule toutes les cinématiques et la scène du boss. Avec « -- dossier » : une photo par plan.
var echecs := 0

func ok(nom: String, vrai: bool) -> void:
	print(("  ok     " if vrai else "  ECHEC  ") + nom)
	echecs += 0 if vrai else 1

func _ready() -> void:
	var d := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""
	Partie.chemin_sauvegarde = "user://essai_histoire.cfg"
	if d:
		get_window().size = Vector2i(1280, 720)
	for i in Partie.NIVEAUX.size():
		Partie.etoiles[i] = 3
	var choix := OS.get_cmdline_user_args()[1].split(",") if OS.get_cmdline_user_args().size() > 1 else PackedStringArray(Histoire.ORDRE + ["boss"])
	for nom in Histoire.ORDRE:
		if not nom in choix:
			continue
		var c: Control = load(Partie.CINEMATIQUE).instantiate()
		c.nom = nom
		var fini := [false]
		c.finie.connect(func(): fini[0] = true)
		add_child(c)
		var vus := 0
		var dernier := {}
		var depuis := 0
		for k in 9000:
			await get_tree().process_frame
			if c.plan != dernier:
				dernier = c.plan
				vus += 1
				depuis = 0
			depuis += 1
			if depuis == 200 and d:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/h_%s_%d.png" % [d, nom, vus])
			if depuis > 210 and k % 6 == 0:
				c._boite.avancer()
			var choix_final: Node = c.find_child("Choix", true, false)
			if choix_final and k % 60 == 0 and not choix_final.is_queued_for_deletion():
				choix_final.find_child("reveil", true, false).pressed.emit()
			if fini[0]:
				break
		if nom == "fin":  # la fin choisie s'enchaîne
			vus -= Histoire.plans("fin_reveil").size()
		ok("cinématique « %s » : %d plans" % [nom, vus], fini[0] and vus == Histoire.plans(nom).size())
		c.free()
	if not "boss" in choix:
		print("RESULTAT : %d échec(s)" % echecs)
		get_tree().quit(1 if echecs else 0)
		return
	# Bouton « Passer »
	var p: Control = load(Partie.CINEMATIQUE).instantiate()
	p.nom = "intro"
	var passee := [false]
	p.finie.connect(func(): passee[0] = true)
	add_child(p)
	await get_tree().create_timer(1.0).timeout
	p._boite.get_node("Passer").pressed.emit()
	await get_tree().create_timer(1.0).timeout
	ok("bouton Passer", passee[0])
	p.free()
	# Présentation du boss
	Partie.niveau_actuel = 5
	var n: Niveau = load(Partie.NIVEAUX[5].scene).instantiate()
	add_child(n)
	n.joueur.global_position = n.boss.global_position + Vector2(-420, -4)
	await get_tree().create_timer(0.6).timeout
	n.commencer_boss()
	await get_tree().create_timer(1.6).timeout
	ok("boss : le jeu attend pendant le dialogue", get_tree().paused and not n.boss.eveille)
	if d:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(d + "/h_boss.png")
	for k in 40:
		if n.hud._boite:
			n.hud._boite.avancer()
		await get_tree().create_timer(0.06).timeout
	await get_tree().create_timer(1.0).timeout
	ok("boss : le combat démarre ensuite", not get_tree().paused and n.boss.eveille and n.hud._boite == null)
	n.joueur.vie = 45
	n.joueur.invulnerable = 0
	n.joueur.prendre_degats(20)
	await get_tree().create_timer(0.25).timeout
	if d:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(d + "/h_vie.png")
	n.vies = 1
	n.joueur.invulnerable = 0
	n.joueur.prendre_degats(999)
	await get_tree().create_timer(3.4).timeout
	ok("game over affiché", n.fini and n.hud._ombre.visible)
	if d:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(d + "/h_gameover.png")
	print("RESULTAT : %d échec(s)" % echecs)
	get_tree().quit(1 if echecs else 0)
