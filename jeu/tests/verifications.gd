extends Node
## Vérifie combats, dégâts, réapparition, boss, commandes tactiles, pause et sauvegarde.
##   godot --headless --fixed-fps 60 --path . res://jeu/tests/verifications.tscn
var n: Niveau
var j: JoueurSoldat
var echecs := 0

func _ready() -> void:
	Partie.chemin_sauvegarde = "user://essai_verif.cfg"
	Partie.cinematiques = false
	Partie.effacer_progression()
	await _combat()
	await _vies()
	await _boss()
	await _interface()
	print("RESULTAT : %d échec(s)" % echecs)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit(1 if echecs else 0)

func ok(nom: String, vrai: bool) -> void:
	print(("  ok     " if vrai else "  ECHEC  ") + nom)
	if not vrai:
		echecs += 1

func att(k := 1) -> void:
	for i in k:
		await get_tree().physics_frame

func ouvrir(i: int, vider := true) -> void:
	if is_instance_valid(n):
		n.free()
	get_tree().paused = false
	n = load(Partie.NIVEAUX[i].scene).instantiate()
	add_child(n)
	j = n.joueur
	if vider:
		for e in n.get_node("Ennemis").get_children():
			if e.name != "Boss":
				e.free()
	await att(20)

func ennemi(nom: String, dx: float) -> Ennemi:
	var e: Ennemi = load("res://jeu/scenes/%s.tscn" % nom).instantiate()
	e.position = j.position + Vector2(dx, -4)
	n.get_node("Ennemis").add_child(e)
	return e

func taper(action: String, k := 3) -> void:
	Input.action_press(action)
	await att(k)
	Input.action_release(action)

func _combat() -> void:
	await ouvrir(0)
	for nom in ["zombie_homme", "zombie_femme", "zombie_sauvage", "robot_fantassin", "robot_lame"]:
		j.vie = 100
		var e := ennemi(nom, 260)
		Input.action_press("tirer")
		for k in 200:
			await att()
			if not is_instance_valid(e) or not e.vivant:
				break
		Input.action_release("tirer")
		ok("%s tué au fusil" % nom, not is_instance_valid(e) or not e.vivant)
		j.vie = 100
		j.invulnerable = 0
		e = ennemi(nom, 200)
		for k in 260:
			await att()
			if j.vie < 100:
				break
		ok("%s blesse le joueur" % nom, j.vie < 100)
		e.free()
		await att(100)
		for o in n.get_children():
			if o.has_method("_toucher"):
				o.free()
	j.vie = 100
	var z := ennemi("zombie_homme", 0)
	j.position.y -= 170
	for k in 60:
		await att()
		if z.vie < z._vie_depart:
			break
	ok("saut sur la tête", z.vie == z._vie_depart - 2 and j.velocity.y < 0 and j.vie == 100)
	z.free()
	await att(60)
	j.global_position = n.point_reapparition
	j.velocity = Vector2.ZERO
	j.regard = 1.0
	await att(30)
	z = ennemi("zombie_homme", 330)
	await taper("grenade")
	await att(90)
	print("    grenades %d, zombie %s, joueur %s" % [j.grenades, z.vie if is_instance_valid(z) else "mort", j.global_position])
	ok("grenade tue et se décompte", (not is_instance_valid(z) or not z.vivant) and j.grenades == 2)
	j.global_position = n.point_reapparition
	await att(60)
	var b: Node2D = load("res://jeu/scenes/baril_explosif.tscn").instantiate()
	b.position = j.position + Vector2(300, 0)
	n.objets.add_child(b)
	z = ennemi("robot_lame", 360)
	j.regard = 1.0
	await taper("tirer")
	await att(60)
	print("    baril %s, robot %s, joueur %s vers %s" % [is_instance_valid(b), z.vie if is_instance_valid(z) else "mort", j.global_position, j.regard])
	ok("baril explose et tue autour", not is_instance_valid(b) and (not is_instance_valid(z) or not z.vivant))

func _vies() -> void:
	await ouvrir(0)
	var depart := j.global_position
	j.global_position = Vector2(31.5 * 64, 1000)  # au-dessus du premier trou
	for k in 120:
		await att()
		if j.vie < 100:
			break
	ok("chute : vie en moins, retour au bord", j.vie == 85 and j.global_position.distance_to(depart) < 80)
	n.point_reapparition = depart + Vector2(300, 0)
	j.invulnerable = 0
	j.prendre_degats(100)
	ok("mort et vie en moins", not j.actif and n.vies == 2)
	await att(100)
	ok("réapparition au point de contrôle", j.actif and j.vie == 100 and j.global_position.x > depart.x + 200)
	n.vies = 1
	j.invulnerable = 0
	j.prendre_degats(999)
	await att(100)
	ok("écran de game over", n.fini and n.hud._ombre.visible)
	n.pieces = 11
	n.hud._continuer()
	await att(10)
	ok("game over : on repart du dernier feu", not n.fini and j.actif and j.vie == 100 and n.vies == 3 and n.pieces == 5 and n.continues == 1 and not n.hud._ombre.visible)

func _boss() -> void:
	await ouvrir(5)
	var b := n.boss
	b.prendre_degats(5)
	ok("boss invincible avant le réveil", b.vie == b._vie_max)
	j.global_position = b.global_position + Vector2(-850, 0)
	Input.action_press("move_right")
	for k in 200:
		await att()
		if b.eveille:
			break
	Input.action_release("move_right")
	ok("entrée dans l'arène = réveil du boss", b.eveille and n.hud._bloc_boss.visible)
	j.global_position = b.global_position + Vector2(-400, 0)
	var touche := false
	for k in 900:
		await att()
		if j.vie < 100:
			touche = true
			break
	ok("le boss blesse le joueur immobile", touche)
	j.invulnerable = 0
	j.prendre_degats(999)
	await att(110)
	ok("mort pendant le boss : il se rendort, vie pleine", not b.eveille and b.vie == b._vie_max and j.actif)
	n.commencer_boss()
	j.global_position = b.global_position + Vector2(-400, 0)
	Input.action_press("tirer")
	for k in 3600:
		await att()
		j.vie = 100
		if not b.vivant:
			break
		var d := b.global_position.x - j.global_position.x
		j.regard = signf(d)
	Input.action_release("tirer")
	ok("boss vaincu au fusil", not b.vivant)
	print("    durée du combat : %.0f s" % n.duree)
	await att(30)
	var cle: Node2D
	for o in n.objets.get_children():
		if o is Ramassable and o.genre == Ramassable.Genre.CLE:
			cle = o
	ok("le boss lâche la clé", cle != null)
	if cle:
		j.global_position = cle.global_position
		await att(5)
	ok("clé ramassée", n.a_la_cle)
	for o in n.objets.get_children():
		if o.name.begins_with("Coffre"):
			j.global_position = o.global_position + Vector2(0, -4)
	await att(90)
	ok("coffre ouvert = victoire", n.fini and n.hud._ombre.visible)
	var f := ConfigFile.new()
	ok("progression sauvegardée", f.load(Partie.chemin_sauvegarde) == OK and f.get_value("jeu", "etoiles", {}).has(5))

func toucher(b: TouchScreenButton, presse: bool, doigt: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = doigt
	e.pressed = presse
	e.position = get_viewport().get_screen_transform() * (b.position + b.texture_normal.get_size() * 0.5)
	Input.parse_input_event(e)

func _interface() -> void:
	await ouvrir(0)
	Partie.tactile = true
	await att(3)
	var t: Dictionary = n.hud._touches
	var x := j.global_position.x
	toucher(t.droite, true, 0)
	await att(20)
	toucher(t.saut, true, 1)
	await att(6)
	ok("tactile : courir + sauter à deux doigts", j.global_position.x > x + 40 and j.velocity.y < 0)
	toucher(t.saut, false, 1)
	toucher(t.droite, false, 0)
	await att(4)
	ok("tactile : tout relâché", not Input.is_action_pressed("move_right") and not Input.is_action_pressed("sauter"))
	toucher(t.tir, true, 0)
	await att(4)
	ok("tactile : tir", j._pose_tir > 0)
	toucher(t.tir, false, 0)
	await att(2)
	toucher(t.pause, true, 0)
	toucher(t.pause, false, 0)
	for k in 3:
		await get_tree().process_frame
	ok("bouton pause", get_tree().paused and n.hud._ombre.visible)
	n.hud.reprendre()
	ok("reprise", not get_tree().paused)
	n.hud.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	ok("touche retour d'Android = pause", get_tree().paused)
	n.hud.reprendre()
	n.free()
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	add_child(m)
	for page in ["niveaux", "histoire", "reglages", "commandes", "accueil"]:
		m.call(page)
		await att(2)
	ok("pages du menu", true)
	m.free()
