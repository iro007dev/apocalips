extends "res://jeu/tests/verifications.gd"
## Vérifie les animations de saut, salto, atterrissage et échelle ; avec « -- dossier », les photographie.
var d := ""
var vues := {}

func _ready() -> void:
	Partie.chemin_sauvegarde = "user://essai_mouv.cfg"
	Partie.cinematiques = false
	if OS.get_cmdline_user_args():
		d = OS.get_cmdline_user_args()[0]
		get_window().size = Vector2i(1280, 720)
	Partie.niveau_actuel = 0
	await ouvrir(0)
	var base := j.visuel.position
	Input.action_press("move_right")
	Input.action_press("sauter")
	for k in 90:
		await att()
		vues[j.anim.animation] = true
		if k in [8, 18]:
			await photo("m%02d" % k)
		if k == 22:
			Input.action_release("sauter")
		if k == 24:
			Input.action_press("sauter")
		if k in [30, 36]:
			await photo("m%02d" % k)
		if k > 30 and j.velocity.y > 260 and not vues.has(&"photo_chute"):
			vues[&"photo_chute"] = true
			await photo("m_chute")
		if k == 40:
			Input.action_release("move_right")
		if k > 40 and j.is_on_floor():
			await att()
			await photo("m_sol")
			vues[j.anim.animation] = true
			break
	Input.action_release("sauter")
	Input.action_release("move_right")
	await att(40)
	for a in [&"montee", &"sommet", &"boule", &"chute", &"atterrissage"]:
		ok("animation « %s »" % a, vues.has(a))
	ok("dessin droit et à sa taille après le salto", is_zero_approx(j.visuel.rotation) and j.visuel.position.distance_to(base) < 0.1 and j.visuel.scale.distance_to(Vector2(j.regard, 1)) < 0.02)
	Input.action_press("sauter")
	await att(6)
	Input.action_press("tirer")
	await att(6)
	ok("tir en l'air : pose dédiée", j.anim.animation == &"tir_montee")
	await photo("m_tir")
	Input.action_release("sauter")
	Input.action_release("tirer")
	await att(60)
	# --- reculer en tirant ---
	for e in n.get_node("Ennemis").get_children():
		e.free()
	j.reapparaitre(n.point_reapparition + Vector2(400, 0))
	await att(20)
	Input.action_press("move_right")
	await att(6)
	Input.action_release("move_right")
	Input.action_press("tirer")
	await att(6)
	Input.action_press("move_left")
	var x0 := j.global_position.x
	var pas := {}
	for k in 30:
		await att()
		if k > 8:
			pas[j.anim.frame] = true
		if k in [14, 20, 26]:
			await photo("m_recul%d" % k)
	ok("recul : le soldat recule", j.global_position.x < x0 - 50)
	ok("recul : il regarde toujours devant", j.regard == 1.0 and j.visuel.scale.x > 0)
	ok("recul : plus lent que la course", is_equal_approx(j.velocity.x, -j.vitesse_recul))
	ok("recul : animation dédiée", j.anim.animation == &"recul_tir" and pas.size() >= 3)
	var balles := get_tree().root.find_children("*", "Area2D", true, false).filter(func(q): return q.scene_file_path.ends_with("balle.tscn") and q.direction.x > 0)
	ok("recul : les balles partent devant", balles.size() > 0)
	Input.action_press("esquive")
	await att(5)
	Input.action_release("esquive")
	print("    roulade : vitesse %.0f, regard %d" % [j.velocity.x, j.regard])
	ok("recul : la roulade part en arrière", j.velocity.x < -400)
	await att(24)
	ok("recul : regard repris après la roulade", j.regard == 1.0)
	Input.action_release("tirer")
	await att(3)
	ok("tir relâché : il se retourne", j.regard == -1.0)
	Input.action_press("tirer")
	await att(10)
	print("    course : x %.0f, vitesse %.0f, %s" % [j.global_position.x, j.velocity.x, j.anim.animation])
	ok("tir en courant : toujours vers l'avant", j.regard == -1.0 and j.anim.animation == &"course")
	Input.action_release("tirer")
	Input.action_release("move_left")
	await att(30)
	var c := Vector2i(-1, -1)
	for q in n.echelles.get_used_cells():
		if q.y > c.y:
			c = q
	j.global_position = Vector2((c.x + 0.5) * 64, (c.y + 1) * 64 - 4)
	await att(10)
	Input.action_press("move_up")
	var images := {}
	for k in 60:
		await att()
		if j.sur_echelle:
			images[j.anim.frame] = true
		if k in [24, 34]:
			await photo("m_ech%d" % k)
	Input.action_release("move_up")
	ok("échelle : toutes les images défilent", images.size() == 8 and j.anim.animation == &"echelle")
	await att(3)
	var f := j.anim.frame
	await att(20)
	ok("échelle : immobile quand on s'arrête", j.sur_echelle and j.anim.frame == f)
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func photo(nom: String) -> void:
	if d == "":
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var p := j.get_global_transform_with_canvas().origin * (im.get_width() / get_viewport().get_visible_rect().size.x)
	im.get_region(Rect2i(int(p.x) - 130, int(p.y) - 170, 260, 220)).save_png("%s/%s.png" % [d, nom])
