class_name Particules
extends Node2D
## Tous les petits débris du niveau (douilles, sang, étincelles, éclats, poussière), dessinés d'un seul coup.
## Bien plus léger qu'un système de particules par effet. Les ombres au sol sont dessinées ici aussi.

const MAXIMUM := 240
var _liste: Array[Dictionary] = []
var _ombres: Node2D


func _ready() -> void:
	z_index = 3
	_ombres = Node2D.new()
	_ombres.name = "Ombres"
	_ombres.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ombres.draw.connect(_dessiner_ombres)
	get_parent().add_child.call_deferred(_ombres)
	get_parent().move_child.call_deferred(_ombres, get_parent().objets.get_index())


## genre : "sang", "etincelles", "bois", "beton", "poussiere", "douille", "neige"
func jeter(ou: Vector2, genre: StringName, nombre: int, sens := 0.0, force := 1.0) -> void:
	if Partie.effets_reduits:
		nombre = ceili(nombre * 0.35)
	for i in nombre:
		if _liste.size() >= MAXIMUM:
			_liste.pop_front()
		var p := {"p": ou, "v": Vector2(randf_range(-1, 1) * 150.0 + sens * 130.0, randf_range(-290, -40)) * force, "g": 900.0, "vie": randf_range(0.45, 0.9), "t": randf_range(2.0, 4.0), "r": 0.35, "long": false, "c": Color.WHITE, "tourne": 0.0}
		match genre:
			&"sang":
				p.c = Color(0.55, 0.07, 0.06).lerp(Color(0.32, 0.03, 0.05), randf())
				p.r = 0.0
				p.vie = randf_range(0.8, 1.6)
			&"etincelles":
				p.c = Color(1.0, 0.9, 0.5).lerp(Color(0.45, 0.9, 1.0), randf())
				p.long = true
				p.v *= 1.5
				p.vie *= 0.6
			&"bois":
				p.c = Color(0.55, 0.38, 0.2).lerp(Color(0.32, 0.2, 0.12), randf())
				p.t = randf_range(3.0, 7.0)
				p.vie = randf_range(0.8, 1.4)
			&"beton":
				p.c = Color(0.5, 0.46, 0.42).lerp(Color(0.22, 0.2, 0.2), randf())
				p.t = randf_range(3.0, 7.0)
				p.v *= 1.4
				p.vie = randf_range(0.8, 1.5)
			&"poussiere", &"neige":
				p.c = Color(0.8, 0.72, 0.62, 0.5) if genre == &"poussiere" else Color(0.92, 0.96, 1.0, 0.8)
				p.v = Vector2(randf_range(-1, 1) * 40.0 + sens * 50.0, randf_range(-70, -15)) * force
				p.g = 90.0
				p.vie = randf_range(0.25, 0.5)
			&"douille":
				p.c = Color(1.0, 0.8, 0.35)
				p.v = Vector2(sens * randf_range(70, 130), randf_range(-260, -170))
				p.r = 0.45
				p.vie = 1.3
				p.t = 3.0
				p.long = true
				p.tourne = randf_range(-20, 20)
		p["reste"] = p.vie
		_liste.append(p)


func _physics_process(delta: float) -> void:
	_ombres.queue_redraw()
	if _liste.is_empty():
		return
	var terrain: TileMapLayer = Partie.niveau.terrain
	for p in _liste:
		p.reste -= delta
		p.v.y += p.g * delta
		var suite: Vector2 = p.p + p.v * delta
		if p.v.y > 0.0 and terrain.get_cell_source_id(Vector2i((suite / Niveau.TUILE).floor())) != -1:
			p.v = Vector2(p.v.x * 0.5, -p.v.y * p.r)
			if absf(p.v.y) < 40.0:
				p.v = Vector2.ZERO
				p.g = 0.0
				p.tourne = 0.0
			if p.r == 0.0 or p.g == 0.0:
				p.p.y = floorf(suite.y / Niveau.TUILE) * Niveau.TUILE - 1.0
			continue
		p.p = suite
	_liste = _liste.filter(func(p): return p.reste > 0.0)
	queue_redraw()


func _draw() -> void:
	for p in _liste:
		var c: Color = p.c
		c.a *= clampf(p.reste / (p.vie * 0.4), 0.0, 1.0)
		if p.long:
			var d: Vector2 = Vector2.from_angle(p.reste * p.tourne) * 3.0 if p.tourne != 0.0 or p.v == Vector2.ZERO else p.v.limit_length(500.0) * 0.022
			draw_line(p.p - d, p.p + d, c, 2.0)
		else:
			draw_rect(Rect2(p.p - Vector2.ONE * p.t * 0.5, Vector2.ONE * p.t), c)


## Ombre douce sous chaque personnage, plus petite quand il est haut.
func _dessiner_ombres() -> void:
	var niveau := Partie.niveau
	if not is_instance_valid(niveau) or not niveau.is_inside_tree():
		return
	var acteurs: Array = [niveau.joueur]
	for e in get_tree().get_nodes_in_group("ennemis"):
		if e.vivant and absf(e.global_position.x - niveau.joueur.global_position.x) < 900.0:
			acteurs.append(e)
	for a in acteurs:
		var p: Vector2 = a.global_position
		for k in 5:
			var y := floorf((p.y + 6.0) / Niveau.TUILE + k) * Niveau.TUILE
			if niveau.terrain.get_cell_source_id(Vector2i(floori(p.x / Niveau.TUILE), roundi(y / Niveau.TUILE))) == -1:
				continue
			var loin := clampf((y - p.y) / 260.0, 0.0, 1.0)
			var l: float = (46.0 if a is JoueurSoldat else a.hauteur * 0.85) * (1.0 - loin * 0.5)
			_ombres.draw_texture_rect(Niveau.LUEUR, Rect2(p.x - l, maxf(y, p.y) - 7.0, l * 2.0, 15.0), false, Color(0, 0, 0, 0.75 * (1.0 - loin * 0.7)))
			break
