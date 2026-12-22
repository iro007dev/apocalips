extends "res://jeu/tests/captures.gd"
## Captures du combat (armes, garde, esquive, boss) au format téléphone.

func _ready() -> void:
	d = OS.get_cmdline_user_args()[0]
	Partie.chemin_sauvegarde = "user://essai_captures.cfg"
	Partie.cinematiques = false
	get_window().size = Vector2i(1600, 720)
	Partie.tactile = true
	Partie.niveau_actuel = 3
	var n := await ouvrir(3)
	var j := n.joueur
	for e in n.get_node("Ennemis").get_children():
		e.free()
	var noms := ["robot_lame", "zombie_homme", "zombie_sauvage"]
	for i in 3:
		var e: Ennemi = load("res://jeu/scenes/%s.tscn" % noms[i]).instantiate()
		e.position = j.position + Vector2(150 + i * 90, -4)
		n.get_node("Ennemis").add_child(e)
	await get_tree().create_timer(2.4).timeout
	j.vie = 100
	j.invulnerable = 9.0
	j._choisir(1)
	j.gagner_fureur(100)
	Input.action_press("tirer")
	await prise("c_pompe", 14)
	Input.action_release("tirer")
	j._choisir(2)
	n.combo = 18
	Input.action_press("frappe")
	await prise("c_lame", 3)
	Input.action_release("frappe")
	await prise("c_apres", 8)
	Input.action_press("esquive")
	await prise("c_esquive", 7)
	Input.action_release("esquive")
	j.regard = -1.0
	Input.action_press("fureur")
	Input.action_press("tirer")
	await prise("c_fureur", 25)
	Input.action_release("fureur")
	Input.action_release("tirer")
	n.free()
	n = await ouvrir(5)
	n.joueur.global_position = n.boss.global_position + Vector2(-260, -10)
	n.commencer_boss()
	n.joueur.invulnerable = 30.0
	for k in 900:
		await get_tree().physics_frame
		if n.boss._frappe_sol > 0.0:
			break
	await prise("c_onde", 42)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit()
