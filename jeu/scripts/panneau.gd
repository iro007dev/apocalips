extends Area2D
## Panneau : affiche son texte quand le joueur est devant.

@export_multiline var texte := ""
## Variante pour téléphone (vide = même texte).
@export_multiline var texte_tactile := ""


func _ready() -> void:
	body_entered.connect(func(c): if c is JoueurSoldat: Partie.niveau.aide(texte_tactile if Partie.tactile and texte_tactile else texte))
	body_exited.connect(func(c): if c is JoueurSoldat: Partie.niveau.aide(""))
