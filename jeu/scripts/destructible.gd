extends StaticBody2D
## Caisse (peut contenir un bonus) ou baril explosif.

@export var vie := 2
@export var explosif := false
## Objet laissé en cassant la caisse (vide = quelques pièces).
@export var contenu: PackedScene


func prendre_degats(n: int, _origine := Vector2.INF) -> void:
	if vie <= 0:
		return
	vie -= n
	$Image.modulate = Color(1.8, 1.4, 1.2)
	create_tween().tween_property($Image, "modulate", Color.WHITE, 0.15)
	if vie > 0:
		Sons.jouer("impact_metal" if explosif else "impact_bois")
		return
	set_deferred("collision_layer", 0)
	var centre := global_position + Vector2(0, -28)
	if explosif:
		visible = false
		await get_tree().create_timer(0.12).timeout
		Partie.niveau.exploser(centre, 140.0, 7, true)
	else:
		Sons.jouer("casse")
		Partie.niveau.particules.jeter(centre, &"bois", 12)
		Partie.niveau.effet_explosion(centre, &"petite", 1.6)
		if contenu:
			var o: Node2D = contenu.instantiate()
			o.position = centre
			get_parent().add_child.call_deferred(o)
		else:
			Partie.niveau.lacher_pieces(centre, 3)
			if randf() < 0.35:
				Partie.niveau.lacher_munitions(centre + Vector2(0, -36))
	queue_free()
