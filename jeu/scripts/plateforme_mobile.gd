extends AnimatableBody2D
## Plateforme qui va et vient entre sa position de départ et « deplacement ».

@export var deplacement := Vector2(256, 0)
@export var duree := 3.0
var _depart: Vector2
var _t := 0.0


func _ready() -> void:
	_depart = position


func _physics_process(delta: float) -> void:
	_t += delta
	position = _depart + deplacement * (0.5 - 0.5 * cos(_t * PI / duree))
