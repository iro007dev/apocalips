extends Sprite2D
## Halo de lumière qui vacille (feu) ou respire doucement (objet précieux).

@export var vacille := true
@export var force := 0.55
var _phase := randf() * 10.0
var _base := Vector2.ONE


func _ready() -> void:
	_base = scale


func _process(delta: float) -> void:
	_phase += delta * (9.0 if vacille else 2.5)
	var v := sin(_phase) * 0.5 + (sin(_phase * 2.3) * 0.3 if vacille else 0.0)
	modulate.a = force * (0.85 + 0.2 * v)
	scale = _base * (1.0 + 0.06 * v)
