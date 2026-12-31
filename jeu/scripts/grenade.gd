extends CharacterBody2D
## Grenade : rebondit puis explose (tout de suite si elle touche un ennemi).

@export var degats := 5
@export var rayon := 145.0
var _meche := 0.95


func _physics_process(delta: float) -> void:
	velocity.y += 1300.0 * delta
	$Image.rotation += velocity.x * delta * 0.03
	var choc := move_and_collide(velocity * delta)
	if choc:
		if choc.get_collider() is Ennemi:
			_meche = 0.0
		if velocity.length() > 120.0:
			Sons.jouer("rebond", 0.15)
		velocity = velocity.bounce(choc.get_normal()) * 0.45
	_meche -= delta
	if _meche <= 0.0:
		Partie.niveau.exploser(global_position, rayon, degats, false)
		queue_free()
