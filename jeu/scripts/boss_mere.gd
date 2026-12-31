class_name BossMere
extends BossDestructeur
## MÈRE, l'ordinateur de l'Aurore : un oeil suspendu au-dessus de l'arène. Trois phases, de plus en plus serrées.
## Après quelques attaques elle surchauffe et descend au sol : c'est le moment de frapper (dégâts doublés).

const ALTITUDE := 118.0
var PASSAGER: PackedScene = load("res://jeu/scenes/passager.tscn")
const PHRASES := ["", "PROTOCOLE DEUX : RÉVEIL DES PASSAGERS", "PROTOCOLE TROIS : STÉRILISATION"]

var phase := 0
var _etat := &"veille"
var _t := 0.0
var _sol_y := 0.0
var _temps := 0.0
var _serie := 0            ## attaques depuis la dernière surchauffe
var _tour_mere := 0
var _colonnes: Array[float] = []
var _angle := 0.0
var _angle_fin := 0.0
var _pluie := 0.0
var _haut := ALTITUDE


func _ready() -> void:
	super()
	_sol_y = global_position.y
	global_position.y = _sol_y - ALTITUDE


func reinitialiser() -> void:
	super()
	phase = 0
	_serie = 0
	_tour_mere = 0
	_colonnes.clear()
	_changer(&"veille", 0.0)
	_haut = ALTITUDE
	global_position.y = _sol_y - ALTITUDE
	visuel.modulate = Color.WHITE
	queue_redraw()


func _centre() -> Vector2:
	return global_position + Vector2(0, -hauteur * 0.61)


func _changer(etat: StringName, duree: float) -> void:
	_etat = etat
	_t = duree


func ou_lacher() -> Vector2:
	return Vector2(global_position.x, _sol_y)


func tete_en(_y: float) -> bool:
	return false


func achevable() -> bool:
	return false


func _physics_process(delta: float) -> void:
	var joueur := Partie.niveau.joueur
	_temps += delta
	_age_etiquette += delta
	queue_redraw()
	if not vivant:
		global_position.y = move_toward(global_position.y, _sol_y, 120.0 * delta)
		visuel.position = Vector2(randf_range(-3, 3), 0)
		return
	if not eveille:
		_poser_en(_origine_x, ALTITUDE + 8.0 * sin(_temps * 1.4), 60.0, delta)
		return
	_t -= delta
	if phase == 2 and _etat != &"surchauffe":
		_pluie -= delta
		if _pluie <= 0.0 and joueur.actif:
			_pluie = 0.62 / _rythme
			_goutte(joueur)
	match _etat:
		&"veille":
			var x := _origine_x + sin(_temps * 0.55) * (demi_arene - 170.0) * 0.8
			_poser_en(x, ALTITUDE + 12.0 * sin(_temps * 1.9), 210.0 + 60.0 * phase, delta)
			_jouer(&"repos")
			if _t <= 0.0 and joueur.actif:
				_choisir(joueur)
		&"eventail":
			_jouer(&"charge")
			if _t <= 0.0:
				_eventail(joueur)
				_suite(0.75)
		&"colonnes":
			_jouer(&"charge")
			if _t <= 0.0:
				Sons.jouer("mere_rayon", 0.04)
				Partie.niveau.secouer(7.0)
				_changer(&"colonnes_feu", 0.42)
		&"colonnes_feu":
			for x in _colonnes:
				if absf(joueur.global_position.x - x) < 34.0:
					joueur.prendre_degats(20, Vector2(x, _sol_y))
			if _t <= 0.0:
				_colonnes.clear()
				_suite(0.6)
		&"vise":
			_jouer(&"charge")
			if _t <= 0.0:
				Sons.jouer("mere_rayon", 0.04, 0.0, 1.15)
				_changer(&"balaye", 1.5 - 0.2 * phase)
		&"balaye":
			var reste := maxf(_t, 0.0)
			_angle = move_toward(_angle, _angle_fin, absf(_angle_fin - _angle) / maxf(reste, delta) * delta)
			Partie.niveau.secouer(2.0)
			var d := Vector2.from_angle(_angle)
			var vers := joueur.global_position + Vector2(0, -30) - _centre()
			if vers.dot(d) > 0.0 and absf(vers.cross(d)) < 24.0:
				joueur.prendre_degats(22, _centre())
			if _t <= 0.0:
				_suite(0.7)
		&"surchauffe":
			_jouer(&"touche")
			_poser_en(global_position.x, 0.0, 420.0, delta)
			sonne = maxf(_t, 0.0)
			if randf() < 0.2:
				Partie.niveau.particules.jeter(_centre() + Vector2(randf_range(-60, 60), randf_range(-50, 50)), &"etincelles", 3)
			if _t <= 0.0:
				_remonter()


func _poser_en(x: float, haut: float, allure: float, delta: float) -> void:
	global_position.x = move_toward(global_position.x, x, allure * delta)
	_haut = move_toward(_haut, haut, allure * delta)
	global_position.y = _sol_y - _haut


func _choisir(joueur: JoueurSoldat) -> void:
	if _serie >= 3 + (1 if phase == 2 else 0):
		_serie = 0
		_changer(&"surchauffe", 3.2 - 0.4 * phase)
		Sons.jouer("mere", 0.04)
		Partie.niveau.texte(_centre() + Vector2(0, -90), "SURCHAUFFE !", Color(1.0, 0.75, 0.3), 24)
		return
	_serie += 1
	_tour_mere += 1
	match _tour_mere % 4:
		0 when phase > 0:
			_invoquer()
			_suite(1.0)
		1, 0:
			_prevenir()
			_changer(&"eventail", 0.6 / _rythme)
		2:
			_viser_colonnes(joueur)
			_changer(&"colonnes", 0.95 / _rythme)
		3:
			_prevenir()
			var cote := signf(joueur.global_position.x - global_position.x)
			cote = cote if cote != 0.0 else 1.0
			# Le rayon part de derrière le joueur et lui repasse dessus : saute-le ou traverse-le en esquive.
			_angle = PI * 0.5 - cote * 1.15
			_angle_fin = PI * 0.5 + cote * 0.5
			_changer(&"vise", 0.7 / _rythme)


func _suite(repos: float) -> void:
	_changer(&"veille", maxf(repos - 0.15 * phase, 0.25) / _rythme)


func _viser_colonnes(joueur: JoueurSoldat) -> void:
	_colonnes.clear()
	var x := joueur.global_position.x
	var liste := [x, x + joueur.velocity.x * 0.7, x - 150.0, x + 150.0]
	if phase > 0:
		liste += [x - 290.0, x + 290.0]
	for v: float in liste:
		if absf(v - _origine_x) < demi_arene + 40.0:
			_colonnes.append(v)
	Sons.jouer("laser", 0.05)


func _eventail(joueur: JoueurSoldat) -> void:
	var axe := (joueur.global_position + Vector2(0, -30) - _centre()).angle()
	var n := 5 + 2 * phase
	for i in n:
		var d := Vector2.from_angle(axe + (i - (n - 1) * 0.5) * 0.2)
		var t := TIR.instantiate()
		t.direction = d
		t.degats = degats
		t.vitesse *= 1.0 + 0.12 * phase
		t.position = _centre() + d * 50.0
		get_parent().add_child(t)
	Sons.jouer("plasma", 0.06)
	Partie.niveau.flash(_centre(), Color(1.0, 0.4, 0.3), 3.5, 0.25)


## Phase 3 : des tirs tombent du plafond, juste devant là où va le joueur.
func _goutte(joueur: JoueurSoldat) -> void:
	var t := TIR.instantiate()
	t.direction = Vector2.DOWN
	t.degats = degats
	t.position = Vector2(clampf(joueur.global_position.x + joueur.velocity.x * 0.5 + randf_range(-170, 170), _origine_x - demi_arene, _origine_x + demi_arene), _sol_y - 470.0)
	get_parent().add_child(t)


func _invoquer() -> void:
	var presents := get_tree().get_nodes_in_group("renforts").filter(func(r): return r.vivant or r.a_terre()).size()
	for cote in [-1.0, 1.0]:
		if presents >= 2 + phase:
			break
		presents += 1
		var r: Ennemi = PASSAGER.instantiate()
		r.position = Vector2(_origine_x + cote * (demi_arene - 50.0), _sol_y - 6.0)
		r.portee_vue = 2000.0
		r.pieces = 0
		r.add_to_group("renforts")
		get_parent().add_child.call_deferred(r)  # on peut être en plein calcul de collision
		Partie.niveau.effet_explosion(r.position + Vector2(0, -30), &"fumee", 1.3)
	Sons.jouer("porte", 0.05)


func _remonter() -> void:
	sonne = 0.0
	_etourdi = 0.0
	for cote in [-1.0, 1.0]:  # en repartant, elle chasse ce qui l'entoure
		var o := ONDE.new()
		o.sens = cote
		o.position = Vector2(global_position.x + cote * 60.0, _sol_y)
		get_parent().add_child(o)
	Partie.niveau.anneau(_centre(), 170.0, Color(0.5, 0.95, 1.0))
	Partie.niveau.secouer(8.0)
	Sons.jouer("explosion", 0.1, -3.0)
	_suite(1.0)


func prendre_degats(n: int, origine := Vector2.INF, genre := &"balle", recul := 60.0, tete := false) -> void:
	super(n, origine, genre, recul, tete)
	if vivant and eveille and phase < 2 and vie * 3 <= _vie_max * (2 - phase):
		_phase_suivante()


func _phase_suivante() -> void:
	phase += 1
	_serie = 0
	sonne = 0.0
	_colonnes.clear()
	get_tree().call_group("tirs_ennemis", "queue_free")
	var niveau := Partie.niveau
	niveau.message(PHRASES[phase], 2.0)
	niveau.secouer(14.0)
	niveau.flash(_centre(), Color(1.0, 0.35, 0.3), 9.0, 0.6)
	niveau.anneau(_centre(), 420.0, Color(1.0, 0.4, 0.3))
	Partie.ralentir(0.25, 0.7)
	Sons.jouer("mere", 0.03)
	Sons.jouer("alarme", 0.02, -4.0)
	_invoquer()
	_changer(&"veille", 1.6)


## Contrer son rayon à la lame la fait surchauffer plus vite.
func etre_contre() -> void:
	_serie += 1


func _fin_animation() -> void:
	if not vivant:
		super()


func _draw() -> void:
	if not vivant:
		return
	var c := _centre() - global_position
	var bas := _sol_y - global_position.y
	if _etat == &"colonnes" or _etat == &"colonnes_feu":
		for x in _colonnes:
			var dx := x - global_position.x
			if _etat == &"colonnes":
				var k := 0.25 + 0.35 * absf(sin(_temps * 14.0))
				draw_rect(Rect2(dx - 26, bas - 640, 52, 640), Color(1.0, 0.2, 0.15, 0.10))
				draw_rect(Rect2(dx - 1, bas - 640, 2, 640), Color(1.0, 0.35, 0.25, k))
				draw_rect(Rect2(dx - 26, bas - 5, 52, 5), Color(1.0, 0.35, 0.25, k + 0.2))
			else:
				var l := 30.0 * clampf(_t / 0.42 + 0.25, 0.0, 1.0)
				draw_rect(Rect2(dx - l, bas - 640, l * 2.0, 640), Color(1.0, 0.25, 0.2, 0.45))
				draw_rect(Rect2(dx - l * 0.4, bas - 640, l * 0.8, 640), Color(1.0, 0.9, 0.85, 0.95))
	if _etat == &"vise" or _etat == &"balaye":
		var d := Vector2.from_angle(_angle)
		var portee := minf((bas - c.y) / maxf(d.y, 0.05), 1100.0)
		if _etat == &"vise":
			draw_line(c + d * 40.0, c + d * portee, Color(1.0, 0.3, 0.2, 0.55), 2.0)
		else:
			draw_line(c + d * 40.0, c + d * portee, Color(1.0, 0.25, 0.2, 0.4), 34.0)
			draw_line(c + d * 40.0, c + d * portee, Color(1.0, 0.6, 0.5, 0.8), 16.0)
			draw_line(c + d * 40.0, c + d * portee, Color(1.0, 0.97, 0.93), 6.0)
			draw_circle(c + d * portee, 20.0 + 6.0 * sin(_temps * 50.0), Color(1.0, 0.7, 0.5, 0.6))
