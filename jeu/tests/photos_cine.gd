extends "res://jeu/tests/photos2.gd"
## Une photo de chaque plan des cinématiques du monde 4, et du choix : -- dossier

func _ready() -> void:
	d = OS.get_cmdline_user_args()[0]
	Partie.chemin_sauvegarde = "user://essai_cine_%d.cfg" % OS.get_process_id()
	vue = SubViewport.new()
	vue.size = Vector2i(1280, 720)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vue)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	for nom in ["vers9", "vers10", "vers11", "fin", "fin_reveil", "fin_silence"]:
		var c: Node = load("res://jeu/interface/cinematique.tscn").instantiate()
		c.nom = nom
		vue.add_child(c)
		var i := 0
		for p in Histoire.plans(nom):
			c._monter(p)
			c._noir.color.a = 0.0
			await prise("c_%s_%d" % [nom, i], 2.0)
			i += 1
		if nom == "fin":
			c._choisir()
			await prise("c_choix", 1.2)
		c.free()
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	get_tree().quit()
