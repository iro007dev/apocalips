class_name Embuscade
extends Node2D
## Embuscade : deux barrières se ferment, des vagues arrivent, et la voie se rouvre quand tout est tombé.
## Placée par niveau.gd d'après la table PLACES (colonne centrale, demi-largeur en tuiles).

## niveau (0 = le premier) -> [colonne du centre, demi-largeur, vagues]. Une vague = liste de scènes.
const PLACES := {
	0: [134, 6, [["zombie_homme", "zombie_homme"], ["zombie_femme", "zombie_homme", "zombie_femme"]]],
	1: [65, 5, [["zombie_sauvage", "zombie_sauvage"], ["zombie_femme", "zombie_homme", "zombie_femme", "zombie_sauvage"]]],
	2: [118, 5, [["robot_fantassin", "robot_fantassin"], ["zombie_homme", "robot_lame", "zombie_homme"]]],
	3: [63, 5, [["zombie_femme", "zombie_femme", "zombie_homme"], ["zombie_sauvage", "robot_lame", "zombie_sauvage"]]],
	4: [127, 5, [["robot_fantassin", "zombie_femme", "zombie_femme"], ["robot_lame", "robot_lame"], ["zombie_sauvage", "zombie_sauvage", "zombie_sauvage"]]],
	5: [56, 5, [["zombie_sauvage", "zombie_sauvage", "robot_fantassin"], ["robot_lame", "zombie_femme", "zombie_femme", "robot_lame"]]],
	6: [78, 5, [["zombie_instable", "zombie_homme", "zombie_homme"], ["drone", "zombie_femme", "zombie_femme"], ["zombie_instable", "zombie_sauvage", "zombie_sauvage"]]],
	7: [111, 6, [["robot_fantassin", "drone", "robot_fantassin"], ["zombie_instable", "robot_lame", "zombie_sauvage", "zombie_sauvage"]]],
	8: [61, 6, [["drone", "robot_lame", "drone"], ["zombie_femme", "zombie_instable", "zombie_femme", "zombie_instable"], ["robot_lame", "robot_lame", "robot_fantassin"]]],
	9: [55, 7, [["passager", "passager"], ["zombie_sauvage", "passager", "zombie_sauvage", "drone"], ["robot_lame", "passager", "robot_lame"]]],
	10: [68, 6, [["passager", "robot_fantassin", "passager"], ["drone", "robot_lame", "drone"], ["passager", "passager", "passager", "robot_lame"]]],
	11: [67, 7, [["passager", "passager", "drone"], ["robot_lame", "robot_lame", "zombie_instable"], ["passager", "passager", "passager", "robot_fantassin", "drone"]]],
}
const SECURITE := 50.0  ## au-delà, on rouvre quoi qu'il arrive : personne ne reste enfermé

var demi := 6
var vagues: Array = []
var active := false
var finie := false
var _vague := -1
var _entre := 0.0
var _file: Array = []
var _miens: Array[Ennemi] = []
var _murs: Array[StaticBody2D] = []
var _duree := 0.0
var _haut := 0.0


func _ready() -> void:
	z_index = 2
	var z := Area2D.new()
	z.collision_layer = 0
	z.collision_mask = 1
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(70, 900)
	f.shape = r
	f.position.y = -430
	z.add_child(f)
	add_child(z)
	z.body_entered.connect(func(c): if c is JoueurSoldat and c.actif: _fermer.call_deferred())
	Partie.niveau.joueur.mort.connect(_annuler)


func _fermer() -> void:
	if active or finie or Partie.niveau.fini:
		return
	active = true
	_vague = -1
	_entre = 0.5
	_duree = 0.0
	_haut = 0.0
	for cote in [-1.0, 1.0]:
		var m := StaticBody2D.new()
		m.collision_layer = 8
		m.collision_mask = 0
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(18, 1400)
		f.shape = r
		f.position.y = -640
		m.add_child(f)
		m.position.x = cote * demi * Niveau.TUILE
		add_child(m)
		_murs.append(m)
	# Un ennemi déjà là ne doit pas rester coincé derrière : seuls comptent ceux des vagues.
	Sons.jouer("horde", 0.05)
	Sons.jouer("machine", 0.05, -4.0)
	Partie.niveau.message("EMBUSCADE !", 1.1)
	Partie.niveau.secouer(7.0)


func _physics_process(delta: float) -> void:
	if not active:
		return
	_haut = move_toward(_haut, 1.0, 4.0 * delta)
	queue_redraw()
	_duree += delta
	_entre -= delta
	_miens = _miens.filter(func(e): return is_instance_valid(e) and e.vivant and not e.is_queued_for_deletion())
	if _entre > 0.0:
		return
	if not _file.is_empty():
		_entre = 0.32
		_arriver(_file.pop_front())
	elif _miens.is_empty() or _duree > SECURITE:
		if _vague + 1 >= vagues.size() or _duree > SECURITE:
			_ouvrir(true)
		else:
			_vague += 1
			_file = vagues[_vague].duplicate()
			_entre = 0.45


func _arriver(nom: String) -> void:
	var niveau := Partie.niveau
	var e: Ennemi = load("res://jeu/scenes/%s.tscn" % nom).instantiate()
	var bord := (demi - 1.1) * Niveau.TUILE
	var cote := -signf(niveau.joueur.global_position.x - global_position.x)
	if cote == 0.0 or _file.size() % 2 == 1:
		cote = -cote if cote != 0.0 else 1.0
	var x := cote * bord
	if absf(global_position.x + x - niveau.joueur.global_position.x) < 130.0:
		x = -x
	e.position = global_position + Vector2(x, -210.0 if nom == "drone" else -4.0)
	e.portee_vue = 2000.0
	niveau.get_node("Ennemis").add_child(e)
	_miens.append(e)
	niveau.effet_explosion(e.position + Vector2(0, -30), &"fumee", 1.1)
	niveau.flash(e.position + Vector2(0, -34), Color(1.0, 0.25, 0.15), 1.8, 0.3)


func _ouvrir(gagne: bool) -> void:
	active = false
	for m in _murs:
		m.queue_free()
	_murs.clear()
	queue_redraw()
	if not gagne:
		return
	finie = true
	var niveau := Partie.niveau
	niveau.message("VOIE LIBRE", 1.2)
	Sons.jouer("vague_finie", 0.0)
	Partie.ralentir(0.25, 0.6)
	niveau.noter_style(&"embuscade", 40.0)
	niveau.lacher_pieces(global_position + Vector2(0, -70), 5)
	niveau.lacher_munitions(global_position + Vector2(-60, -60))


## Mort pendant l'embuscade : tout se range, elle recommencera.
func _annuler() -> void:
	if not active:
		return
	for e in _miens:
		if is_instance_valid(e):
			e.queue_free()
	_miens.clear()
	_file.clear()
	_ouvrir(false)


func _draw() -> void:
	if not active:
		return
	for cote in [-1.0, 1.0]:
		var x: float = cote * demi * Niveau.TUILE
		var h := 620.0 * _haut
		var bat := 0.6 + 0.4 * sin(_duree * 9.0)
		draw_rect(Rect2(x - 12, -h, 24, h), Color(1.0, 0.15, 0.08, 0.10 + 0.06 * bat))
		draw_rect(Rect2(x - 2, -h, 4, h), Color(1.0, 0.4, 0.25, 0.75 * bat + 0.2))
		for k in 7:  # chevrons qui montent
			var y := -fposmod(k * 90.0 + _duree * 130.0, 620.0) * _haut
			draw_polyline(PackedVector2Array([Vector2(x - 11, y), Vector2(x, y - 11), Vector2(x + 11, y)]), Color(1.0, 0.55, 0.35, 0.8), 3.0)
