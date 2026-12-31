class_name Survie
extends Niveau
## Mode Survie : une arène, une seule vie, des vagues sans fin de plus en plus dures.
## Toutes les 5 vagues, un boss. Le record et la ferraille sont gardés.

const PAUSE := 4.0
## [scène, à partir de la vague, coût] : une vague dépense un budget qui grandit.
const TROUPES := [["zombie_homme", 1, 2], ["zombie_femme", 1, 2], ["zombie_sauvage", 2, 3], ["robot_fantassin", 3, 4], ["zombie_instable", 4, 3], ["drone", 5, 4], ["robot_lame", 6, 5], ["passager", 7, 4]]
const MAX_ENSEMBLE := 9  ## ennemis en même temps (les téléphones doivent suivre)

var vague := 0
var record_battu := false
var _a_venir: Array[String] = []
var _attente := 2.5
var _entre_arrivees := 0.0
var _en_vague := false
var _milieu := 0.0
var _demi := 0.0
var _perche := 0.0  ## temps passé en hauteur, hors d'atteinte des zombies


func _enter_tree() -> void:
	super()
	vies = 1
	continues = 0


func _demarrer() -> void:
	Sons.musique("nuit")
	joueur.equiper(99)
	var zone := terrain.get_used_rect()
	_milieu = (zone.position.x + zone.size.x * 0.5) * TUILE
	_demi = zone.size.x * 0.5 * TUILE - 260.0  # sans les murs
	joueur.global_position = Vector2(_milieu, _sol_en(_milieu) - 4.0)
	point_reapparition = joueur.global_position
	camera.reset_smoothing()
	message("SURVIE", 1.8)
	hud.actualiser()


func recommencer() -> void:
	Partie.jouer_survie()


func _process(delta: float) -> void:
	super(delta)
	if fini or not joueur.actif:
		return
	if not _en_vague:
		_attente -= delta
		if _attente <= 0.0:
			_lancer_vague()
		return
	_entre_arrivees -= delta
	var vivants := _vivants()
	_deloger(delta, vivants)
	if not _a_venir.is_empty() and _entre_arrivees <= 0.0 and vivants < MAX_ENSEMBLE:
		_entre_arrivees = maxf(0.35, 1.1 - vague * 0.05)
		_arriver(_a_venir.pop_back())
	elif _a_venir.is_empty() and vivants == 0:
		_finir_vague()


## Rester perché sur les passerelles attire un drone.
func _deloger(delta: float, vivants: int) -> void:
	var p := joueur.global_position
	if p.y > _sol_en(p.x) - 100.0:
		_perche = maxf(_perche - 2.0 * delta, 0.0)
		return
	_perche += delta
	if _perche > 7.0 and vivants < MAX_ENSEMBLE:
		_perche = 0.0
		_arriver("drone").pieces = 0


func _vivants() -> int:
	return $Ennemis.get_children().filter(func(e): return e is Ennemi and e.vivant and not e.is_queued_for_deletion()).size()


## Ce que contient une vague : mélange tiré au sort, budget croissant.
func composer(numero: int) -> Array[String]:
	var liste: Array[String] = []
	var budget := 5 + numero * 3
	if numero % 5 == 0:
		budget /= 3
	var choix := TROUPES.filter(func(t): return numero >= t[1])
	while budget >= 2:
		var t: Array = choix.pick_random()
		if t[2] > budget:
			t = TROUPES[0]
		liste.append(t[0])
		budget -= t[2]
	return liste


func _lancer_vague() -> void:
	vague += 1
	_en_vague = true
	_a_venir = composer(vague)
	Sons.jouer("horde", 0.05)
	message("VAGUE %d" % vague, 1.4)
	hud.actualiser()
	if vague % 5 == 0:
		_faire_venir_boss()


func _arriver(nom: String) -> Ennemi:
	var e: Ennemi = load("res://jeu/scenes/%s.tscn" % nom).instantiate()
	# Du côté opposé au joueur le plus souvent, jamais sur lui.
	var cote: float = -signf(joueur.global_position.x - _milieu) if randf() < 0.7 else [-1.0, 1.0].pick_random()
	if cote == 0.0:
		cote = 1.0
	var x := _milieu + cote * randf_range(_demi * 0.7, _demi)
	if absf(x - joueur.global_position.x) < 320.0:
		x = _milieu - cote * _demi
	e.position = Vector2(x, _sol_en(x) - (170.0 if nom == "drone" else 4.0))
	e.elite_forcee = e.peut_elite and vague >= 6 and randf() < minf(0.1 + vague * 0.02, 0.5)
	e.portee_vue = 4000.0
	e.endurance = 1.0 + maxf(vague - 5, 0) * 0.06
	$Ennemis.add_child(e)
	effet_explosion(e.position + Vector2(0, -30), &"fumee", 1.0)
	return e


func _sol_en(x: float) -> float:
	for y in range(terrain.get_used_rect().position.y, terrain.get_used_rect().end.y):
		var c := terrain.get_cell_atlas_coords(Vector2i(int(x / TUILE), y))
		if c != Vector2i(-1, -1) and not (c.y == 1 and c.x <= 2):
			return y * TUILE
	return limite_basse


func _faire_venir_boss() -> void:
	var b: BossDestructeur = load("res://jeu/scenes/%s.tscn" % ["boss_mere", "boss_destructeur", "boss_faucheur"][(vague / 5) % 3]).instantiate()
	var cote := -signf(joueur.global_position.x - _milieu)
	b.position = Vector2(_milieu + (cote if cote != 0.0 else 1.0) * _demi * 0.55, 0)
	b.position.y = _sol_en(b.position.x) - 4.0
	b.endurance = 0.55 + vague * 0.03
	$Ennemis.add_child(b)
	b.recentrer(_milieu, _demi)
	boss = b
	b.vie_boss_changee.connect(hud.montrer_boss)
	b.vaincu.connect(_boss_vaincu)
	effet_explosion(b.position + Vector2(0, -60), &"fumee", 2.4)
	secouer(10.0)
	b.reveiller()


func _boss_vaincu() -> void:
	hud.cacher_boss()
	Partie.ralentir(0.25, 1.0)
	Sons.musique("nuit")
	boss = null


func _finir_vague() -> void:
	_en_vague = false
	_attente = PAUSE
	_noter()
	message("VAGUE %d REPOUSSÉE" % vague, 1.6)
	Sons.jouer("vague_finie", 0.0)
	var ou := Vector2(_milieu, 0)
	ou.y = _sol_en(_milieu) - 40.0
	lacher_munitions(ou + Vector2(-60, 0))
	if vague % 2 == 0:
		_poser_objet("coeur", ou)
	if vague % 3 == 0:
		_poser_objet("grenades", ou + Vector2(60, 0))


func _poser_objet(nom: String, ou: Vector2) -> void:
	var o: Node2D = load("res://jeu/scenes/%s.tscn" % nom).instantiate()
	o.position = ou
	objets.add_child.call_deferred(o)


## Le record compte les vagues repoussées ; il est gardé tout de suite, même si on quitte.
func _noter() -> void:
	if vague > Partie.record_survie:
		Partie.record_survie = vague
		record_battu = true
		Partie.sauvegarder()


func vagues_tenues() -> int:
	return vague - 1 if _en_vague else vague


func ajouter_piece() -> void:
	pieces += 1  # pas de vie supplémentaire ici
	hud.actualiser()


func _joueur_mort() -> void:
	vies = 0
	fini = true
	hud.actualiser()
	Partie.pieces += pieces
	Partie.sauvegarder()
	await get_tree().create_timer(1.3).timeout
	Partie.ralentir(1.0, 0.01)
	Sons.musique("")
	Sons.jouer("gameover", 0.0)
	hud.montrer_defaite()


func gagner() -> void:
	pass  # la survie n'a pas de fin
