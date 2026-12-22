extends Area2D
## Balle du joueur ou tir de robot (le masque de collision décide de qui est touché).

@export var vitesse := 820.0
@export var degats := 1
@export var duree := 0.9
@export var impact: StringName = &"etincelles"
var direction := Vector2.RIGHT
var genre := &"balle"
var recul := 60.0
var perce := 0  ## nombre d'ennemis traversés
var _touches: Array[Node2D] = []


func _ready() -> void:
	rotation = direction.angle()
	body_entered.connect(_toucher)
	if collision_mask & 1:
		add_to_group("tirs_ennemis")


func _physics_process(delta: float) -> void:
	position += direction * vitesse * delta
	duree -= delta
	if duree <= 0.0:
		queue_free()


## Un coup de baïonnette au bon moment renvoie le tir à l'expéditeur.
func renvoyer(sens: float) -> void:
	remove_from_group("tirs_ennemis")
	direction = Vector2(sens, 0)
	rotation = direction.angle()
	set_deferred("collision_mask", 4 | 8)
	vitesse = 760.0
	degats = 4
	duree = 1.2
	genre = &"renvoi"
	recul = 260.0
	modulate = Color(1.0, 0.75, 0.3)


func _toucher(corps: Node2D) -> void:
	if is_queued_for_deletion() or corps in _touches:
		return
	_touches.append(corps)
	var origine := global_position - direction * 30.0
	if corps is Ennemi:
		var tete: bool = genre == &"balle" and corps.tete_en(global_position.y)
		corps.prendre_degats(degats * (2 if tete else 1), origine, genre, recul, tete)
		if perce > 0:
			perce -= 1
			return
	else:
		if corps.has_method("prendre_degats"):
			corps.prendre_degats(degats, origine)
		Partie.niveau.effet_impact(global_position, impact)
	queue_free()
