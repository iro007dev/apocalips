extends Node
## Filme la séquence d'ouverture image par image (à lancer avec --write-movie son.avi --fixed-fps 30) : -- dossier

func _ready() -> void:
	var d: String = OS.get_cmdline_user_args()[0]
	Partie.chemin_sauvegarde = "user://essai_film_%d.cfg" % OS.get_process_id()
	Partie.volume_musique = 0.9
	Sons.appliquer_volumes()
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	var vue := SubViewport.new()
	vue.size = Vector2i(1280, 720)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vue)
	var o := Ouverture.new()
	vue.add_child(o)
	while not o._lancee:
		await get_tree().process_frame
	o._aide.visible = false
	print("DEBUT %d" % Engine.get_process_frames())
	var n := 0
	while not o.finie:
		await RenderingServer.frame_post_draw
		vue.get_texture().get_image().save_jpg("%s/i_%05d.jpg" % [d, n], 0.93)
		n += 1
	print("IMAGES %d" % n)
	get_tree().quit()
