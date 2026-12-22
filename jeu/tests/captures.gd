extends Node
## Captures d'écran du jeu tel qu'on le voit : -- dossier
var d: String
func _ready() -> void:
	d = OS.get_cmdline_user_args()[0]
	Partie.chemin_sauvegarde = "user://essai_capt.cfg"
	Partie.cinematiques = false
	Partie.debloques = 4
	Partie.etoiles = {0: 3, 1: 2, 2: 1}
	get_window().size = Vector2i(1280, 720)
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	add_child(m)
	await prise("menu", 40)
	m.niveaux()
	await prise("niveaux", 8)
	m.reglages()
	await prise("reglages", 8)
	m.commandes()
	await prise("commandes", 8)
	m.free()
	var n := await ouvrir(0)
	n.joueur.global_position.x += 1900
	n.joueur.global_position.y -= 20
	Input.action_press("tirer")
	await prise("jeu1", 50)
	Input.action_release("tirer")
	n.hud.pause()
	await prise("pause", 10)
	n.free()
	get_window().size = Vector2i(1600, 720)  # format téléphone
	Partie.tactile = true
	n = await ouvrir(3)
	n.joueur.global_position = Vector2(76 * 64, 500)
	n.exploser(Vector2(77.5 * 64, 700), 130, 0, false)
	await prise("tel", 14)
	n.free()
	n = await ouvrir(5)
	n.joueur.global_position = n.boss.global_position + Vector2(-330, -10)
	n.commencer_boss()
	Input.action_press("tirer")
	await prise("boss", 75)
	Input.action_release("tirer")
	n.etoiles = 2
	n.pieces = 37
	n.gagner()
	await prise("victoire", 160)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit()

func ouvrir(i: int) -> Niveau:
	get_tree().paused = false
	var n: Niveau = load(Partie.NIVEAUX[i].scene).instantiate()
	add_child(n)
	await get_tree().process_frame
	return n

func prise(nom: String, images: int) -> void:
	await get_tree().create_timer(images / 50.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [d, nom])
