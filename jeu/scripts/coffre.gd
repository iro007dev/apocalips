extends Area2D
## Coffre de fin : s'ouvre avec la clé dorée et termine le niveau.

@export var image_ouvert: Texture2D
var ouvert := false


func _ready() -> void:
	body_entered.connect(_essayer)


func _essayer(corps: Node2D) -> void:
	if ouvert or not corps is JoueurSoldat:
		return
	if not Partie.niveau.a_la_cle:
		Partie.niveau.message("Il te faut la carte d'accès !", 2.2)
		Sons.jouer("refus", 0.0)
		return
	ouvert = true
	$Image.texture = image_ouvert
	Partie.niveau.gagner()
