extends Node
## Photos des nouveautés 2.0, prises dans une vue de 1280x720 quelle que soit la fenêtre : -- dossier
var d: String
var vue: SubViewport
var n: Niveau

func _ready() -> void:
	d = OS.get_cmdline_user_args()[0]
	Partie.chemin_sauvegarde = "user://essai_photos2.cfg"
	Partie.cinematiques = false
	Partie.debloques = 9
	Partie.etoiles = {0: 3, 1: 2, 2: 1}
	Partie.pieces = 164
	Partie.record_survie = 7
	Partie.ameliorations = {"fusil": 2, "gilet": 1, "lame": 3}
	vue = SubViewport.new()
	vue.size = Vector2i(1280, 720)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vue)
	var m: Control = load("res://jeu/interface/menu.tscn").instantiate()
	vue.add_child(m)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	var lot := OS.get_cmdline_user_args()[1]
	await prise("menu", 0.8)
	for page in ["atelier", "survie", "niveaux", "reglages", "histoire"]:
		m.call(page)
		await prise("m_" + page, 0.3)
	m.free()
	if lot == "boss":
		await _boss()
		return
	await ouvrir(Partie.NIVEAUX[0].scene, 0)
	n.joueur.global_position += Vector2(1150, -40)
	Input.action_press("tirer")
	await prise("ruines", 1.0)
	await ouvrir(Partie.NIVEAUX[3].scene, 3)
	n.joueur.global_position += Vector2(1900, -200)
	Input.action_press("tirer")
	await prise("nuit", 1.2)
	await ouvrir(Partie.NIVEAUX[6].scene, 6)
	n.joueur.global_position = Vector2(43 * 64, 700)
	Input.action_press("tirer")
	await prise("hiver", 1.6)
	n.get_node("Joueur").global_position = Vector2(24 * 64, 500)
	await prise("hiver2", 1.3)
	n.free()
	get_tree().quit()

func _boss() -> void:
	await ouvrir(Partie.NIVEAUX[8].scene, 8)
	n.joueur.global_position = n.boss.global_position + Vector2(-300, 0)
	n.commencer_boss()
	Input.action_press("tirer")
	for k in 5:
		await prise("faucheur%d" % k, 0.75)
		n.joueur.vie = n.joueur.vie_max
	Input.action_release("tirer")
	n.pieces = 60
	n.etoiles = 2
	n.gagner()
	await prise("victoire", 3.0)
	await ouvrir(Partie.SURVIE, 8)
	n.vague = 5
	n._attente = 0.1
	await prise("survie", 7.5)
	n.joueur.prendre_degats(999)
	n.joueur.invulnerable = 0.0
	n.joueur.prendre_degats(999)
	await prise("survie_fin", 3.6)
	n.free()
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit()

func ouvrir(chemin: String, i: int) -> void:
	Input.action_release("tirer")
	if is_instance_valid(n):
		n.free()
	get_tree().paused = false
	Partie.niveau_actuel = i
	n = load(chemin).instantiate()
	vue.add_child(n)
	await get_tree().process_frame

func prise(nom: String, s: float) -> void:
	await get_tree().create_timer(s).timeout
	await RenderingServer.frame_post_draw
	vue.get_texture().get_image().save_png("%s/%s.png" % [d, nom])
