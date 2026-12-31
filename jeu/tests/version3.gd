extends "res://jeu/tests/verifications.gd"
## Vérifie les nouveautés de la version 3.0.
##   godot --headless --fixed-fps 60 --path . res://jeu/tests/version3.tscn -- techniques   (ou : style, monde4, embuscade, mere, journaux)

func _ready() -> void:
	var choix := OS.get_cmdline_user_args()
	Partie.chemin_sauvegarde = "user://essai_v3_%d.cfg" % OS.get_process_id()
	Partie.cinematiques = false
	Partie.effacer_progression()
	for t in ["techniques", "style", "monde4", "embuscade", "mere", "journaux"]:
		if choix.is_empty() or t in choix:
			await call("_essai_" + t)
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func remettre() -> void:
	for e in n.get_node("Ennemis").get_children():
		if e.name != "Boss":
			e.free()
	get_tree().call_group("tirs_ennemis", "free")
	j.tech.annuler()
	j.tech.attente_harpon = 0.0
	j.tech._depuis_frappe = 9.0
	j.global_position = n.point_reapparition
	j.velocity = Vector2.ZERO
	j.regard = 1.0
	j.vie = 100
	j.invulnerable = 0.0
	j._esquive = 0.0
	j._attente_esquive = 0.0
	j._attente_frappe = 0.0
	j._suite_coup = 0.0
	await att(14)

func cible(nom: String, dx: float, pv := 60) -> Ennemi:
	var e := ennemi(nom, dx)
	e.vie = pv
	e._vie_depart = pv
	e._attente = 99.0
	await att(3)
	return e

func _essai_techniques() -> void:
	await ouvrir(0)
	await remettre()
	# Coup montant, en gardant la lame appuyée
	var z := await cible("zombie_homme", 45)
	Input.action_press("frappe")
	await att(28)
	Input.action_release("frappe")
	ok("lame maintenue : l'ennemi décolle", z.suspendu > 0.0 and z.global_position.y < j.derniere_position_sure.y - 40.0 and j.velocity.y < 100.0 and not j.is_on_floor())
	var pv := z.vie
	j.global_position = z.global_position + Vector2(-40, 0)
	j._attente_frappe = 0.0
	await taper("frappe", 2)
	await att(3)
	ok("on continue à frapper en l'air", z.vie < pv and z._jongle > 0)
	await remettre()
	# Plongeon
	z = await cible("zombie_homme", 60)
	var y := z.vie
	j.global_position.y -= 230.0
	await att(2)
	Input.action_press("move_down")
	await taper("frappe", 2)
	ok("bas + lame en l'air : plongeon", j.tech.etat == &"plongeon")
	await att(30)
	Input.action_release("move_down")
	ok("le plongeon touche autour et s'arrête au sol", z.vie < y and j.tech.etat == &"" and j.is_on_floor())
	await remettre()
	# Fente
	z = await cible("zombie_homme", 120)
	var z2 := await cible("zombie_femme", 175)
	await taper("esquive", 2)
	await taper("frappe", 2)
	ok("lame pendant l'esquive : fente", j.tech.etat == &"fente")
	j.prendre_degats(10, j.global_position + Vector2(10, 0))
	await att(20)
	ok("la fente traverse deux ennemis sans être touché", z.vie < 60 and z2.vie < 60 and j.vie == 100 and j.global_position.x > z2.global_position.x - 40.0)
	await remettre()
	# Exécution, trois mises en scène
	for k in 3:
		z = await cible("robot_lame", 60, 40)
		z.garde = 0
		z.sonne = 3.0
		z._etourdi = 3.0
		await att(2)
		ok("sonné = achevable", z.achevable())
		j.vie = 50
		await taper("frappe", 2)
		ok("exécution n°%d lancée" % (k + 1), j.tech.etat == &"execution")
		await att(60)
		ok("il est mort, le soldat reprend de la vie", (not is_instance_valid(z) or not z.vivant) and j.vie >= 62 and j.tech.etat == &"")
		await remettre()
	# Contre
	z = await cible("zombie_homme", 45)
	await taper("frappe", 2)
	j.prendre_degats(20, z.global_position)
	ok("coup reçu juste après la lame : contré", j.vie == 100 and z.sonne > 0.0)
	await remettre()
	z = await cible("zombie_homme", 45)
	for k in 4:  # marteler ne protège pas
		await taper("frappe", 1)
		await att(13)
	await taper("frappe", 1)
	j.invulnerable = 0.0
	j.prendre_degats(20, z.global_position)
	ok("marteler la lame ne contre pas", j.vie < 100)
	await remettre()
	# Harpon : léger, lourd, vide
	z = await cible("zombie_homme", 300)
	await taper("harpon", 2)
	ok("le harpon accroche", j.tech.etat == &"harpon")
	await att(30)
	ok("l'ennemi arrive à portée de lame (%d px)" % int(absf(z.global_position.x - j.global_position.x)), absf(z.global_position.x - j.global_position.x) < 90.0 and j.tech.etat == &"")
	await remettre()
	var t: Ennemi = load("res://jeu/scenes/tourelle.tscn").instantiate()
	t.position = j.position + Vector2(170, -200)
	n.get_node("Ennemis").add_child(t)
	t._attente = 99.0
	await att(3)
	var tv := t.vie
	Input.action_press("move_up")
	await att(1)
	await taper("harpon", 2)
	Input.action_release("move_up")
	await att(34)
	ok("le harpon monte jusqu'à la tourelle et la frappe", t.vie < tv and j.tech.etat == &"")
	await remettre()
	var a: Node2D = load("res://jeu/scenes/ancre.tscn").instantiate()
	a.position = j.position + Vector2(230, -210)
	n.add_child(a)
	await att(2)
	var haut := j.global_position.y
	await taper("harpon", 2)
	for k in 40:
		await att()
		haut = minf(haut, j.global_position.y)
	ok("l'anneau propulse le soldat vers le haut", haut < n.point_reapparition.y - 190.0)
	a.free()
	await remettre()
	await taper("harpon", 2)
	ok("harpon dans le vide : rien de grave, il revient vite", j.tech.etat == &"" and j.tech.attente_harpon < 0.5)
	# Déluge
	await remettre()
	z = await cible("zombie_homme", 260, 7)
	z2 = await cible("robot_fantassin", -330, 60)
	j.gagner_fureur(100.0)
	await taper("fureur", 2)
	await att(30)
	await taper("fureur", 2)
	await att(4)
	ok("Déluge : tout l'écran est frappé, la fureur est finie", (not is_instance_valid(z) or not z.vivant) and z2.vie < 60 and j.en_fureur <= 0.0 and j.fureur < 30.0)
	# Meute
	await remettre()
	var m1 := ennemi("zombie_homme", 340)
	var m2 := ennemi("zombie_homme", 600)
	await att(40)
	ok("la meute se prévient", m1._alerte and m2._eveil > 0.0 or m2._alerte)
	for k in 80:
		await get_tree().process_frame
	ok("le temps et la caméra reviennent à la normale", is_equal_approx(Engine.time_scale, 1.0) and n.camera.zoom.x < 1.35)

func _essai_style() -> void:
	await ouvrir(0)
	await remettre()
	for k in 6:
		n.noter_style(&"balle", 9.0)
	var repete := n.style
	n.style = 0.0
	n._derniers_genres.clear()
	for g in [&"balle", &"lame", &"montant", &"fente", &"plongeon", &"harpon"]:
		n.noter_style(g, 9.0)
	ok("varier rapporte plus que répéter (%d contre %d)" % [n.style, repete], n.style > repete * 1.3)
	n.noter_style(&"execution", 400.0)
	ok("rang maximal affiché", n.rang == Niveau.RANGS.size() - 1 and n.hud._t_rang.text == "Ω" and n.hud._bloc_combo.modulate.a > 0.9)
	var avant := n.style
	j.prendre_degats(5, j.global_position + Vector2(20, 0))
	ok("un coup reçu coûte cher", n.style < avant * 0.6)
	await att(60 * 30)
	ok("le style retombe tout seul", n.rang == 0 and n.meilleur_rang == Niveau.RANGS.size() - 1)
	n.pieces = 0
	n.gagner()
	ok("prime de style et rang gardé", Partie.pieces == n.meilleur_rang * 4 and Partie.rangs[0] == n.meilleur_rang)
	Partie.charger()
	ok("rang relu dans la sauvegarde", Partie.rangs.get(0, 0) == n.meilleur_rang)

func _essai_monde4() -> void:
	Partie.niveau_actuel = 9
	await ouvrir(9)
	await remettre()
	var p: Passager = await cible("passager", 160, 6)
	p.prendre_degats(6, j.global_position, &"balle")
	ok("passager abattu : couché, pas mort", p.a_terre() and not p.vivant)
	await att(150)
	ok("il se relève une fois", p.vivant and p.vie > 0 and not p.a_terre())
	p.prendre_degats(50, j.global_position, &"balle")
	ok("la deuxième fois, il reste à terre", not p.vivant and not p.a_terre())
	await remettre()
	p = await cible("passager", 45, 6)
	p.prendre_degats(6, j.global_position, &"balle")
	await att(20)
	var tues := n.tues
	await taper("frappe", 2)
	await att(4)
	ok("achevé au sol à la lame", not p.a_terre() and not p.vivant and n.tues == tues + 1)
	await remettre()
	p = await cible("passager", 160, 6)
	p.prendre_degats(12, j.global_position, &"explosion")
	ok("une explosion le tue net", not p.vivant and not p.a_terre())
	await remettre()
	var t: Ennemi = load("res://jeu/scenes/tourelle.tscn").instantiate()
	t.position = j.position + Vector2(150, -260)
	n.get_node("Ennemis").add_child(t)
	for k in 420:
		await att()
		if j.vie < 100:
			break
	ok("la tourelle vise et touche un soldat immobile", j.vie < 100)
	await remettre()
	var l: Node2D = load("res://jeu/scenes/laser.tscn").instantiate()
	l.position = j.position + Vector2(0, 0)
	l.decalage = 1.7
	n.add_child(l)
	await att(30)
	ok("laser éteint : rien", j.vie == 100)
	await att(75)
	ok("laser allumé : brûlure", j.vie < 100)
	l.free()
	await remettre()
	var d: Node2D = load("res://jeu/scenes/porte.tscn").instantiate()
	d.position = j.position + Vector2(200, 4)
	n.add_child(d)
	await att(5)
	ok("porte fermée au départ", d.collision_layer == 8 and not d.ouverte)
	Input.action_press("move_right")
	await att(130)
	Input.action_release("move_right")
	ok("elle s'ouvre et on passe", d.ouverte and j.global_position.x > d.position.x + 20.0)
	var amb := n.get_node("Ambiance")
	ok("tempête de cendres au niveau 10", amb.meteo == "cendres")
	var fort := 0.0
	for k in 60 * 22:
		await att()
		fort = maxf(fort, amb.tempete)
	ok("elle se lève et retombe", fort > 0.9)

func _essai_embuscade() -> void:
	for i in Embuscade.PLACES:
		Partie.niveau_actuel = i
		await ouvrir(i)
		var e: Embuscade = n.get_node("Embuscade")
		var sol := true
		for c in [-e.demi + 1, 0, e.demi - 1]:
			sol = sol and absf(n.sol_colonne(int(e.position.x / 64.0) + c) - e.position.y) < 1.0
		j.global_position = e.global_position + Vector2(0, -6)
		await att(5)
		var ferme := e.active and e._murs.size() == 2
		var vus := 0
		for k in 60 * 60:
			await att()
			j.vie = 100
			for x in e._miens:
				if is_instance_valid(x) and x.vivant and k % 25 == 0:
					vus += 1
					x.prendre_degats(99, j.global_position, &"explosion")
			if e.finie:
				break
		ok("niveau %d : embuscade sur sol plat, fermée, vaincue (%d ennemis), rouverte" % [i + 1, vus], sol and ferme and e.finie and e._murs.is_empty() and e._duree < Embuscade.SECURITE)
	# Mourir dedans la remet à zéro
	await ouvrir(0)
	var f: Embuscade = n.get_node("Embuscade")
	j.global_position = f.global_position + Vector2(0, -6)
	await att(90)
	j.invulnerable = 0.0
	j.prendre_degats(999)
	await att(110)
	ok("mort dans l'embuscade : elle se range et pourra recommencer", not f.active and not f.finie and f._murs.is_empty() and j.actif and n.get_node("Ennemis").get_child_count() == 0)

func _essai_mere() -> void:
	Partie.niveau_actuel = 11
	await ouvrir(11)
	var b: BossMere = n.boss
	j.global_position = Vector2(b.global_position.x - 330, b._sol_y - 4)
	n.commencer_boss()
	ok("MÈRE se réveille", b.eveille and n.hud._t_boss.text == "MÈRE")
	var etats := {}
	var coups := 0
	for k in 2400:
		await att()
		etats[b._etat] = true
		if j.vie < 100:
			coups += 1
			j.vie = 100
			j.invulnerable = 0.0
	ok("éventail, colonnes, balayage, surchauffe", [&"eventail", &"colonnes_feu", &"balaye", &"surchauffe"].all(func(e): return etats.has(e)))
	ok("elle blesse un soldat immobile (%d fois)" % coups, coups >= 4)
	j.invulnerable = 0.0
	j.prendre_degats(999)
	await att(110)
	ok("mort : elle se rendort entière", not b.eveille and b.vie == b._vie_max and b.phase == 0 and j.actif)
	n.commencer_boss()
	j.global_position = Vector2(b.global_position.x - 330, b._sol_y - 4)
	var debut := n.duree
	var phases := {}
	var renforts := 0
	Input.action_press("tirer")
	for k in 60 * 170:
		await att()
		phases[b.phase] = true
		j.vie = 100
		renforts = maxi(renforts, get_tree().get_nodes_in_group("renforts").size())
		if not b.vivant:
			break
		if absf(b.global_position.x - j.global_position.x) < 230.0:
			j.global_position.x = b.global_position.x - 330.0 if b.global_position.x > b._origine_x else b.global_position.x + 330.0
		j.regard = signf(b.global_position.x - j.global_position.x)
	Input.action_release("tirer")
	ok("vaincue au fusil seul, en trois phases (%.0f s), renforts %d" % [n.duree - debut, renforts], not b.vivant and phases.size() == 3 and renforts > 0)
	await att(200)
	var cles := n.objets.get_children().filter(func(o): return o is Ramassable and o.genre == Ramassable.Genre.CLE)
	ok("la carte tombe au sol", cles.size() == 1 and absf(cles[0].global_position.y - b._sol_y if is_instance_valid(b) else 50.0) < 90.0)
	n.gagner()
	await att(90)
	ok("écran de victoire", n.hud._panneau.find_children("*", "Label", true, false).any(func(l): return l.text == "MÈRE EST TOMBÉE"))

func _essai_journaux() -> void:
	ok("12 journaux, 12 places, 36 plaques", Histoire.JOURNAUX.size() == 12 and Histoire.PLACES_JOURNAUX.size() == 12 and Histoire.PLAQUES.size() == Partie.NIVEAUX.size() * 3)
	for i in Partie.NIVEAUX.size():
		Partie.niveau_actuel = i
		await ouvrir(i)
		var o: Journal = n.get_node("Journal")
		var libre := n.terrain.get_cell_source_id(n._case(o.position)) == -1 and n.pieges.get_cell_source_id(n._case(o.position)) == -1
		j.global_position = o.position + Vector2(0, 20)
		await att(6)
		ok("niveau %d : journal posé à l'air libre et ramassé" % (i + 1), libre and Partie.journaux.has(i))
	Partie.charger()
	ok("gardés dans la sauvegarde", Partie.journaux.size() == 12)
	await ouvrir(3)
	ok("un journal déjà trouvé ne revient pas", n.get_node_or_null("Journal") == null)
	n.free()
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	add_child(m)
	await att(3)
	m.journaux()
	await att(2)
	var b: Array = m.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("12."))
	b[0].pressed.emit()
	ok("on les relit au menu", m.find_children("*", "Label", true, false).any(func(l): return "Protéger les passagers" in l.text))
	# Une partie finie avant la 3.0 reprend au monde 4
	Partie.debloques = 9
	Partie.etoiles = {8: 1}
	Partie.sauvegarder()
	Partie.charger()
	ok("ancienne partie finie : le niveau 10 s'ouvre", Partie.debloques == 10)
	ok("cinématiques : vers9 ouverte, la fin non", Partie.histoire_ouverte("vers9") and not Partie.histoire_ouverte("fin") and not Partie.histoire_ouverte("fin_reveil"))
