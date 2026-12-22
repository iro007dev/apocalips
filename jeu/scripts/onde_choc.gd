extends Area2D
## Onde de choc du Destructeur : court sur le sol, il faut sauter par-dessus.

var sens := 1.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	material = preload("res://jeu/images/additif.tres")
	z_index = 3
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 34)
	var f := CollisionShape2D.new()
	f.shape = r
	f.position.y = -17
	add_child(f)
	body_entered.connect(func(c): if c is JoueurSoldat: c.prendre_degats(18, global_position))


func _physics_process(delta: float) -> void:
	_t += delta
	position.x += sens * 310.0 * delta
	queue_redraw()
	if _t > 1.9 or not Partie.niveau.marchable(global_position + Vector2(sens * 14.0, 8.0)):
		queue_free()


func _draw() -> void:
	for i in 5:
		var x := -sens * i * 11.0
		var h := (46.0 - i * 8.0) * (0.75 + 0.25 * sin(_t * 40.0 + i * 2.0))
		var c := Color(1.0, 0.75 - i * 0.12, 0.25, 0.85 - i * 0.15)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 0), Vector2(x + sens * 4.0, -h), Vector2(x + 8, 0)]), c)
