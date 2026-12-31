extends "res://jeu/tests/photos2.gd"
## Photos de la version 3.0 : -- dossier lot   (lot : menus, monde4, combat, mere)

func _ready() -> void:
	d = OS.get_cmdline_user_args()[0]
	Partie.chemin_sauvegarde = "user://essai_photos3_%d.cfg" % OS.get_process_id()
	Partie.cinematiques = false
	Partie.debloques = 12
	Partie.etoiles = {0: 3, 1: 2, 2: 1, 8: 2}
	Partie.journaux = {0: true, 1: true, 4: true, 10: true, 11: true}
	Partie.fins = {"reveil": true}
	Partie.pieces = 164
	vue = SubViewport.new()
	vue.size = Vector2i(1280, 720)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vue)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	await call("_" + OS.get_cmdline_user_args()[1])
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit()

func _menus() -> void:
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	vue.add_child(m)
	await prise("menu", 0.8)
	for page in ["niveaux", "histoire", "commandes", "journaux"]:
		m.call(page)
		await prise("m_" + page, 0.3)
	m.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("11."))[0].pressed.emit()
	await prise("m_journal", 0.2)
	m.free()
	Partie.tactile = true
	await ouvrir(Partie.NIVEAUX[0].scene, 0)
	n.joueur.gagner_fureur(100.0)
	await prise("tactile", 2.6)

func aller(i: int, col: float, haut := 100.0) -> void:
	await ouvrir(Partie.NIVEAUX[i].scene, i)
	n.joueur.global_position = Vector2(col * 64, n.sol_colonne(int(col)) - haut)
	n.joueur.invulnerable = 60.0
	n.camera.reset_smoothing()

func _monde4() -> void:
	for v in [["cendres1", 9, 4, 1.2], ["cendres2", 9, 70, 1.0], ["vaisseau1", 10, 8, 1.2], ["vaisseau2", 10, 30, 1.0], ["vaisseau3", 10, 86, 1.0], ["coeur1", 11, 20, 1.0], ["coeur2", 11, 42, 1.2]]:
		await aller(v[1], v[2])
		await prise(v[0], v[3])
	await aller(9, 30)
	n.get_node("Ambiance")._t = 14.0
	await prise("tempete", 1.8)
	await aller(9, 53, 4.0)
	Input.action_press("move_right")
	await prise("embuscade", 2.6)
	Input.action_release("move_right")

func _combat() -> void:
	await aller(9, 48, 4.0)
	n.get_node("Embuscade").free()
	n.style = 200.0
	var j := n.joueur
	var e := _poser("robot_lame", 60)
	e.sonne = 5.0
	e._etourdi = 5.0
	await prise("losange", 0.25)
	j.tech.frapper(0.0)
	await prise("execution", 0.3)
	await prise("execution2", 0.15)
	await get_tree().create_timer(0.8).timeout
	e = _poser("zombie_homme", 50)
	e._etourdi = 5.0
	j.tech.monter()
	await prise("montant", 0.22)
	await get_tree().create_timer(0.8).timeout
	e = _poser("zombie_homme", 280)
	e._etourdi = 5.0
	j.tech.attente_harpon = 0.0
	j.tech.harponner(0.0)
	await prise("harpon", 0.06)
	await get_tree().create_timer(0.8).timeout
	e = _poser("passager", 70)
	j.global_position.y -= 200.0
	j.tech.plonger()
	await prise("plongeon", 0.33)
	await get_tree().create_timer(0.8).timeout
	for x in [-300, 150, 300]:
		_poser("passager", x)
	j.gagner_fureur(100.0)
	j.declencher_fureur()
	await get_tree().create_timer(0.6).timeout
	j.tech.deluge()
	await prise("deluge", 0.2)

func _poser(nom: String, dx: float) -> Ennemi:
	var e: Ennemi = load("res://jeu/scenes/%s.tscn" % nom).instantiate()
	e.position = n.joueur.global_position + Vector2(dx, -4)
	n.get_node("Ennemis").add_child(e)
	return e

func _mere() -> void:
	await ouvrir(Partie.NIVEAUX[11].scene, 11)
	var b: BossMere = n.boss
	n.joueur.global_position = Vector2(b.global_position.x - 300, b._sol_y - 4)
	n.commencer_boss()
	n.joueur.invulnerable = 99.0
	var vus := {}
	for k in 700:
		await get_tree().create_timer(0.05).timeout
		n.joueur.vie = 100
		if not vus.has(b._etat) and b._etat != &"veille":
			vus[b._etat] = true
			await prise("mere_%s" % b._etat, 0.3)
		if vus.size() >= 6:
			break
