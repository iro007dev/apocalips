class_name Ennemi
extends CharacterBody2D
## Ennemi au sol : patrouille, poursuit le joueur, puis frappe, bondit, tire ou pare selon son genre.

## Le rythme général des combats : vitesse de poursuite, fréquence des attaques, distance de vue.
const INTENSITE := {"vitesse": 1.12, "rythme": 1.25, "vue": 1.2}
const RAYON_MEUTE := 430.0  ## celui qui voit le joueur prévient ses voisins
const JONGLE_MAX := 7       ## coups possibles sur un ennemi en l'air avant qu'il retombe

var TIR: PackedScene = load("res://jeu/scenes/tir_robot.tscn")

@export var vie := 3
@export var vitesse := 55.0
@export var vitesse_poursuite := 105.0
@export var degats := 15
@export var portee_vue := 330.0
@export var portee_attaque := 48.0
@export var tireur := false
@export var delai_attaque := 1.3
## Image de l'animation d'attaque à laquelle le coup part.
@export var image_du_coup := 2
@export var robot := false
@export var hauteur := 62.0
@export var pieces := 1
@export_group("Tactique")
## Saute sur le joueur à mi-distance.
@export var bondit := false
## Nombre de balles arrêtées de face avant que la garde se brise (0 = pas de garde).
@export var garde_max := 0
## Tirs par attaque.
@export var rafale := 1
## Peut apparaître en version élite (plus solide) à partir du 3e niveau.
@export var peut_elite := true

var vivant := true
var elite := false
var elite_forcee := false  ## mode Survie
var endurance := 1.0       ## mode Survie : multiplie la vie
var sens := -1.0
var garde := 0
var sonne := 0.0  ## sans défense : les dégâts sont doublés
var _vie_depart := 3
var _teinte := Color.WHITE
var _attente := 0.4
var _rythme := 1.0  ## difficulté : attaques plus ou moins fréquentes
var _etourdi := 0.0
var _attaque := false
var _coup_parti := false
var _pause := 0.0
var _tirs_restants := 0
var _entre_tirs := 0.0
var _preparation := 0.0
var _en_bond := false
var _temps_bond := 0.0
var _retour_garde := 0.0
var _choc := 0.0
var _etiquette: Label
var _cumul := 0
var _age_etiquette := 9.0
var _anim_touche: Tween
var _voix := ""      ## nom de la scène (zombie_femme, robot_lame...) : à chacun ses bruits
var _timbre := 1.0   ## plus grave ou plus aigu d'un individu à l'autre
var _silence := 0    ## pas de nouveau cri avant ce moment (ms)
var _alerte := false
var _eveil := 0.0    ## prévenu par la meute : il voit le joueur de loin
var suspendu := 0.0  ## projeté en l'air : on peut enchaîner
var _jongle := 0
var saisi := false   ## une exécution est en cours sur lui

@onready var visuel: Node2D = $Visuel
@onready var anim: AnimatedSprite2D = $Visuel/Anim
@onready var bouche: Marker2D = $Visuel/Bouche


func _ready() -> void:
	var d := Partie.niveau.difficulte
	vie = maxi(roundi(vie * (d.vie_boss if self is BossDestructeur else d.vie) * endurance), 1)
	vitesse *= d.vitesse
	vitesse_poursuite *= d.vitesse
	_rythme = d.rythme
	if not self is BossDestructeur:
		vitesse_poursuite *= INTENSITE.vitesse
		portee_vue *= INTENSITE.vue
		_rythme *= INTENSITE.rythme
	if elite_forcee:
		_devenir_elite()
	elif not Partie.niveau is Survie and peut_elite and d.elites[1] > 0 and Partie.niveau_actuel >= d.elites[0] and absi(hash(Vector2i(position))) % int(d.elites[1]) == 0:
		_devenir_elite()
	_vie_depart = vie
	_voix = scene_file_path.get_file().get_basename()
	_timbre = randf_range(0.9, 1.1) * (0.84 if elite else 1.0)
	garde = garde_max
	anim.animation_finished.connect(_fin_animation)
	anim.play(&"marche")


func _devenir_elite() -> void:
	elite = true
	vie = ceili(vie * 1.7)
	vitesse_poursuite *= 1.15
	delai_attaque *= 0.75
	pieces += 2
	degats = roundi(degats * 1.3)
	_teinte = Color(1.7, 0.75, 0.65)
	visuel.modulate = _teinte
	visuel.scale *= 1.12


func _physics_process(delta: float) -> void:
	var niveau := Partie.niveau
	var joueur := niveau.joueur
	var ecart := joueur.global_position - global_position
	if absf(ecart.x) > 1300.0:
		return  # trop loin : on économise du calcul (utile sur téléphone)
	if saisi:
		velocity = Vector2.ZERO
		return
	velocity.y = minf(velocity.y + (950.0 if suspendu > 0.0 else 1800.0) * delta, 900.0)
	if suspendu > 0.0:
		suspendu -= delta
		_etourdi = maxf(_etourdi, 0.1)
		if is_on_floor() and velocity.y >= 0.0:
			suspendu = 0.0
			_etourdi = 0.45
			_jongle = 0
	_eveil -= delta
	_attente -= delta * _rythme
	_etourdi -= delta
	_age_etiquette += delta
	_choc -= delta
	if sonne > 0.0:
		sonne -= delta
	elif garde < garde_max:
		_retour_garde -= delta
		if _retour_garde <= 0.0 and vivant:
			garde = garde_max
	if not vivant or _etourdi > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	else:
		_decider(delta, joueur, ecart)
	move_and_slide()
	visuel.scale.x = absf(visuel.scale.x) * sens
	if garde_max > 0 or vie < _vie_depart or sonne != 0.0:
		queue_redraw()
	if global_position.y > niveau.limite_basse + 200.0:
		queue_free()


func _draw() -> void:
	if not vivant:
		return
	if garde > 0:  # bouclier d'énergie, du côté où il regarde
		var c := Color(0.4, 0.85, 1.0, 0.35 + 0.55 * maxf(_choc, 0.0) / 0.15)
		draw_arc(Vector2(0, -hauteur * 0.5), hauteur * 0.62, -0.95 if sens > 0 else PI - 0.95, 0.95 if sens > 0 else PI + 0.95, 14, c, 3.0)
	if sonne > 0.0:
		for i in 3:
			var a := sonne * 7.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 16.0, -hauteur - 8.0 + sin(a) * 4.0), 2.5, Color(1.0, 0.9, 0.35))
	if achevable():  # losange rouge : la lame l'achève
		var k := 1.0 + 0.2 * sin(Time.get_ticks_msec() * 0.012)
		var c := Vector2(0, -hauteur - 32.0)
		for t in [[9.0, Color(0.08, 0.02, 0.02, 0.9)], [6.5, Color(1.0, 0.22, 0.14)], [2.5, Color(1.0, 0.85, 0.7)]]:
			var q: float = t[0] * k
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -q * 1.35), c + Vector2(q, 0), c + Vector2(0, q * 1.35), c + Vector2(-q, 0)]), t[1])
	if vie < _vie_depart and not self is BossDestructeur:
		var l := 34.0
		var p := Vector2(-l * 0.5, -hauteur - 18.0)
		draw_rect(Rect2(p - Vector2.ONE, Vector2(l + 2, 6)), Color(0.05, 0.04, 0.04, 0.85))
		draw_rect(Rect2(p, Vector2(l * maxf(vie, 0) / _vie_depart, 4)), Color(1.0, 0.6, 0.15) if elite else Color(0.86, 0.2, 0.14))


func _decider(delta: float, joueur: JoueurSoldat, ecart: Vector2) -> void:
	if _en_bond:
		_temps_bond += delta
		if not _coup_parti and absf(ecart.x) < 38.0 and absf(ecart.y) < 52.0:
			_coup_parti = true
			joueur.prendre_degats(degats, global_position)
		if _temps_bond > 0.1 and is_on_floor():
			_en_bond = false
			_attente = delai_attaque
		return
	if _preparation > 0.0:
		_preparation -= delta
		velocity.x = 0.0
		if _preparation <= 0.0:
			_en_bond = true
			_coup_parti = false
			_temps_bond = 0.0
			velocity = Vector2(sens * clampf(absf(ecart.x) * 2.05, 230.0, 430.0), -440.0)
			anim.play(&"saut")
		return
	if _attaque:
		velocity.x = 0.0
		if not _coup_parti and anim.frame >= image_du_coup:
			_coup_parti = true
			_porter_coup(joueur, ecart)
			_tirs_restants = rafale - 1
			_entre_tirs = 0.17
		elif _tirs_restants > 0:
			_entre_tirs -= delta
			if _entre_tirs <= 0.0:
				_tirs_restants -= 1
				_entre_tirs = 0.17
				_porter_coup(joueur, ecart)
		elif _coup_parti and not anim.is_playing():
			_fin_animation()  # la rafale a duré plus longtemps que l'animation
		return
	var voit := joueur.actif and ((absf(ecart.x) < portee_vue and absf(ecart.y) < 100.0) or (_eveil > 0.0 and absf(ecart.y) < 260.0))
	if voit:
		sens = signf(ecart.x) if absf(ecart.x) > 6.0 else sens
		if not _alerte:
			_alerte = true
			_crier("cri", -3.0)
			_prevenir_meute()
		if bondit and _attente <= 0.0 and is_on_floor() and absf(ecart.x) > 105.0 and absf(ecart.x) < 235.0 and Partie.niveau.marchable(global_position + Vector2(ecart.x, 8.0)):
			_preparation = 0.32
			_crier("cri")
			velocity.x = 0.0
			_jouer(&"repos")
			_prevenir()
			return
		# Le tireur garde ses distances.
		if tireur and absf(ecart.x) < 135.0 and _attente > 0.0 and is_on_floor() and Partie.niveau.marchable(global_position + Vector2(-sens * 30.0, 8.0)):
			velocity.x = -sens * vitesse_poursuite
			_jouer(&"marche")
			return
		if absf(ecart.x) < portee_attaque and absf(ecart.y) < 60.0:
			velocity.x = 0.0
			if _attente <= 0.0:
				_attaque = true
				_coup_parti = false
				_tirs_restants = 0
				anim.play(&"attaque")
				_crier("cri")
				_prevenir()
			else:
				_jouer(&"repos")
			return
		if _peut_avancer():
			velocity.x = sens * vitesse_poursuite
			_jouer(&"course")
		else:
			velocity.x = 0.0
			_jouer(&"repos")
		return
	_pause -= delta
	if _pause > 0.0:
		velocity.x = 0.0
		_jouer(&"repos")
	elif _peut_avancer():
		velocity.x = sens * vitesse
		_jouer(&"marche")
	else:
		sens = -sens
		_pause = 0.7


func _prevenir_meute() -> void:
	for e in get_tree().get_nodes_in_group("ennemis"):
		if e != self and e.vivant and not e._alerte and not e is BossDestructeur and e.global_position.distance_to(global_position) < RAYON_MEUTE:
			e._eveil = 4.0


# --- Prises des techniques (voir techniques.gd) ------------------------------------------
## Trop lourd pour être projeté ou tiré par le harpon.
func lourd() -> bool:
	return false


## Couché mais pas encore mort (les passagers de l'Aurore se relèvent).
func a_terre() -> bool:
	return false


func achevable() -> bool:
	return vivant and not saisi and not self is BossDestructeur and (sonne > 0.0 or (_vie_depart >= 5 and vie * 3 <= _vie_depart))


func projeter(force: float) -> void:
	if not vivant or lourd() or saisi:
		return
	velocity = Vector2(velocity.x * 0.25, -force)
	suspendu = 1.5
	_jongle = 0
	etourdir(0.5)


func etourdir(secondes: float) -> void:
	_attaque = false
	_preparation = 0.0
	_en_bond = false
	_etourdi = maxf(_etourdi, secondes)
	if vivant:
		anim.play(&"touche")


## Son coup vient d'être contré : sans défense, prêt à être achevé.
func etre_contre() -> void:
	garde = 0
	_retour_garde = 5.0
	sonne = 1.7
	etourdir(1.7)


## La voix de ce personnage : « cri » (il attaque), « mal » (touché) ou « mort ».
func _crier(sorte: String, volume_db := 0.0) -> void:
	var nom := _voix + "_" + sorte
	if Time.get_ticks_msec() < _silence or not Sons.VARIANTES.has(nom):
		return
	_silence = Time.get_ticks_msec() + 1600
	Sons.jouer(nom, 0.04, volume_db, _timbre)


## Éclair rouge juste avant l'attaque : c'est le moment d'esquiver.
func _prevenir() -> void:
	Partie.niveau.flash(global_position + Vector2(sens * 6.0, -hauteur * 0.85), Color(1.0, 0.2, 0.12), 0.8, 0.28)


func _peut_avancer() -> bool:
	if not is_on_floor():
		return true
	if is_on_wall() and get_wall_normal().x * sens < 0.0:
		return false
	return Partie.niveau.marchable(global_position + Vector2(sens * 26.0, 8.0))


func _porter_coup(joueur: JoueurSoldat, ecart: Vector2) -> void:
	if tireur:
		_tirer(Vector2(sens, 0))
	elif absf(ecart.x) < portee_attaque + 22.0 and absf(ecart.y) < 58.0:
		joueur.prendre_degats(degats, global_position)


func _tirer(direction: Vector2) -> void:
	var t := TIR.instantiate()
	t.direction = direction
	t.degats = degats
	t.position = bouche.global_position
	get_parent().add_child(t)
	Sons.jouer("tir_robot")


func _fin_animation() -> void:
	if not vivant:
		var fondu := create_tween()
		fondu.tween_interval(0.6)
		fondu.tween_property(self, "modulate:a", 0.0, 0.4)
		fondu.tween_callback(queue_free)
	elif anim.animation == &"attaque" and _tirs_restants <= 0:
		_attaque = false
		_attente = delai_attaque
		_jouer(&"repos")


## Vrai si cette hauteur correspond à la tête (il faut sauter pour l'atteindre).
func tete_en(y: float) -> bool:
	return y < global_position.y - hauteur * 0.84


func prendre_degats(n: int, origine := Vector2.INF, genre := &"balle", recul := 60.0, tete := false) -> void:
	if not vivant or (saisi and genre != &"execution"):
		return
	var cote := -sens
	if origine != Vector2.INF:
		cote = signf(global_position.x - origine.x)
	var niveau := Partie.niveau
	var centre := global_position + Vector2(0, -hauteur * 0.55)
	if garde > 0:
		if genre == &"balle" and cote * sens < 0.0:
			garde -= 1
			_choc = 0.15
			_retour_garde = 4.0
			niveau.effet_impact(centre + Vector2(sens * hauteur * 0.5, 0), &"electrique")
			Sons.jouer("parade", 0.12)
			if garde == 0:
				_briser_garde()
			return
		if genre != &"balle" and genre != &"pied":
			_briser_garde()
	var critique := tete or sonne > 0.0
	if sonne > 0.0:
		n *= 2
	vie -= n
	if _anim_touche:
		_anim_touche.kill()
	visuel.modulate = Color(3.0, 2.4, 2.2)
	_anim_touche = create_tween()
	_anim_touche.tween_property(visuel, "modulate", _teinte, 0.15)
	niveau.effet_impact(centre, &"electrique" if robot else &"sang")
	niveau.particules.jeter(centre, &"etincelles" if robot else &"sang", clampi(2 + n, 3, 8), cote)
	if genre != &"execution":
		_afficher(n, critique, tete)
	niveau.coup_porte(genre, suspendu > 0.0)
	_repousser(cote, recul, genre)
	if vie <= 0:
		_mourir()
		niveau.ennemi_tue(self, genre)
	else:
		_reagir()


func _briser_garde() -> void:
	garde = 0
	_retour_garde = 5.0
	sonne = 1.3
	_etourdi = 1.3
	_attaque = false
	anim.play(&"touche")
	Sons.jouer("garde_brisee")
	Partie.niveau.texte(global_position + Vector2(0, -hauteur - 52), "GARDE BRISÉE", Color(0.45, 0.9, 1.0), 15)


## Les dégâts reçus presque en même temps (chevrotine) s'additionnent dans un seul chiffre.
func _afficher(n: int, critique: bool, tete: bool) -> void:
	if _age_etiquette < 0.1 and is_instance_valid(_etiquette):
		_cumul += n
		_etiquette.text = str(_cumul)
		return
	_cumul = n
	_age_etiquette = 0.0
	var ou := global_position + Vector2(randf_range(-10, 10), -hauteur - 8)
	_etiquette = Partie.niveau.texte(ou, ("TÊTE ! %d" if tete else "%d") % n, Color(1.0, 0.8, 0.25) if critique else Color(1.0, 0.95, 0.88), 19 if critique else 15)


func _repousser(cote: float, recul: float, genre: StringName) -> void:
	if suspendu > 0.0 and _jongle < JONGLE_MAX and genre != &"plongeon":  # en l'air, chaque coup le retient
		_jongle += 1
		velocity = Vector2(cote * minf(recul, 90.0), -210.0 if genre in [&"lame", &"pompe", &"fente"] else -120.0)
		_etourdi = maxf(_etourdi, 0.3)
		return
	velocity.x = cote * recul
	if recul > 350.0 or genre == &"explosion":
		velocity.y = -230.0
	if genre != &"balle":  # un coup puissant interrompt l'attaque
		_attaque = false
		_preparation = 0.0
		_en_bond = false
		_etourdi = maxf(_etourdi, 0.34)


func _reagir() -> void:
	Sons.jouer("impact_metal" if robot else "impact")
	if randf() < 0.25:
		_crier("mal")
	_etourdi = maxf(_etourdi, 0.12)
	if not _attaque and not _en_bond and _preparation <= 0.0:
		anim.play(&"touche")


func _mourir() -> void:
	vivant = false
	velocity.y = minf(velocity.y, -170.0)
	queue_redraw()
	set_deferred("collision_layer", 0)
	anim.play(&"mort")
	Partie.niveau.particules.jeter(global_position + Vector2(0, -hauteur * 0.55), &"etincelles" if robot else &"sang", 14, 0.0, 1.25)
	if robot:
		Partie.niveau.effet_explosion(global_position + Vector2(0, -hauteur * 0.5), &"robot_emp", 1.6)
	_silence = 0
	if Sons.VARIANTES.has(_voix + "_mort"):
		_crier("mort")
	else:  # les boss
		Sons.jouer("explosion", 0.2)
	Partie.niveau.lacher_pieces(ou_lacher() + Vector2(0, -30), pieces)


## Où tombe ce qu'il transporte.
func ou_lacher() -> Vector2:
	return global_position


func _jouer(nom: StringName) -> void:
	if anim.animation != nom or not anim.is_playing():
		anim.play(nom)
