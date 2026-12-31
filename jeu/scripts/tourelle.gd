class_name Tourelle
extends Ennemi
## Tourelle de plafond : elle suit le joueur, se fige, puis lâche une rafale. Le harpon monte jusqu'à elle.

var _angle := PI * 0.5
var _visee := 0.0
var _balles := 0
var _entre := 0.0


func _ready() -> void:
	super()
	_attente = 0.8


func lourd() -> bool:
	return true


func achevable() -> bool:
	return false


func etre_contre() -> void:
	pass


func projeter(_force: float) -> void:
	pass


func tete_en(_y: float) -> bool:
	return false


func _centre() -> Vector2:
	return global_position + Vector2(0, -hauteur * 0.45)


func _physics_process(delta: float) -> void:
	var joueur := Partie.niveau.joueur
	var ecart := joueur.global_position + Vector2(0, -32) - _centre()
	if absf(ecart.x) > 1300.0:
		return
	_age_etiquette += delta
	if not vivant:
		velocity.y = minf(velocity.y + 1100.0 * delta, 800.0)
		visuel.rotation += 3.0 * delta
		move_and_slide()
		return
	_etourdi -= delta
	_attente -= delta * _rythme
	queue_redraw()
	if _etourdi > 0.0:
		_visee = 0.0
		return
	var voit := joueur.actif and ecart.length() < portee_vue and ecart.y > -30.0 and _libre(ecart)
	if _balles > 0:
		_entre -= delta
		if _entre <= 0.0:
			_entre = 0.11
			_balles -= 1
			_tirer(Vector2.from_angle(_angle + randf_range(-0.05, 0.05)))
		return
	if _visee > 0.0:
		_visee -= delta
		if _visee > 0.22:
			_angle = rotate_toward(_angle, ecart.angle(), 2.6 * delta)
		if _visee <= 0.0:
			_balles = rafale
			_entre = 0.0
			_attente = delai_attaque
		return
	if voit:
		_angle = rotate_toward(_angle, ecart.angle(), 3.2 * delta)
		if not _alerte:
			_alerte = true
			_crier("cri")
		if _attente <= 0.0 and absf(angle_difference(_angle, ecart.angle())) < 0.25:
			_visee = 0.75
			_prevenir()
	else:
		_angle = rotate_toward(_angle, PI * 0.5 + sin(Time.get_ticks_msec() * 0.0007 + position.x) * 0.9, 0.8 * delta)


func _libre(ecart: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(_centre(), _centre() + ecart, 8)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _tirer(direction: Vector2) -> void:
	var t := TIR.instantiate()
	t.direction = direction
	t.degats = degats
	t.vitesse *= 1.35
	t.position = _centre() + direction * 26.0
	get_parent().add_child(t)
	Sons.jouer("tir_robot", 0.1, -2.0)


func _repousser(_cote: float, _recul: float, _genre: StringName) -> void:
	pass


func etourdir(secondes: float) -> void:
	super(minf(secondes, 0.8))
	_balles = 0


func _reagir() -> void:
	Sons.jouer("impact_metal")


func _mourir() -> void:
	super()
	set_deferred("collision_mask", 8)


func ou_lacher() -> Vector2:
	for k in 12:
		var p := global_position + Vector2(0, k * 64.0)
		if Partie.niveau.marchable(p):
			return Vector2(p.x, floorf(p.y / 64.0) * 64.0)
	return global_position


func _draw() -> void:
	super()
	var c := Vector2(0, -hauteur * 0.45)
	if vivant:  # rail, canon et rayon de visée
		draw_rect(Rect2(-5, -hauteur - 700, 10, 696), Color(0.1, 0.11, 0.15))
		draw_rect(Rect2(-3, -hauteur - 700, 2, 696), Color(0.3, 0.34, 0.42))
		var d := Vector2.from_angle(_angle)
		draw_line(c + d * 8.0, c + d * 27.0, Color(0.06, 0.06, 0.09), 11.0)
		draw_line(c + d * 8.0, c + d * 26.0, Color(0.42, 0.47, 0.56), 7.0)
		if _visee > 0.0:
			var fixe := _visee <= 0.22
			draw_line(c + d * 28.0, c + d * 620.0, Color(1.0, 0.2, 0.15, 0.8 if fixe else 0.28), 3.0 if fixe else 1.5)
