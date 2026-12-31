class_name Techniques
extends Node2D
## Les techniques avancées du soldat : coup montant, plongeon, fente, exécution, contre, harpon et Déluge.
## Tout l'équilibrage se fait dans les constantes ci-dessous. Rattaché au joueur par joueur_soldat.gd.

const MAINTIEN := 0.26          ## secondes à garder la lame appuyée pour le coup spécial
const PORTEE_HARPON := 430.0
const REPOS_HARPON := 1.3
const FENETRE_CONTRE := 0.16    ## un coup reçu dans ce délai après avoir frappé est contré
const RAYON_PLONGEON := 118.0
const SOIN_EXECUTION := 12

var j: JoueurSoldat
var etat := &""                 ## "", "plongeon", "fente", "execution", "harpon"
var attente_harpon := 0.0
var _t := 0.0
var _touches := []
var _cible: Node2D
var _montant_air := true        ## un seul coup montant par saut
var _maintenu := 0.0
var _deja := false
var _depuis_frappe := 9.0
var _contre := 0.0
var _finition := 0
var _porte := false
var _depart := Vector2.ZERO
var _corde := Vector2.ZERO      ## bout du harpon, en coordonnées du niveau
var _corde_t := 0.0
var _traction := false          ## vrai : c'est le soldat qui est tiré


func _process(delta: float) -> void:
	_corde_t -= delta
	queue_redraw()


## Chaque image, avant les déplacements normaux. Vrai si une technique dirige le soldat.
func avancer(delta: float) -> bool:
	attente_harpon -= delta
	_depuis_frappe += delta
	_contre -= delta
	if j.is_on_floor():
		_montant_air = true
	match etat:
		&"plongeon":
			_plongeon(delta)
		&"fente":
			_fente(delta)
		&"execution":
			_execution(delta)
		&"harpon":
			_harpon(delta)
	return etat != &""


## Lame gardée appuyée : coup montant au sol, plongeon en l'air.
func maintenir(delta: float) -> void:
	if not Input.is_action_pressed("frappe"):
		_maintenu = 0.0
		_deja = false
		return
	_maintenu += delta
	if _maintenu < MAINTIEN or _deja or etat != &"":
		return
	_deja = true
	if j.is_on_floor():
		monter()
	else:
		plonger()


## Appui sur la lame : vrai si une technique remplace le coup normal.
func frapper(vertical: float) -> bool:
	if etat != &"":
		return true
	if executer():
		return true
	if vertical > 0.4 and not j.is_on_floor() and not j.sur_echelle:
		plonger()
		return true
	if vertical < -0.4 and (j.is_on_floor() or _montant_air) and not j.sur_echelle:
		monter()
		return true
	# Marteler la touche ne suffit pas : le contre demande une lame au repos.
	if _depuis_frappe > 0.45:
		_contre = FENETRE_CONTRE
	_depuis_frappe = 0.0
	return false


func intouchable() -> bool:
	return etat in [&"fente", &"execution", &"harpon"]


func annuler() -> void:
	if etat == &"execution" and is_instance_valid(_cible):
		_cible.saisi = false
	etat = &""
	_corde_t = 0.0
	j._tourner(0.0)


# --- Coup montant -------------------------------------------------------------------
func monter() -> void:
	if not j.is_on_floor():
		if not _montant_air:
			return
		_montant_air = false
	_pose(0.3)
	j._attente_frappe = 0.3
	j.velocity = Vector2(j.regard * 90.0, -590.0)
	j._double_saut = true
	_trace(-PI * 0.42, 1.35)
	Sons.jouer("coup", 0.05, 2.0, 0.85)
	var n := 0
	for e in autour(j.global_position + Vector2(j.regard * 34.0, -44), Vector2(104, 118)):
		if e is Ennemi:
			n += 1
			e.prendre_degats(_force(2), j.global_position, &"montant", 40.0)
			e.projeter(600.0)
		else:
			e.prendre_degats(_force(2), j.global_position)
	if n > 0:
		Partie.ralentir(0.05, 0.08)
		Partie.niveau.secouer(5.0)


# --- Plongeon -----------------------------------------------------------------------
func plonger() -> void:
	etat = &"plongeon"
	_t = 1.6
	_touches.clear()
	_pose(0.3)
	j._salto = 0.0
	j._tourner(0.0)
	j.velocity = Vector2(j.regard * 60.0, -150.0)
	Sons.jouer("esquive", 0.05, 0.0, 0.8)


func _plongeon(delta: float) -> void:
	_t -= delta
	j.velocity.y = minf(j.velocity.y + 7000.0 * delta, 1050.0)
	j.set_collision_mask_value(JoueurSoldat.COUCHE_TRAVERSABLE, true)
	j.anim.play(&"chute")
	j._laisser_fantome(delta, Color(1.0, 0.55, 0.25, 0.5))
	j.move_and_slide()
	j.visuel.scale = Vector2(j.regard * 0.85, 1.2)
	for e in autour(j.global_position + Vector2(0, -20), Vector2(58, 70)):
		if e is Ennemi and not e in _touches:
			_touches.append(e)
			e.prendre_degats(_force(2), j.global_position, &"plongeon", 60.0)
	if j.is_on_floor():
		_impact()
	elif _t <= 0.0:
		etat = &""
	j._verifier_dangers()


func _impact() -> void:
	etat = &""
	var niveau := Partie.niveau
	var ou := j.global_position
	j.velocity = Vector2.ZERO
	j._etire = Vector2(1.4, 0.65)
	j._pose_sol = 0.2
	j._au_sol = true
	j.invulnerable = maxf(j.invulnerable, 0.2)
	j._attente_frappe = 0.25
	niveau.secouer(11.0)
	niveau.anneau(ou + Vector2(0, -8), RAYON_PLONGEON, Color(1.0, 0.65, 0.3))
	niveau.flash(ou + Vector2(0, -14), Color(1.0, 0.6, 0.25), 3.4, 0.25)
	niveau.particules.jeter(ou + Vector2(0, -6), &"beton", 16, 0.0, 1.3)
	Sons.jouer("plongeon", 0.05)
	var n := 0
	for e in autour(ou + Vector2(0, -26), Vector2(RAYON_PLONGEON * 2.0, 84)):
		if e is Ennemi:
			n += 1
			e.prendre_degats(_force(3), ou, &"plongeon", 260.0)
			e.projeter(330.0)
		else:
			e.prendre_degats(3, ou)
	if n > 0:
		Partie.ralentir(0.05, 0.09)


# --- Fente (la lame pendant une esquive) ----------------------------------------------
func fendre() -> void:
	etat = &"fente"
	_t = 0.17
	_touches.clear()
	_pose(0.26)
	j._esquive = 0.0
	j._tourner(0.0)
	j._attente_frappe = 0.3
	_trace(0.0, 1.5)
	Sons.jouer("fente", 0.05)


func _fente(delta: float) -> void:
	_t -= delta
	j.velocity = Vector2(j.regard * 980.0, 0)
	j._fantome = 0.0
	j._laisser_fantome(delta, Color(0.6, 0.9, 1.0, 0.5))
	j.move_and_slide()
	for e in autour(j.global_position + Vector2(j.regard * 10.0, -32), Vector2(84, 64)):
		if e in _touches:
			continue
		_touches.append(e)
		if e is Ennemi:
			e.prendre_degats(_force(3), j.global_position - Vector2(j.regard * 60.0, 0), &"fente", 120.0)
			Partie.ralentir(0.08, 0.05)
			Partie.niveau.secouer(4.0)
		else:
			e.prendre_degats(3, j.global_position)
	j._verifier_dangers()
	if _t <= 0.0 or j.is_on_wall():
		if etat == &"fente":
			etat = &""
		j.velocity.x = j.regard * j.vitesse
		if _touches.any(func(e): return is_instance_valid(e) and e is Ennemi):
			j._attente_esquive = 0.0  # une fente qui touche se rejoue tout de suite


# --- Exécution ------------------------------------------------------------------------
## Achève un ennemi sonné ou à bout de forces, tout près.
func executer() -> bool:
	if j.sur_echelle or j._attente_frappe > 0.12:
		return false
	var mieux: Ennemi = null
	var pres := 104.0
	for e in get_tree().get_nodes_in_group("ennemis"):
		if not e.achevable():
			continue
		var d: Vector2 = e.global_position - j.global_position
		if absf(d.y) > 74.0 or (d.x * j.regard < -30.0) or absf(d.x) > pres:
			continue
		pres = absf(d.x)
		mieux = e
	if mieux == null:
		return false
	etat = &"execution"
	_cible = mieux
	mieux.saisi = true
	_t = 0.0
	_porte = false
	_depart = j.global_position
	_finition = (_finition + 1) % 3
	if signf(mieux.global_position.x - j.global_position.x) != 0.0:
		j.regard = signf(mieux.global_position.x - j.global_position.x)
	j._salto = 0.0
	j._tourner(0.0)
	j._recharge = 0.0 if j.arme != 0 else j._recharge
	_pose(0.5)
	Sons.jouer("fente", 0.05, -4.0)
	Partie.ralentir(0.42, 0.62)
	Partie.niveau.gros_plan(1.75, 0.6)
	return true


func _execution(delta: float) -> void:
	_t += delta
	j.velocity = Vector2.ZERO
	if not is_instance_valid(_cible) or not _cible.vivant:
		if not _porte:
			etat = &""
			return
	elif not _porte:
		var x: float = _cible.global_position.x
		match _finition:
			0:  # transpercé : il passe à travers
				var but := x + j.regard * 46.0
				j.global_position.x = _libre(lerpf(_depart.x, but, ease(clampf(_t / 0.15, 0, 1), 3.0)))
				j._laisser_fantome(delta, Color(1.0, 0.3, 0.2, 0.55))
			1:  # saut, puis lame plantée d'en haut
				var k := clampf(_t / 0.17, 0.0, 1.0)
				j.global_position = Vector2(_libre(lerpf(_depart.x, x - j.regard * 12.0, k)), _depart.y - sin(k * PI) * 74.0)
				j._laisser_fantome(delta, Color(1.0, 0.6, 0.25, 0.45))
			2:  # à bout portant
				j.global_position.x = _libre(lerpf(_depart.x, x - j.regard * 38.0, clampf(_t / 0.1, 0, 1)))
				j.anim.play(&"tir")
		if _t >= 0.17:
			_porter()
	if _t >= 0.3:
		etat = &""
		j.global_position.y = minf(j.global_position.y, _depart.y)
		j.invulnerable = maxf(j.invulnerable, 0.35)


## Ne jamais finir une exécution dans un mur.
func _libre(x: float) -> float:
	var y := j.global_position.y
	var q := PhysicsRayQueryParameters2D.create(Vector2(_depart.x, y - 30.0), Vector2(x + signf(x - _depart.x) * 15.0, y - 30.0), 8)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	return x if r.is_empty() else r.position.x - signf(x - _depart.x) * 16.0


func _porter() -> void:
	_porte = true
	var niveau := Partie.niveau
	var ou: Vector2 = _cible.global_position + Vector2(0, -_cible.hauteur * 0.6)
	var genre := &"etincelles" if _cible.robot else &"sang"
	_cible.saisi = false
	if _finition == 2:
		Sons.jouer("pompe", 0.03, 1.0)
		niveau.flash(ou, Color(1.0, 0.65, 0.3), 2.6, 0.18)
	else:
		_trace(0.0 if _finition == 0 else PI * 0.35, 1.7)
		Sons.jouer("execution", 0.05)
	_cible.prendre_degats(999, _depart, &"execution", 620.0 if _finition == 2 else 160.0)
	niveau.particules.jeter(ou, genre, 26, j.regard, 1.7)
	niveau.secouer(9.0)
	niveau.texte(ou + Vector2(0, -40), "EXÉCUTION", Color(1.0, 0.3, 0.2), 22)
	j.soigner(SOIN_EXECUTION)
	j.gagner_fureur(10.0)


# --- Contre -----------------------------------------------------------------------------
## Un coup arrive juste après le nôtre : il est paré et l'attaquant reste sans défense.
func contrer(origine: Vector2) -> bool:
	if _contre <= 0.0 or origine == Vector2.INF or (origine.x - j.global_position.x) * j.regard < -12.0:
		return false
	var mieux: Ennemi = null
	var pres := 130.0
	for e in get_tree().get_nodes_in_group("ennemis"):
		if e.vivant and e.global_position.distance_to(origine) < pres:
			pres = e.global_position.distance_to(origine)
			mieux = e
	if mieux == null:
		return false
	_contre = 0.0
	mieux.etre_contre()
	j.invulnerable = maxf(j.invulnerable, 0.45)
	j._suite_coup = 0.6
	j.gagner_fureur(18.0)
	var ou := j.global_position + Vector2(j.regard * 30.0, -40)
	var niveau := Partie.niveau
	niveau.noter_style(&"contre", 34.0)
	niveau.anneau(ou, 70.0, Color(1.0, 0.95, 0.7))
	niveau.flash(ou, Color(1.0, 0.95, 0.7), 3.2, 0.22)
	niveau.particules.jeter(ou, &"etincelles", 16, j.regard, 1.4)
	niveau.texte(ou + Vector2(0, -44), "CONTRE !", Color(1.0, 0.95, 0.55), 22)
	niveau.secouer(6.0)
	Sons.jouer("contre", 0.04)
	Partie.ralentir(0.12, 0.22)
	return true


# --- Harpon ------------------------------------------------------------------------------
## Attire les ennemis légers ; tire le soldat vers les lourds, les boss et les anneaux.
func harponner(vertical: float) -> void:
	if attente_harpon > 0.0 or etat != &"" or j._esquive > 0.0:
		return
	var main := j.global_position + Vector2(j.regard * 14.0, -42)
	var but := _viser(main, vertical)
	attente_harpon = REPOS_HARPON
	_corde_t = 0.16
	Sons.jouer("harpon", 0.05)
	if but == null:
		attente_harpon = 0.45
		_corde = main + Vector2(j.regard * 230.0, -230.0 if vertical < -0.4 else -30.0)
		return
	j.sur_echelle = false
	j._salto = 0.0
	j._tourner(0.0)
	_cible = but
	_corde = _centre(but)
	_traction = not (but is Ennemi) or but.lourd()
	if not _traction:
		but.prendre_degats(1, j.global_position, &"harpon", 0.0)
		if not but.vivant:
			return
		but.etourdir(0.7)
	if j.global_position.x != but.global_position.x:
		j.regard = signf(but.global_position.x - j.global_position.x)
	etat = &"harpon"
	_t = 0.0
	_montant_air = true


func _centre(n: Node2D) -> Vector2:
	return n.global_position + Vector2(0, -n.hauteur * 0.55 if n is Ennemi else 0.0)


func _viser(main: Vector2, vertical: float) -> Node2D:
	var mieux: Node2D = null
	var note := INF
	var axe := Vector2(j.regard, -1.0 if vertical < -0.4 else -0.12).normalized()
	for n in get_tree().get_nodes_in_group("ennemis") + get_tree().get_nodes_in_group("ancres"):
		if n is Ennemi and (not n.vivant or n.saisi or (n is BossDestructeur and not n.eveille)):
			continue
		var d: Vector2 = _centre(n) - main
		var portee := PORTEE_HARPON * (1.0 if n is Ennemi else 1.15)
		var angle := absf(axe.angle_to(d))
		if d.length() > portee or d.length() < 34.0 or angle > (0.75 if n is Ennemi else 0.95):
			continue
		var v := d.length() + angle * 260.0
		if v >= note or not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(main, main + d, 8)).is_empty():
			continue
		note = v
		mieux = n
	return mieux


func _harpon(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_cible) or _t > 0.6 or (_cible is Ennemi and not _cible.vivant):
		etat = &""
		return
	_corde = _centre(_cible)
	_corde_t = 0.05
	if _traction:
		var d := _corde - (j.global_position + Vector2(0, -34))
		j.velocity = d.normalized() * 980.0
		j._laisser_fantome(delta, Color(0.8, 0.9, 1.0, 0.45))
		j.anim.play(&"montee")
		j.set_collision_mask_value(JoueurSoldat.COUCHE_TRAVERSABLE, false)
		j.move_and_slide()
		j.visuel.scale = Vector2(j.regard, 1.0)
		if d.length() < 46.0 or (j.get_slide_collision_count() > 0 and _t > 0.12):
			etat = &""
			j._double_saut = true
			j._esquive_air = true
			j.velocity = Vector2(j.regard * 170.0, -520.0)
			if _cible is Ennemi and d.length() < 90.0:  # coup de botte en arrivant
				j.velocity.x = -j.regard * 120.0
				j.invulnerable = maxf(j.invulnerable, 0.3)
				_cible.prendre_degats(_force(4), j.global_position, &"harpon", 120.0)
				Partie.ralentir(0.06, 0.08)
				Partie.niveau.secouer(6.0)
				Sons.jouer("plongeon", 0.05, -5.0, 1.2)
		return
	# Il arrive vers nous.
	j.velocity = Vector2(0, minf(j.velocity.y + 500.0 * delta, 120.0))
	j.move_and_slide()
	j.anim.play(&"tir")
	j.visuel.scale = Vector2(j.regard, 1.0)
	var vers: Vector2 = j.global_position + Vector2(j.regard * 46.0, -2.0) - _cible.global_position
	_cible.velocity = Vector2.ZERO
	var choc: KinematicCollision2D = _cible.move_and_collide(vers.limit_length(1250.0 * delta))
	if vers.length() < 24.0 or (choc and _t > 0.1 and choc.get_normal().y > -0.5):
		etat = &""
		_cible.etourdir(0.55)
		j._attente_frappe = 0.0


# --- Déluge : pendant la fureur, une seconde pression sacrifie le reste de la jauge ---------
func deluge() -> void:
	if j.en_fureur <= 0.0 or j.en_fureur > j.duree_fureur - 0.35:
		return
	j.en_fureur = 0.0
	j.fureur = 0.0
	j.fureur_changee.emit()
	j.invulnerable = maxf(j.invulnerable, 1.2)
	var niveau := Partie.niveau
	var ou := j.global_position + Vector2(0, -34)
	niveau.message("APOCALIPS !", 1.0)
	niveau.secouer(20.0)
	niveau.flash(ou, Color(1.0, 0.75, 0.45), 14.0, 0.7)
	niveau.hud.eclair(Color(1.0, 0.85, 0.65), 0.75)
	for k in 3:
		niveau.anneau(ou, 260.0 + k * 170.0, Color(1.0, 0.5 + k * 0.15, 0.2))
	Sons.jouer("deluge", 0.02)
	Partie.ralentir(0.18, 0.55)
	for e in get_tree().get_nodes_in_group("ennemis"):
		var d: Vector2 = e.global_position - j.global_position
		if e.vivant and absf(d.x) < 620.0 and absf(d.y) < 420.0:
			niveau.effet_explosion(_centre(e), &"rpg_baril", 1.4)
			e.prendre_degats(9, j.global_position, &"deluge", 420.0)
			if is_instance_valid(e):
				e.projeter(420.0)
	get_tree().call_group("tirs_ennemis", "queue_free")


# --- Outils --------------------------------------------------------------------------------
func _force(n: int) -> int:
	return (n + j.degats_lame) * (2 if j.en_fureur > 0.0 else 1)


func _pose(secondes: float) -> void:
	j._pose_frappe = secondes
	j.anim.stop()
	j.anim.play(&"frappe")


func _trace(angle: float, taille: float) -> void:
	var t: Node2D = JoueurSoldat.BALAYAGE.new()
	t.sens = j.regard
	t.gros = true
	t.position = Vector2(j.regard * 14.0, -34)
	t.rotation = angle * j.regard
	j.add_child(t)
	t.scale *= taille / 1.25


## Ennemis vivants et caisses touchés par une zone (jamais les barils).
func autour(centre: Vector2, taille: Vector2) -> Array:
	var boite := RectangleShape2D.new()
	boite.size = taille
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = boite
	q.transform = Transform2D(0.0, centre)
	q.collision_mask = 4 | 8
	var liste := []
	for r in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var c: Object = r.collider
		if c in liste or not c.has_method("prendre_degats") or c.get("explosif") or (c is Ennemi and not c.vivant and not c.a_terre()):
			continue
		liste.append(c)
	return liste


func _draw() -> void:
	if _corde_t <= 0.0:
		return
	var a := Vector2(j.regard * 14.0, -42)
	var b := to_local(_corde)
	var n := maxi(int(a.distance_to(b) / 9.0), 2)
	for i in n:  # maillons
		var p := a.lerp(b, i / float(n))
		draw_rect(Rect2(p - Vector2(2, 1.5), Vector2(5, 3)), Color(0.75, 0.78, 0.82) if i % 2 else Color(0.35, 0.37, 0.42))
	draw_circle(b, 5.0, Color(0.95, 0.9, 0.75))
	draw_circle(b, 2.5, Color(0.3, 0.3, 0.34))
