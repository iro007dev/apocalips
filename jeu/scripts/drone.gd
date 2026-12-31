class_name Drone
extends Ennemi
## Drone volant : reste en l'air près du joueur, vise, puis tire. Il ne tient pas compte du terrain au sol.

const ALTITUDE := 135.0
var _phase := randf() * TAU
var _visee := 0.0
var _cible := Vector2.RIGHT
var _depart := Vector2.ZERO


func _ready() -> void:
	super()
	_depart = global_position
	_attente = 1.2


func _physics_process(delta: float) -> void:
	var joueur := Partie.niveau.joueur
	var ecart := joueur.global_position + Vector2(0, -34) - _centre()
	if absf(ecart.x) > 1300.0:
		return
	if saisi:
		return
	_phase += delta
	_attente -= delta * _rythme
	if sonne > 0.0:
		sonne -= delta
	_etourdi -= delta
	_age_etiquette += delta
	if not vivant:  # il tombe en vrille
		velocity.y = minf(velocity.y + 1100.0 * delta, 800.0)
		visuel.rotation += 7.0 * delta
		move_and_slide()
		return
	var voulu := Vector2.ZERO
	var voit := joueur.actif and absf(ecart.x) < portee_vue and absf(ecart.y) < 520.0
	if _etourdi <= 0.0:
		if _visee > 0.0:
			_visee -= delta
			if _visee > 0.18:  # la visée se fige juste avant le tir : on peut l'esquiver
				_cible = ecart.normalized()
			if _visee <= 0.0:
				_tirer(_cible)
				velocity = -_cible * 170.0
				_attente = delai_attaque
		elif voit:
			sens = signf(ecart.x) if absf(ecart.x) > 6.0 else sens
			var but := joueur.global_position + Vector2(-sens * 190.0 + sin(_phase * 0.9) * 60.0, -ALTITUDE - 34.0 + sin(_phase * 2.1) * 16.0)
			voulu = (but - global_position).limit_length(1.0 if but.distance_to(global_position) < 8.0 else vitesse_poursuite)
			if _attente <= 0.0 and absf(ecart.x) < portee_attaque:
				_visee = 0.7
				_prevenir()
		else:
			voulu = (_depart + Vector2(sin(_phase * 0.6) * 90.0, sin(_phase * 1.7) * 12.0) - global_position).limit_length(vitesse)
	velocity = velocity.lerp(voulu, 1.0 - exp(-4.0 * delta))
	move_and_slide()
	visuel.scale.x = absf(visuel.scale.x) * sens
	visuel.rotation = clampf(velocity.x * 0.0012, -0.3, 0.3)
	queue_redraw()


func _centre() -> Vector2:
	return global_position + Vector2(0, -hauteur * 0.5)


func _draw() -> void:
	super()
	if vivant and _visee > 0.0:  # rayon de visée
		var c := Vector2(0, -hauteur * 0.5)
		draw_line(c + _cible * 16.0, c + _cible * 460.0, Color(1.0, 0.2, 0.15, 0.25 if _visee > 0.18 else 0.75), 1.5 if _visee > 0.18 else 2.5)


func _tirer(direction: Vector2) -> void:
	var t := TIR.instantiate()
	t.direction = direction
	t.degats = degats
	t.position = _centre() + direction * 18.0
	get_parent().add_child(t)
	Sons.jouer("tir_robot", 0.12)


func projeter(_force: float) -> void:
	etourdir(0.8)


func etourdir(secondes: float) -> void:
	super(secondes)
	_visee = 0.0


func tete_en(_y: float) -> bool:
	return false


func _repousser(cote: float, recul: float, _genre: StringName) -> void:
	velocity += Vector2(cote * recul * 1.2, -20.0)
	_etourdi = 0.12


func _reagir() -> void:
	Sons.jouer("impact_metal")


func _mourir() -> void:
	_visee = 0.0
	super()
	set_deferred("collision_mask", 8)


## Au sol sous lui, pour que la ferraille reste facile à prendre.
func ou_lacher() -> Vector2:
	for k in 8:
		var p := global_position + Vector2(0, k * 64.0)
		if Partie.niveau.marchable(p):
			return Vector2(p.x, floorf(p.y / 64.0) * 64.0)
	return global_position
