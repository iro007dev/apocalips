extends Node
## Photographie les niveaux en entier (vérification visuelle) : -- dossier
func _ready() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	get_window().size = Vector2i(1600, 420)
	for i in Partie.NIVEAUX.size():
		var n: Niveau = load(Partie.NIVEAUX[i].scene).instantiate()
		add_child(n)
		n.hud.visible = false
		n.get_node("Ambiance").visible = false
		n.set_process(false)
		n.joueur.set_physics_process(false)
		get_tree().paused = true
		n.camera.enabled = false
		var c := Camera2D.new()
		add_child(c)
		c.make_current()
		var l := float(n.camera.limit_right)
		var h := n.limite_basse
		var v := get_viewport().get_visible_rect().size
		c.zoom = Vector2.ONE * v.y / h
		var pas := v.x / c.zoom.x
		var k := 0
		while k * pas < l:
			c.position = Vector2(k * pas + pas * 0.5, h * 0.5)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/n%d_%d.png" % [dossier, i + 1, k])
			k += 1
		c.free()
		n.free()
		get_tree().paused = false
	get_tree().quit()
