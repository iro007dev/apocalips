class_name ZombieInstable
extends Ennemi
## Zombie gonflé de produits toxiques : il court vers le joueur et explose. Tué de loin, il souffle ses voisins.

const RAYON := 112.0
var _meche := -1.0
var _phase := 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if not vivant and _meche < 0.0:
		return
	_phase += delta * (26.0 if _meche >= 0.0 else 4.0)
	var k := 0.5 + 0.5 * sin(_phase)
	visuel.self_modulate = Color.WHITE
	anim.self_modulate = Color(0.75, 1.25, 0.5).lerp(Color(1.9, 2.4, 0.7), k * (1.0 if _meche >= 0.0 else 0.45))
	if _meche >= 0.0:
		_meche -= delta
		visuel.scale = Vector2(sens, 1.0) * (1.0 + 0.18 * (1.0 - maxf(_meche, 0.0) / 0.6))
		if _meche < 0.0:
			_exploser()


func _decider(delta: float, joueur: JoueurSoldat, ecart: Vector2) -> void:
	if _meche >= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return
	if joueur.actif and absf(ecart.x) < 58.0 and absf(ecart.y) < 70.0:
		_amorcer(0.6)
		return
	super(delta, joueur, ecart)


func achevable() -> bool:
	return false  # il explose : on ne le prend pas dans ses bras


func _amorcer(secondes: float) -> void:
	_meche = secondes
	if vivant:
		Sons.jouer("meche", 0.05, 0.0, _timbre)
	_prevenir()


func _mourir() -> void:
	super()
	if _meche < 0.0:
		_amorcer(0.4)


func _exploser() -> void:
	vivant = false
	var ou := global_position + Vector2(0, -30)
	queue_free()
	Partie.niveau.flash(ou, Color(0.6, 1.0, 0.3, 0.6), 3.2, 0.35)
	Partie.niveau.exploser(ou, RAYON, 6, true)
