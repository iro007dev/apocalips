class_name BossDestructeur
extends Ennemi
## Boss final : salves de tirs, charge, onde de choc et renforts à mi-vie.
## S'il rate sa charge, il reste sonné : c'est le moment de frapper (dégâts doublés).

const ONDE := preload("res://jeu/scripts/onde_choc.gd")

signal vie_boss_changee(vie: int, maximum: int)
signal vaincu

@export var scene_renfort: PackedScene
@export var demi_arene := 560.0
@export var nom_boss := "LE DESTRUCTEUR"
@export var musique := "boss"

var eveille := false
var _vie_max := 0
var _origine_x := 0.0
var _salve := 0
var _charge := 0.0
var _touche_charge := false
var _renforts_faits := false
var _tour := 0
var _frappe_sol := 0.0
var _enrage := false  ## sous le quart de sa vie : tout va plus vite


func _ready() -> void:
	super()
	_vie_max = vie
	_origine_x = global_position.x
	anim.play(&"repos")


func reveiller() -> void:
	if eveille:
		return
	eveille = true
	_attente = 1.2
	Sons.musique(musique)
	vie_boss_changee.emit(vie, _vie_max)


## Mode Survie : l'arène n'est pas centrée sur l'endroit où le boss apparaît.
func recentrer(milieu: float, demi: float) -> void:
	_origine_x = milieu
	demi_arene = demi


func reinitialiser() -> void:
	eveille = false
	_attaque = false
	_charge = 0.0
	_frappe_sol = 0.0
	sonne = 0.0
	_renforts_faits = false
	if _enrage:
		_enrage = false
		_rythme /= 1.35
		vitesse /= 1.25
		visuel.modulate = Color.WHITE
		_teinte = Color.WHITE
	vie = _vie_max
	global_position.x = _origine_x
	velocity = Vector2.ZERO
	anim.play(&"repos")


func _decider(delta: float, joueur: JoueurSoldat, ecart: Vector2) -> void:
	if not eveille or not joueur.actif:
		velocity.x = 0.0
		_jouer(&"repos")
		return
	var furieux := vie * 2 <= _vie_max
	if sonne > 0.0:
		velocity.x = 0.0
		_jouer(&"touche")
		return
	if _frappe_sol > 0.0:
		_frappe_sol -= delta
		velocity.x = 0.0
		if _frappe_sol <= 0.0:
			_frapper_sol()
		return
	if _charge > 0.0:
		_charge -= delta
		velocity.x = sens * (430.0 if furieux else 350.0)
		if not _touche_charge and absf(ecart.x) < 60.0 and absf(ecart.y) < 95.0:
			_touche_charge = true
			joueur.prendre_degats(25, global_position)
		if is_on_wall() or absf(global_position.x + velocity.x * delta - _origine_x) > demi_arene:
			velocity.x = 0.0
			_charge = 0.0
		if _charge <= 0.0:
			_attente = 0.8 if furieux else 1.2
			_jouer(&"repos")
			if not _touche_charge:
				sonne = 1.4 if furieux else 1.9
				Partie.niveau.texte(global_position + Vector2(0, -hauteur - 20), "SONNÉ !", Color(1.0, 0.85, 0.3), 22)
				Partie.niveau.secouer(6.0)
		return
	if _attaque:
		velocity.x = 0.0
		if not _coup_parti and anim.frame >= image_du_coup:
			_coup_parti = true
			# Tir tantôt bas (à sauter), tantôt haut (rester au sol).
			_tirer(Vector2(sens, 0))
			if furieux:
				_tirer(Vector2(sens, -0.32).normalized())
		return
	sens = signf(ecart.x) if absf(ecart.x) > 10.0 else sens
	if _attente > 0.0:
		var avance := absf(ecart.x) > 170.0 and absf(global_position.x + sens * 20.0 - _origine_x) < demi_arene
		velocity.x = sens * vitesse if avance else 0.0
		_jouer(&"marche" if avance else &"repos")
		return
	if furieux and not _renforts_faits:
		_renforts_faits = true
		for cote in [-1.0, 1.0]:
			var r: Ennemi = scene_renfort.instantiate()
			r.position = Vector2(_origine_x + cote * (demi_arene - 60.0), global_position.y - 20.0)
			r.portee_vue = 1500.0
			r.add_to_group("renforts")
			get_parent().add_child(r)
			Partie.niveau.effet_explosion(r.position + Vector2(0, -30), &"fumee", 1.0)
	if _salve <= 0:
		_tour += 1
		if _tour % 2 == 0 or absf(ecart.x) < 110.0:
			_salve = 2
			_frappe_sol = 0.4 if furieux else 0.55
			anim.play(&"frappe")
			_prevenir()
			return
	if _salve <= 0 and (absf(ecart.x) < 260.0 or randf() < 0.45):
		_charge = 1.1
		_touche_charge = false
		_salve = 3 if furieux else 2
		anim.play(&"charge")
		Sons.jouer("machine", 0.08)
	else:
		_salve -= 1
		_attaque = true
		_coup_parti = false
		anim.play(&"attaque")


func _frapper_sol() -> void:
	_attente = 0.7
	Sons.jouer("explosion", 0.1)
	Partie.niveau.secouer(8.0)
	Partie.niveau.flash(global_position + Vector2(sens * 40.0, -10), Color(1.0, 0.6, 0.25), 2.5, 0.25)
	for cote in [-1.0, 1.0]:
		var o := ONDE.new()
		o.sens = cote
		o.position = global_position + Vector2(cote * 46.0, 0)
		get_parent().add_child(o)


func _repousser(_cote: float, _recul: float, _genre: StringName) -> void:
	pass  # trop lourd pour être repoussé


func _fin_animation() -> void:
	if vivant and anim.animation == &"attaque":
		_attaque = false
		_attente = 0.12 if _salve > 0 else 1.0
	else:
		super()


func prendre_degats(n: int, origine := Vector2.INF, genre := &"balle", recul := 60.0, tete := false) -> void:
	if not eveille:
		return
	super(n, origine, genre, recul, tete)
	vie_boss_changee.emit(maxi(vie, 0), _vie_max)
	if vivant and not _enrage and vie * 4 <= _vie_max and not self is BossMere:
		_enrage = true
		_rythme *= 1.35
		vitesse *= 1.25
		_teinte = Color(1.6, 0.7, 0.6)
		Partie.niveau.message("IL ENRAGE !", 1.2)
		Partie.niveau.secouer(10.0)
		Partie.niveau.anneau(global_position + Vector2(0, -hauteur * 0.5), 200.0, Color(1.0, 0.3, 0.2))
		Sons.jouer("machine", 0.05)


func lourd() -> bool:
	return true


## Un boss contré ne tombe pas : il perd l'initiative et un peu de sa garde.
func etre_contre() -> void:
	garde = maxi(garde - 3, 0)
	prendre_degats(3, Vector2.INF, &"contre")


func _reagir() -> void:
	Sons.jouer("impact_metal")


func _mourir() -> void:
	super()
	for r in get_tree().get_nodes_in_group("renforts"):
		r.prendre_degats(99, Vector2.INF, &"explosion")
	Partie.niveau.effet_explosion(global_position + Vector2(0, -60), &"craftpix_nucleaire", 1.3)
	Partie.niveau.secouer(14.0)
	vaincu.emit()
