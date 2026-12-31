class_name Passager
extends Ennemi
## Passager infecté de l'Aurore, en combinaison. Abattu, il se relève une fois : il faut l'achever au sol.
## La lame, le plongeon, une explosion ou une balle dans la tête le tuent pour de bon.

const COUP_NET := [&"execution", &"plongeon", &"explosion", &"deluge", &"plasma"]
var _releve := false
var _couche := 0.0  ## temps avant qu'il se relève
var _par_tete := false


func a_terre() -> bool:
	return _couche > 0.0


func achevable() -> bool:
	return super() and _couche <= 0.0


func prendre_degats(n: int, origine := Vector2.INF, genre := &"balle", recul := 60.0, tete := false) -> void:
	if _couche > 0.0:
		_couche = 0.0
		vivant = true  # le temps de compter le coup de grâce
		_releve = true
		vie = 1
		super(99, origine, genre, 0.0, false)
		return
	if vivant and (genre in COUP_NET or tete):
		_par_tete = true
	super(n, origine, genre, recul, tete)
	_par_tete = false


func _mourir() -> void:
	if _releve or _par_tete:
		super()
		return
	_releve = true
	vivant = false
	_couche = 2.3
	velocity.y = minf(velocity.y, -150.0)
	anim.play(&"mort")
	Partie.niveau.particules.jeter(global_position + Vector2(0, -hauteur * 0.55), &"sang", 8, 0.0, 1.0)
	_silence = 0
	_crier("mal")
	queue_redraw()


func _fin_animation() -> void:
	if _couche > 0.0:
		return
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if _couche <= 0.0:
		return
	_couche -= delta
	queue_redraw()
	if _couche < 0.5:
		visuel.position.x = randf_range(-1.5, 1.5)
	if _couche <= 0.0:
		_se_relever()


func _se_relever() -> void:
	visuel.position.x = 0.0
	vivant = true
	vie = ceili(_vie_depart * 0.6)
	vitesse_poursuite *= 1.35
	_rythme *= 1.3
	_teinte = Color(1.5, 0.75, 0.7)
	visuel.modulate = _teinte
	_alerte = false
	_etourdi = 0.45
	anim.play_backwards(&"mort")
	Sons.jouer("releve", 0.05, 0.0, _timbre)
	Partie.niveau.texte(global_position + Vector2(0, -hauteur - 12), "IL SE RELÈVE !", Color(1.0, 0.4, 0.3), 15)
	_prevenir()


func _draw() -> void:
	super()
	if _couche > 0.0:  # l'arc rouge se vide : il faut frapper avant la fin
		var c := Vector2(0, -26)
		draw_arc(c, 13.0, 0, TAU, 20, Color(0.1, 0.03, 0.03, 0.8), 6.0)
		draw_arc(c, 13.0, -PI * 0.5, -PI * 0.5 + TAU * _couche / 2.3, 20, Color(1.0, 0.25, 0.15), 3.0)
