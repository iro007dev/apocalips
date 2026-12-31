extends StaticBody2D
## Porte de coque : elle se débloque quand le soldat s'approche, puis reste ouverte.

const HAUTEUR := 256.0
var ouverte := false
var _part := 0.0
var _image: Texture2D = preload("res://jeu/images/apo/atlas_vaisseau.png")


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	z_index = 1
	var r := RectangleShape2D.new()
	r.size = Vector2(30, HAUTEUR + 700.0)
	var f := CollisionShape2D.new()
	f.shape = r
	f.position.y = -(HAUTEUR + 700.0) * 0.5
	add_child(f)
	var z := Area2D.new()
	z.collision_layer = 0
	z.collision_mask = 1
	var g := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(230, 300)
	g.shape = s
	g.position.y = -140
	z.add_child(g)
	add_child(z)
	z.body_entered.connect(_approcher)


func _approcher(c: Node2D) -> void:
	if ouverte or not c is JoueurSoldat:
		return
	ouverte = true
	Sons.jouer("porte", 0.04)
	var a := create_tween()
	a.tween_interval(0.35)
	a.tween_property(self, "_part", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	a.tween_callback(func(): collision_layer = 0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-26, -HAUTEUR - 700, 52, 700), Color(0.05, 0.07, 0.1))  # la cloison au-dessus
	draw_rect(Rect2(-26, -HAUTEUR - 700, 3, 700), Color(0.24, 0.3, 0.38))
	var h := HAUTEUR * 0.5 * (1.0 - _part)
	for k in ceili(HAUTEUR / 2.0 / 64.0):  # deux battants, en haut et en bas
		var reste := minf(64.0, h - k * 64.0)
		if reste <= 0.0:
			break
		draw_texture_rect_region(_image, Rect2(-16, -HAUTEUR + k * 64.0, 32, reste), Rect2(336, 64, 32, reste), Color(0.85, 0.9, 1.0))
		draw_texture_rect_region(_image, Rect2(-16, -k * 64.0 - reste, 32, reste), Rect2(336, 64, 32, reste), Color(0.85, 0.9, 1.0))
	draw_rect(Rect2(-26, -HAUTEUR - 14, 52, 14), Color(0.2, 0.25, 0.33))
	draw_circle(Vector2(0, -HAUTEUR - 7), 4.0, Color(0.4, 1.0, 0.55) if ouverte else Color(1.0, 0.3, 0.2))
