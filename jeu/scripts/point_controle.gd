extends Area2D
## Bidon en feu : s'allume au passage et devient le point de réapparition.

var allume := false


func _ready() -> void:
	$Image.modulate = Color(0.55, 0.55, 0.6)
	$Flamme.visible = false
	$Lueur.visible = false
	body_entered.connect(_allumer)


func _allumer(corps: Node2D) -> void:
	if allume or not corps is JoueurSoldat:
		return
	allume = true
	Partie.niveau.point_reapparition = global_position
	Partie.niveau.message("Feu allumé : point de contrôle", 1.6)
	Sons.jouer("feu", 0.0)
	$Flamme.visible = true
	$Flamme.play(&"feu")
	$Lueur.visible = true
	create_tween().tween_property($Image, "modulate", Color.WHITE, 0.4)
