class_name Ramassable
extends Area2D
## Ferraille, plaque d'identité, trousse de soin, grenades, munitions ou carte d'accès : se ramasse en le touchant.

enum Genre { PIECE, ETOILE, COEUR, GRENADES, CLE, MUNITIONS }
@export var genre := Genre.PIECE
var _phase := randf() * TAU


func _ready() -> void:
	body_entered.connect(_ramasser)
	if $Image is AnimatedSprite2D:
		$Image.play()


func _process(delta: float) -> void:
	_phase += delta * 3.0
	$Image.position.y = sin(_phase) * 4.0


func _ramasser(corps: Node2D) -> void:
	if not corps is JoueurSoldat or is_queued_for_deletion():
		return
	var niveau := Partie.niveau
	match genre:
		Genre.PIECE:
			niveau.ajouter_piece()
			Sons.jouer("piece")
		Genre.ETOILE:
			niveau.ajouter_etoile()
			Sons.jouer("etoile", 0.0)
		Genre.COEUR:
			if not corps.soigner(40):
				return
			Sons.jouer("coeur", 0.0)
		Genre.GRENADES:
			if not corps.ajouter_grenades(2):
				return
			Sons.jouer("equipement", 0.0)
		Genre.MUNITIONS:
			if not corps.ajouter_munitions():
				return
			Sons.jouer("recharge", 0.0)
		Genre.CLE:
			niveau.prendre_cle()
			Sons.jouer("cle", 0.0)
	set_deferred("monitoring", false)
	set_process(false)
	var disparition := create_tween().set_parallel()
	disparition.tween_property($Image, "position:y", -46.0, 0.22)
	disparition.tween_property($Image, "modulate:a", 0.0, 0.22)
	disparition.chain().tween_callback(queue_free)
