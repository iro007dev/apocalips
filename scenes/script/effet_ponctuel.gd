extends AnimatedSprite2D
## Effet visuel ponctuel (explosion, impact, éclat de tir) qui se détruit à la fin de l'animation.

@export var animation_par_defaut: StringName = &"defaut"


func _ready() -> void:
	animation_finished.connect(queue_free)
	if sprite_frames and sprite_frames.has_animation(animation_par_defaut):
		play(animation_par_defaut)
	elif sprite_frames:
		var noms := sprite_frames.get_animation_names()
		if not noms.is_empty():
			play(noms[0])


func jouer(nom_anim: StringName) -> void:
	if sprite_frames and sprite_frames.has_animation(nom_anim):
		play(nom_anim)
