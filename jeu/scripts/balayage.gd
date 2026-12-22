extends Node2D
## Trace lumineuse d'un coup de baïonnette.

var sens := 1.0
var gros := false
var _t := 0.0


func _ready() -> void:
	material = preload("res://jeu/images/additif.tres")
	z_index = 4
	scale = Vector2(sens, 1.0) * (1.25 if gros else 1.0)


func _process(delta: float) -> void:
	_t += delta / 0.16
	queue_redraw()
	if _t >= 1.0:
		queue_free()


func _draw() -> void:
	var tete := lerpf(-1.5, 1.0, minf(_t * 1.8, 1.0))
	var pts := PackedVector2Array()
	var n := 10
	for i in n + 1:
		pts.append(Vector2.from_angle(lerpf(tete - 1.5, tete, i / float(n))) * Vector2(50, 40))
	for i in range(n, -1, -1):
		var k := i / float(n)
		pts.append(Vector2.from_angle(lerpf(tete - 1.5, tete, k)) * Vector2(50 - 17 * k - 1, 40 - 14 * k - 1))
	var c := Color(1.0, 0.7, 0.35) if gros else Color(0.95, 0.9, 0.75)
	c.a = 0.85 * (1.0 - _t)
	draw_colored_polygon(pts, c)
