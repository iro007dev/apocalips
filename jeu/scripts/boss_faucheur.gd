class_name BossFaucheur
extends BossDestructeur
## Deuxième boss, tout en vitesse : ruée au sabre, téléportation dans le dos, lames d'énergie en éventail.
## Sa garde arrête les balles de face. Lui renvoyer une lame à la baïonnette brise sa garde et le sonne.

var _etat := &""
var _t := 0.0
var _tour_combo := 0
var _suite := 0        ## ruées encore à enchaîner
var _absent := false   ## téléporté : ni visible, ni touchable
var _touche_ruee := false
var _fantome := 0.0


func reinitialiser() -> void:
	super()
	_changer(&"", 0.0)
	_reparaitre()
	_suite = 0
	_tour_combo = 0
	_etourdi = 0.0
	garde = garde_max
	velocity = Vector2.ZERO


func _changer(etat: StringName, duree: float) -> void:
	_etat = etat
	_t = duree


func _reparaitre() -> void:
	_absent = false
	visuel.visible = true


func _decider(delta: float, joueur: JoueurSoldat, ecart: Vector2) -> void:
	if not eveille or (not joueur.actif and _etat == &""):
		velocity.x = 0.0
		_jouer(&"repos")
		return
	if sonne > 0.0:
		_reparaitre()
		_changer(&"", 0.0)
		_suite = 0
		_attente = 0.5
		velocity.x = 0.0
		_jouer(&"touche")
		return
	var furieux := vie * 2 <= _vie_max
	_t -= delta
	match _etat:
		&"arme":  # il se ramasse avant la ruée
			velocity.x = -sens * 30.0
			if _t <= 0.0:
				_touche_ruee = false
				anim.play(&"ruee")
				Sons.jouer("faucheur", 0.08)
				_changer(&"ruee", 0.55)
		&"ruee":
			velocity.x = sens * (900.0 if furieux else 760.0)
			_fantome -= delta
			if _fantome <= 0.0:
				_fantome = 0.035
				Partie.niveau.fantome(anim, Color(1.0, 0.2, 0.25, 0.5))
			if not _touche_ruee and absf(ecart.x) < 58.0 and absf(ecart.y) < 84.0:
				_touche_ruee = true
				joueur.prendre_degats(24, global_position)
			if _t <= 0.0 or is_on_wall() or absf(global_position.x + velocity.x * delta - _origine_x) > demi_arene:
				velocity.x = 0.0
				if _suite > 0:
					_suite -= 1
					_preparer_ruee(ecart, 0.3)
				else:
					_finir(0.55 if furieux else 0.95)
		&"parti":
			velocity = Vector2.ZERO
			if _t <= 0.0:
				_revenir(joueur)
		&"leve":
			velocity.x = 0.0
			if _t <= 0.0:
				anim.play(&"attaque")
				Sons.jouer("coup", 0.2)
				_coup_parti = false
				_changer(&"coup", 0.4)
		&"coup":
			velocity.x = 0.0
			if not _coup_parti and anim.frame >= 2:
				_coup_parti = true
				Partie.niveau.secouer(4.0)
				if ecart.x * sens > -20.0 and absf(ecart.x) < 112.0 and absf(ecart.y) < 90.0:
					joueur.prendre_degats(22, global_position)
			if _t <= 0.0:
				_finir(0.6 if furieux else 1.0)
		&"lames":
			velocity.x = 0.0
			if not _coup_parti and _t <= 0.3:
				_coup_parti = true
				anim.play(&"lancer")
				var eventail: Array = [-0.5, -0.25, 0.0, 0.25] if furieux else [-0.36, 0.0]
				for a in eventail:
					_tirer(Vector2(sens, a).normalized())
			if _t <= 0.0:
				_finir(0.7 if furieux else 1.1)
		_:
			_choisir(delta, ecart, furieux)


func _choisir(_delta: float, ecart: Vector2, furieux: bool) -> void:
	sens = signf(ecart.x) if absf(ecart.x) > 10.0 else sens
	if _attente > 0.0:
		var avance := absf(ecart.x) > 210.0 and absf(global_position.x + sens * 20.0 - _origine_x) < demi_arene
		velocity.x = sens * vitesse if avance else 0.0
		_jouer(&"marche")
		return
	if furieux and not _renforts_faits:
		_renforts_faits = true
		for cote in [-1.0, 1.0]:
			var r: Ennemi = scene_renfort.instantiate()
			r.position = Vector2(_origine_x + cote * (demi_arene - 80.0), global_position.y - 230.0)
			r.portee_vue = 1500.0
			r.add_to_group("renforts")
			get_parent().add_child(r)
			Partie.niveau.effet_explosion(r.position, &"fumee", 1.0)
	_tour_combo += 1
	match _tour_combo % 4:
		1, 3:
			_suite = 2 if furieux else (1 if _tour_combo % 4 == 3 else 0)
			_preparer_ruee(ecart, 0.45)
		2:
			_coup_parti = false
			anim.play(&"arme")
			_prevenir()
			_changer(&"lames", 0.75)
		0:
			_absent = true
			visuel.visible = false
			Partie.niveau.effet_explosion(global_position + Vector2(0, -50), &"fumee", 1.6)
			Sons.jouer("plasma", 0.2)
			_changer(&"parti", 0.5)


func _preparer_ruee(ecart: Vector2, duree: float) -> void:
	sens = signf(ecart.x) if absf(ecart.x) > 4.0 else sens
	anim.play(&"arme")
	_prevenir()
	_changer(&"arme", duree)


## Réapparaît derrière le joueur, sabre levé.
func _revenir(joueur: JoueurSoldat) -> void:
	var x := joueur.global_position.x - joueur.regard * 78.0
	global_position.x = clampf(x, _origine_x - demi_arene, _origine_x + demi_arene)
	sens = signf(joueur.global_position.x - global_position.x)
	if sens == 0.0:
		sens = 1.0
	visuel.scale.x = absf(visuel.scale.x) * sens
	_reparaitre()
	Partie.niveau.effet_explosion(global_position + Vector2(0, -50), &"fumee", 1.4)
	Partie.niveau.flash(global_position + Vector2(0, -60), Color(1.0, 0.25, 0.3), 3.0, 0.3)
	anim.play(&"arme")
	_prevenir()
	_changer(&"leve", 0.42)


func _finir(repos: float) -> void:
	_attente = repos
	_changer(&"", 0.0)
	_jouer(&"repos")


func _fin_animation() -> void:
	if not vivant:
		super()


func prendre_degats(n: int, origine := Vector2.INF, genre := &"balle", recul := 60.0, tete := false) -> void:
	if _absent:
		return
	super(n, origine, genre, recul, tete)


func _mourir() -> void:
	_reparaitre()
	super()
