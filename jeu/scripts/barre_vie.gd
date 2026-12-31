class_name BarreVie
extends Control
## Barre de vie : la partie claire montre les dégâts qu'on vient de prendre.

var vie := 100.0
var maximum := 100.0
var _affichee := 100.0
var _retard := 100.0
var _pause := 0.0
var _choc := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(250, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func changer(v: float) -> void:
	if v < vie:
		_pause = 0.45
		_choc = 1.0
	vie = v


func _process(delta: float) -> void:
	_affichee = move_toward(_affichee, vie, 260.0 * delta)
	_pause -= delta
	_choc = move_toward(_choc, 0.0, 4.0 * delta)
	if _pause <= 0.0:
		_retard = move_toward(maxf(_retard, _affichee), _affichee, 70.0 * delta)
	queue_redraw()


func _draw() -> void:
	var d := Vector2(randf_range(-3, 3), randf_range(-2, 2)) * _choc
	var r := Rect2(d, size)
	draw_rect(r, Color(0.05, 0.04, 0.04, 0.92))
	draw_rect(r.grow(-2), Color(0.45, 0.3, 0.18), false, 2.0)
	# bande de danger à gauche
	for i in 4:
		var y := 5.0 + i * 6.0
		draw_line(d + Vector2(6, y + 5), d + Vector2(13, y), Color(0.85, 0.62, 0.2), 2.5)
	var z := Rect2(d + Vector2(18, 7), size - Vector2(25, 14))
	draw_rect(z, Color(0.16, 0.09, 0.08))
	var k := _affichee / maximum
	var c := Color(0.86, 0.2, 0.13).lerp(Color(0.92, 0.62, 0.16), clampf(k * 2.0 - 0.3, 0.0, 1.0)).lerp(Color(0.5, 0.72, 0.25), clampf(k * 2.0 - 1.0, 0.0, 1.0))
	if k <= 0.3:
		c = c.lerp(Color(1.0, 0.5, 0.4), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	draw_rect(Rect2(z.position, Vector2(z.size.x * _retard / maximum, z.size.y)), Color(1.0, 0.92, 0.75))
	var plein := Rect2(z.position, Vector2(z.size.x * k, z.size.y))
	draw_rect(plein, c)
	draw_rect(Rect2(plein.position, Vector2(plein.size.x, 5)), c.lightened(0.3))
	draw_rect(Rect2(plein.position + Vector2(0, z.size.y - 4), Vector2(plein.size.x, 4)), c.darkened(0.3))
	for i in range(1, ceili(maximum / 10.0)):  # un trait tous les 10 points
		var x := z.position.x + z.size.x * i * 10.0 / maximum
		draw_line(Vector2(x, z.position.y), Vector2(x, z.end.y), Color(0.05, 0.04, 0.04, 0.75), 2.0)
	var police := get_theme_default_font()
	var txt := str(ceili(_affichee))
	var ou := Vector2(z.end.x - 44.0, z.position.y + 16.0)
	draw_string_outline(police, ou, txt, HORIZONTAL_ALIGNMENT_RIGHT, 40, 17, 6, Color(0.05, 0.03, 0.03))
	draw_string(police, ou, txt, HORIZONTAL_ALIGNMENT_RIGHT, 40, 17, Color(1.0, 0.95, 0.85))
