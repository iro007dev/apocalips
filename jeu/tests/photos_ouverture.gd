extends "res://jeu/tests/photos2.gd"
## Photos de la séquence d'ouverture : -- dossier début fin seconde seconde...   (début : saute les plans d'avant)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	d = a[0]
	Partie.chemin_sauvegarde = "user://essai_ouverture_%d.cfg" % OS.get_process_id()
	vue = SubViewport.new()
	vue.size = Vector2i(1280, 720)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vue)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	var o := Ouverture.new()
	vue.add_child(o)
	while not o._lancee:
		await get_tree().process_frame
	Sons._musique.stop()
	o.t = float(a[1])
	if o.t > 0.0:
		o._noir.color.a = 0.0
	o._suite = o._suite.filter(func(x): return x[0] >= o.t)
	for m in a.slice(2):
		while o.t < float(m):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vue.get_texture().get_image().save_png("%s/f_%05.2f.png" % [d, float(m)])
	get_tree().quit()
