extends Area2D
## Réveille le boss quand le joueur entre dans l'arène.

func _ready() -> void:
	body_entered.connect(func(c): if c is JoueurSoldat: Partie.niveau.commencer_boss())
