extends Node2D
## Anneau où le harpon s'accroche (touche G, ou bouton crochet sur téléphone).

var _t := randf() * TAU


func _ready() -> void:
	add_to_group("ancres")
	z_index = 1


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var j: JoueurSoldat = Partie.niveau.joueur if Partie.niveau else null
	var pres := j != null and j.global_position.distance_to(global_position) < Techniques.PORTEE_HARPON * 1.15
	var c := Color(0.45, 0.95, 1.0) if pres else Color(0.45, 0.5, 0.58)
	draw_line(Vector2(0, -400), Vector2(0, -15), Color(0.16, 0.17, 0.2), 4.0)
	draw_line(Vector2(-1, -400), Vector2(-1, -15), Color(0.34, 0.36, 0.42), 1.0)
	draw_arc(Vector2.ZERO, 14.0, 0, TAU, 20, Color(0.1, 0.1, 0.13), 8.0)
	draw_arc(Vector2.ZERO, 14.0, 0, TAU, 20, c, 4.0)
	if pres:
		draw_arc(Vector2.ZERO, 20.0 + 4.0 * sin(_t * 5.0), 0, TAU, 24, Color(c, 0.35), 2.0)
