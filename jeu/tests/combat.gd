extends "res://jeu/tests/verifications.gd"
## Vérifie le système de combat : armes, recharge, baïonnette, esquive, fureur, garde, bond, boss.

func _ready() -> void:
	Partie.chemin_sauvegarde = "user://essai_combat.cfg"
	Partie.cinematiques = false
	Partie.effacer_progression()
	Partie.niveau_actuel = 0
	await _armes()
	await _corps_a_corps()
	await _tactiques()
	await _elite_et_boss()
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func replacer() -> void:
	for e in n.get_node("Ennemis").get_children():
		if e.name != "Boss":
			e.free()
	for t in get_tree().get_nodes_in_group("tirs_ennemis"):
		t.free()
	j.global_position = n.point_reapparition
	j.velocity = Vector2.ZERO
	j.regard = 1.0
	j.vie = 100
	j.invulnerable = 0
	j._attente_esquive = 0
	j._attente_frappe = 0
	j._suite_coup = 0
	await att(12)

func _armes() -> void:
	await ouvrir(0)
	Input.action_press("tirer")
	for k in 400:
		await att()
		if j._recharge > 0:
			break
	ok("chargeur vide = recharge automatique", j.chargeur == 0 and j._recharge > 0)
	await att(70)
	Input.action_release("tirer")
	ok("fusil rechargé et reparti", j.chargeur > 15)
	await taper("arme")
	ok("fusil à pompe en main", j.arme == 1 and j.munitions[1] == 10)
	var z := ennemi("zombie_homme", 90)
	await att(8)
	await taper("tirer")
	await att(10)
	print("    cartouches %d, zombie %s" % [j.munitions[1], z.vie if is_instance_valid(z) else "mort"])
	ok("pompe : dégâts lourds de près", j.munitions[1] == 9 and (not is_instance_valid(z) or z.vie <= 0))
	await replacer()
	z = ennemi("zombie_homme", 420)
	z.portee_vue = 0
	await att(20)
	await taper("tirer")
	await att(15)
	ok("pompe : sans effet de loin", z.vie == z._vie_depart)
	j.munitions[1] = 0
	await att(40)
	await taper("tirer")
	ok("plus de cartouches = retour au fusil", j.arme == 0)
	ok("munitions ramassables", j.ajouter_munitions() and j.munitions[1] == 6)
	await replacer()
	j.equiper(2)
	j._choisir(2)
	var a := ennemi("zombie_homme", 150)
	var b := ennemi("zombie_homme", 210)
	await att(12)
	await taper("tirer")
	await att(30)
	ok("plasma : traverse deux ennemis", not (is_instance_valid(a) and a.vivant) and not (is_instance_valid(b) and b.vivant))
	await replacer()
	j._choisir(0)
	j.chargeur = 24
	z = ennemi("zombie_homme", 200)
	z.set_physics_process(false)
	z.global_position.y -= 95
	await att(12)
	Input.action_press("tirer")
	await att(60)
	Input.action_release("tirer")
	ok("visée assistée vers le haut", not is_instance_valid(z) or z.vie < z._vie_depart)
	await replacer()

func _corps_a_corps() -> void:
	var z := ennemi("robot_fantassin", 45)
	z.vie = 40
	z.set_physics_process(false)
	await att(4)
	for k in 3:
		await taper("frappe", 2)
		await att(14)
	ok("trois coups enchaînés : 2 + 2 + 4", z.vie == 32 and n.combo >= 3)
	await replacer()
	z = ennemi("zombie_homme", 45)
	z.vie = 40
	var x := z.global_position.x
	await att(4)
	j._coup = 1
	j._suite_coup = 0.5
	await taper("frappe", 2)
	await att(25)
	ok("le troisième coup projette", z.global_position.x > x + 50)
	await replacer()
	z = ennemi("robot_fantassin", 300)
	z.vie = 40
	var renvoye := false
	for k in 500:
		await att()
		for t in get_tree().get_nodes_in_group("tirs_ennemis"):
			if absf(t.global_position.x - j.global_position.x) < 70 and j._attente_frappe <= 0:
				await taper("frappe", 1)
				renvoye = true
		if renvoye:
			break
	await att(50)
	ok("baïonnette : tir renvoyé au robot", renvoye and z.vie <= 36 and j.vie == 100)
	await replacer()
	x = j.global_position.x
	await taper("esquive", 2)
	ok("esquive : intouchable", j._esquive > 0)
	j.fureur = 10
	var avant := j.fureur
	j.prendre_degats(1, j.global_position + Vector2(20, 0))
	ok("esquive parfaite : pas de dégât, bonus", j.vie == 100 and j.fureur > avant)
	await att(40)
	ok("esquive : distance et repos droit", j.global_position.x - x > 110 and is_zero_approx(j.visuel.rotation))
	j.prendre_degats(1, j.global_position + Vector2(20, 0))
	ok("après l'esquive on est de nouveau vulnérable", j.vie == 99)
	await replacer()
	for k in 60:
		await get_tree().process_frame
	j.fureur = 60
	await taper("fureur")
	ok("fureur impossible si la jauge n'est pas pleine", j.en_fureur <= 0)
	j.gagner_fureur(100)
	j.vie = 60
	await taper("fureur")
	var c := j.chargeur
	Input.action_press("tirer")
	await att(60)
	Input.action_release("tirer")
	ok("fureur : soin, tirs gratuits", j.en_fureur > 0 and j.vie == 80 and j.chargeur == c)
	await att(330)
	ok("fureur terminée, jauge vide", j.en_fureur <= 0 and j.fureur < 5)

func _tactiques() -> void:
	await replacer()
	j.chargeur = 24
	var r := ennemi("robot_lame", 330)
	var pv := r.vie
	await att(6)
	Input.action_press("tirer")
	for k in 100:
		await att()
		if r.garde < r.garde_max:
			break
	ok("robot-lame : pare les balles de face", r.vie == pv and r.garde < r.garde_max)
	for k in 120:
		await att()
		if r.sonne > 0:
			break
	Input.action_release("tirer")
	ok("robot-lame : garde brisée = sonné", r.garde == 0 and r.sonne > 0)
	await replacer()
	r = ennemi("robot_lame", 45)
	await att(3)
	await taper("frappe")
	ok("baïonnette brise la garde d'un coup", r.garde == 0 and r.vie < pv)
	await replacer()
	var s := ennemi("zombie_sauvage", 190)
	var bond := false
	for k in 150:
		await att()
		bond = bond or s._en_bond
		if j.vie < 100:
			break
	ok("zombie sauvage : bondit et blesse", bond and j.vie < 100)
	await replacer()
	var f := ennemi("robot_fantassin", 340)
	var tirs := 0
	for k in 240:
		await att()
		tirs = maxi(tirs, get_tree().get_nodes_in_group("tirs_ennemis").size())
	ok("robot fantassin : tire en rafale", tirs >= 2)
	f.free()

func _elite_et_boss() -> void:
	Partie.niveau_actuel = 3
	await ouvrir(3, false)
	var elites := 0
	for e in n.get_node("Ennemis").get_children():
		elites += 1 if e.elite else 0
	print("    élites au niveau 4 : %d sur %d ennemis" % [elites, n.get_node("Ennemis").get_child_count()])
	ok("des élites à partir du niveau 3", elites > 0 and elites < n.get_node("Ennemis").get_child_count())
	Partie.niveau_actuel = 5
	await ouvrir(5)
	var b := n.boss
	n.commencer_boss()
	j.global_position = b.global_position + Vector2(-330, -4)
	var onde := false
	var sonne := false
	for k in 2400:
		await att()
		j.vie = 100
		for o in b.get_parent().get_children():
			onde = onde or o.get_script() == preload("res://jeu/scripts/onde_choc.gd")
		if b._charge > 0:  # on saute par-dessus la charge
			j.invulnerable = 0.2
			b._touche_charge = false
			j.global_position.y = b.global_position.y - 230
		if b.sonne > 0:
			sonne = true
			break
	ok("boss : charge ratée = sonné", sonne)
	var v := b.vie
	b.prendre_degats(3)
	ok("boss sonné : dégâts doublés", v - b.vie == 6)
	for k in 1500:
		if onde:
			break
		await att()
		j.vie = 100
		for o in b.get_parent().get_children():
			onde = onde or o.get_script() == preload("res://jeu/scripts/onde_choc.gd")
	ok("boss : onde de choc", onde)
	for k in 90:
		await get_tree().process_frame
	ok("le temps est revenu à la normale", is_equal_approx(Engine.time_scale, 1.0))
