extends "res://jeu/tests/verifications.gd"
## Vérifie les nouveautés de la version 2.0 : atelier, survie, drone, zombie instable, Faucheur, sauvegarde.
##   godot --headless --fixed-fps 60 --path . res://jeu/tests/version2.tscn -- atelier   (ou : ennemis, survie, faucheur)

func _ready() -> void:
	var choix := OS.get_cmdline_user_args()
	Partie.chemin_sauvegarde = "user://essai_v2_%d.cfg" % OS.get_process_id()
	Partie.cinematiques = false
	Partie.effacer_progression()
	for t in ["atelier", "ennemis", "survie", "faucheur"]:
		if choix.is_empty() or t in choix:
			await call("_essai_" + t)
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func _balles() -> int:
	return n.get_children().filter(func(o): return o.has_method("renvoyer")).size()

func _essai_atelier() -> void:
	Partie.pieces = 29
	ok("pas assez de ferraille : refusé", not Atelier.acheter("gilet") and Partie.pieces == 29)
	Partie.pieces = 2000
	ok("achat : payé et gardé", Atelier.acheter("gilet") and Partie.pieces == 1970 and Atelier.niveau("gilet") == 1)
	for a in Atelier.LISTE:
		while Atelier.prix(a.id) > 0:
			Atelier.acheter(a.id)
	ok("maximum atteint : plus rien à vendre", Partie.ameliorations.values().all(func(x): return x == 3) and not Atelier.acheter("gilet") and Partie.pieces == 2000 - 8 * 230)
	Partie.pieces = 77
	Partie.sauvegarder()
	Partie.ameliorations = {}
	Partie.pieces = 0
	Partie.charger()
	ok("gardé après redémarrage", Atelier.niveau("fureur") == 3 and Partie.pieces == 77)
	Partie.niveau_actuel = 2
	await ouvrir(2)
	ok("gilet, chargeur, grenades appliqués", j.vie == 160 and j.vie_max == 160 and j.chargeur == 48 and j.grenades == 6 and j.grenades_max == 9)
	ok("barre de vie à la bonne échelle", n.hud._vie.maximum == 160 and n.hud._vie.vie == 160)
	j._choisir(1)
	j._attente_tir = 0.0
	var balles := _balles()
	j._tirer()
	ok("fusil à pompe : 13 plombs", _balles() - balles == 13)
	j.invulnerable = 0.0
	j.prendre_degats(999)
	await att(100)
	ok("réapparition avec la vie améliorée", j.vie == 160 and j.chargeur == 48)
	# Game over : la moitié de la ferraille est sauvée, une seule fois
	n.vies = 1
	n.pieces = 20
	Partie.pieces = 5
	j.invulnerable = 0.0
	j.prendre_degats(999)
	await att(100)
	n.hud._empocher(10)
	n.hud._empocher(10)
	ok("game over : la moitié est gardée, une seule fois", Partie.pieces == 15)
	# Ancienne sauvegarde, 6 niveaux finis
	n.free()
	get_tree().paused = false
	var f := ConfigFile.new()
	f.set_value("jeu", "debloques", 6)
	f.set_value("jeu", "etoiles", {0: 3, 5: 2})
	f.set_value("jeu", "pieces", 113)
	f.save(Partie.chemin_sauvegarde)
	Partie.charger()
	ok("ancienne sauvegarde finie : le niveau 7 s'ouvre", Partie.debloques == 7 and Partie.pieces == 113 and Partie.ameliorations.is_empty())
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	add_child(m)
	m.atelier()
	await att(2)
	m._page.find_child("lame", true, false).pressed.emit()
	await att(2)
	ok("achat depuis le menu", Atelier.niveau("lame") == 1 and Partie.pieces == 83)
	m.survie()
	await att(2)
	m.free()
	Partie.effacer_progression()
	ok("tout effacer efface aussi l'atelier", Partie.ameliorations.is_empty() and Partie.record_survie == 0)

func _essai_ennemis() -> void:
	Partie.niveau_actuel = 6
	await ouvrir(6)
	ok("neige et lampe dans le monde 3", n.enneige and j.visuel.has_node("Lampe"))
	# Drone
	var d := ennemi("drone", 300)
	d.position.y -= 160
	j.vie = 100
	for k in 420:
		await att()
		if j.vie < 100:
			break
	ok("drone : vole et blesse le joueur immobile", j.vie < 100 and d.global_position.y < j.global_position.y - 60)
	Input.action_press("tirer")
	for k in 700:
		await att()
		j.vie = 100
		if not is_instance_valid(d) or not d.vivant:
			break
		j.regard = signf(d.global_position.x - j.global_position.x)
	Input.action_release("tirer")
	ok("drone abattu au fusil", not is_instance_valid(d) or not d.vivant)
	await att(150)
	ok("le drone tombé disparaît", not is_instance_valid(d))
	for t in get_tree().get_nodes_in_group("tirs_ennemis"):
		t.free()
	# À chacun sa voix
	var voix := {}
	for nom in ["zombie_homme", "zombie_femme", "zombie_sauvage", "zombie_instable", "robot_fantassin", "robot_lame", "drone"]:
		var e := ennemi(nom, 600)
		voix[e._voix] = true
		for sorte in ["cri", "mal", "mort"]:
			var cle: String = e._voix + "_" + sorte
			for k in Sons.VARIANTES.get(cle, 0):
				if not ResourceLoader.exists("res://jeu/sons/%s_%d.wav" % [cle, k + 1]):
					ok("son %s_%d présent" % [cle, k + 1], false)
		ok("%s a sa propre voix" % nom, Sons.VARIANTES.has(e._voix + "_mort"))
		e.free()
	ok("sept voix différentes", voix.size() == 7)
	# Zombie instable
	j.vie = 100
	j.invulnerable = 0.0
	var z := ennemi("zombie_instable", 220)
	for k in 300:
		await att()
		if not is_instance_valid(z):
			break
	ok("zombie instable : court et explose", not is_instance_valid(z) and j.vie == 75)
	await att(80)
	j.vie = 100
	j.invulnerable = 0.0
	z = ennemi("zombie_instable", 330)
	var voisin := ennemi("zombie_homme", 370)
	voisin.vie = 4  # parfois renforcé (7) au hasard : il survivrait, et c'est normal
	z.prendre_degats(99, j.global_position)
	await att(50)
	ok("tué de loin : il emporte son voisin, pas le joueur", (not is_instance_valid(voisin) or not voisin.vivant) and j.vie == 100)

func _essai_survie() -> void:
	Partie.niveau_actuel = 8
	var s: Survie = load(Partie.SURVIE).instantiate()
	n = s
	add_child(s)
	j = s.joueur
	ok("une seule vie, toutes les armes", s.vies == 1 and j.disponibles == [true, true, true])
	ok("départ au sol, au centre", absf(j.global_position.x - s._milieu) < 5 and absf(j.global_position.y - s._sol_en(s._milieu)) < 10)
	s.vague = 0
	s._attente = 0.0
	for k in 60 * 12:  # il campe tout en haut : un drone vient le chercher avant la vague 5
		await att()
		j.vie = j.vie_max
		j.global_position = Vector2(s._milieu, s._sol_en(s._milieu) - 6 * 64.0)
		if s.get_node("Ennemis").get_children().any(func(e): return e is Drone):
			break
	ok("camper en hauteur attire un drone", s.vague == 1 and s.get_node("Ennemis").get_children().any(func(e): return e is Drone))
	j.global_position = s.point_reapparition
	var bosses := []
	var pire := 0
	var hors := 0
	for k in 60 * 60 * 8:
		await att()
		j.vie = j.vie_max
		pire = maxi(pire, s._vivants())
		if is_instance_valid(s.boss) and not s.boss.nom_boss in bosses:
			bosses.append(s.boss.nom_boss)
		if k % 20 == 0:
			for e in s.get_node("Ennemis").get_children():
				if e is Ennemi and e.vivant:
					if e.global_position.x < 0 or e.global_position.x > s.camera.limit_right:
						hors += 1
					if e is BossFaucheur:
						e.garde = 0
						e._reparaitre()
					e.prendre_degats(40, Vector2.INF, &"explosion")
		if s.vague >= 11:
			break
	ok("10 vagues d'affilée, record noté", s.vague >= 11 and Partie.record_survie >= 10)
	ok("aucun ennemi hors de l'arène", hors == 0)
	ok("les deux boss viennent (vagues 5 et 10)", bosses == ["LE DESTRUCTEUR", "LE FAUCHEUR"])
	ok("foule limitée (vu : %d ennemis au plus)" % pire, pire <= Survie.MAX_ENSEMBLE + 3)
	var avant := Partie.pieces
	var gagne := s.pieces
	j.invulnerable = 0.0
	j._esquive = 0.0
	j.prendre_degats(9999)
	await att(100)
	ok("fin : écran affiché, ferraille gardée (%d)" % s.pieces, s.fini and s.hud._ombre.visible and Partie.pieces >= avant + gagne and s.vagues_tenues() == 10)
	s.hud._atelier(s.hud._defaite_survie_retour)
	await att(3)
	s.hud._defaite_survie_retour()
	await att(3)
	s.free()
	n = null

func _essai_faucheur() -> void:
	Partie.niveau_actuel = 8
	await ouvrir(8)
	var b: BossFaucheur = n.boss
	j.global_position = b.global_position + Vector2(-400, 0)
	n.commencer_boss()
	ok("le Faucheur se réveille", b.eveille and n.hud._t_boss.text == "LE FAUCHEUR")
	# Joueur immobile : chaque attaque doit exister et toucher
	var etats := {}
	var coups := 0
	for k in 1500:
		await att()
		etats[b._etat] = true
		if j.vie < 100:
			coups += 1
			j.vie = 100
			j.invulnerable = 0.0
	ok("ruée, lames, téléportation et coup dans le dos", [&"ruee", &"lames", &"parti", &"coup"].all(func(e): return etats.has(e)))
	ok("il blesse le joueur immobile (%d fois)" % coups, coups >= 4)
	ok("il reste dans l'arène", absf(b.global_position.x - b._origine_x) <= b.demi_arene + 20.0)
	# Une lame renvoyée brise sa garde
	for k in 300:
		await att()
		j.vie = 100
		if not b._absent and b.sonne <= 0.0 and b.garde > 0:
			break
	b.prendre_degats(4, j.global_position, &"renvoi", 260.0)
	ok("lame renvoyée : garde brisée, sonné", b.garde == 0 and b.sonne > 0.0)
	j.invulnerable = 0.0
	j._esquive = 0.0
	j.prendre_degats(999)
	await att(110)
	ok("mort pendant le combat : il se rendort en entier", not b.eveille and b.vie == b._vie_max and b.visuel.visible and not b._absent and j.actif)
	n.commencer_boss()
	j.global_position = b.global_position + Vector2(-400, 0)
	var debut := n.duree
	Input.action_press("tirer")
	for k in 60 * 150:
		await att()
		j.vie = 100
		if not b.vivant:
			break
		j.regard = signf(b.global_position.x - j.global_position.x)
	Input.action_release("tirer")
	ok("vaincu au fusil seul (%.0f s)" % (n.duree - debut), not b.vivant)
	await att(200)
	ok("il lâche la carte, plus de renforts", n.objets.get_children().any(func(o): return o is Ramassable and o.genre == Ramassable.Genre.CLE) and get_tree().get_nodes_in_group("renforts").all(func(r): return not r.vivant))
	n.gagner()
	await att(90)
	ok("écran de victoire à son nom", n.hud._panneau.find_children("*", "Label", true, false).any(func(l): return l.text == "LE FAUCHEUR EST TOMBÉ"))
