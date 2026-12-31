extends Area2D
## Barrière laser : allumée puis éteinte, à son rythme. On passe pendant la coupure, ou en esquive.

@export var hauteur := 256.0
@export var decalage := 0.0
const CYCLE := 3.0
const ALLUME := 1.5
const DEGATS := 18
var _t := 0.0
var _actif := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	z_index = 3
	var r := RectangleShape2D.new()
	r.size = Vector2(12, hauteur)
	var f := CollisionShape2D.new()
	f.shape = r
	f.position.y = -hauteur * 0.5
	add_child(f)
	_t = decalage


func _physics_process(delta: float) -> void:
	_t = fposmod(_t + delta, CYCLE)
	var avant := _actif
	_actif = _t < ALLUME
	if _actif and not avant and absf(Partie.niveau.joueur.global_position.x - global_position.x) < 420.0:
		Sons.jouer("laser", 0.05, -6.0)
	if _actif:
		for c in get_overlapping_bodies():
			if c is JoueurSoldat and c.tech.etat != &"fente":
				c.prendre_degats(DEGATS, global_position - Vector2(c.regard * -20.0, 0))
	queue_redraw()


func _draw() -> void:
	for y in [0.0, -hauteur]:
		draw_rect(Rect2(-13, y - (0 if y else 8), 26, 8), Color(0.16, 0.18, 0.24))
		draw_rect(Rect2(-13, y - (0 if y else 8), 26, 2), Color(0.5, 0.56, 0.66))
	var reste := CYCLE - _t
	if _actif:
		var v := 0.8 + 0.2 * sin(_t * 60.0)
		draw_rect(Rect2(-11, -hauteur, 22, hauteur), Color(1.0, 0.15, 0.1, 0.13 * v))
		draw_rect(Rect2(-5, -hauteur, 10, hauteur), Color(1.0, 0.2, 0.12, 0.45 * v))
		draw_rect(Rect2(-1.5, -hauteur, 3, hauteur), Color(1.0, 0.9, 0.8, v))
	elif reste < 0.5:  # il va se rallumer
		draw_rect(Rect2(-1, -hauteur, 2, hauteur), Color(1.0, 0.3, 0.2, 0.55 if int(reste * 20.0) % 2 == 0 else 0.15))
