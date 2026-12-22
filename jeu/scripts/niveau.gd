class_name Niveau
extends Node2D
## Règles d'un niveau : score, clé, vies, réapparition, victoire, effets.

var HUD: PackedScene = load("res://jeu/interface/hud.tscn")
var PIECE: PackedScene = load("res://jeu/scenes/piece.tscn")
var MUNITIONS: PackedScene = load("res://jeu/scenes/munitions.tscn")
var CLE: PackedScene = load("res://jeu/scenes/cle.tscn")
const EXPLOSION := preload("res://scenes/effets/explosion_fx.tscn")
const IMPACT := preload("res://scenes/effets/impact_fx.tscn")
const TUILE := 64.0
const LUEUR := preload("res://jeu/images/apo/lueur.png")
const ADDITIF := preload("res://jeu/images/additif.tres")

@export var titre := ""
@export var vies := 3

var continues := 2  ## reprises possibles après un game over
var difficulte: Dictionary = Difficulte.LISTE[Difficulte.NORMAL]  ## fixée au début du niveau

var pieces := 0
var etoiles := 0
var a_la_cle := false
var duree := 0.0
var fini := false
var point_reapparition: Vector2
var limite_basse := 0.0
var hud: CanvasLayer
var boss: BossDestructeur
var _secousse := 0.0
var _boss_presente := false
var _presentation := false
var combo := 0
var meilleur_combo := 0
var tues := 0
var _temps_combo := 0.0
var _dernier_coup := 0.0

@onready var terrain: TileMapLayer = $Terrain
@onready var echelles: TileMapLayer = $Echelles
@onready var pieges: TileMapLayer = $Pieges
@onready var objets: Node2D = $Objets
@onready var joueur: JoueurSoldat = $Joueur
@onready var camera: Camera2D = $Joueur/Camera


func _enter_tree() -> void:
	Partie.niveau = self
	difficulte = Difficulte.LISTE[Partie.difficulte]
	vies = difficulte.vies
	continues = difficulte.continues


func _ready() -> void:
	var zone := terrain.get_used_rect()
	limite_basse = zone.end.y * TUILE
	camera.limit_left = int(zone.position.x * TUILE)
	camera.limit_right = int(zone.end.x * TUILE)
	camera.limit_bottom = int(limite_basse)
	_mur_invisible(zone.position.x * TUILE, Vector2.RIGHT)
	_mur_invisible(zone.end.x * TUILE, Vector2.LEFT)
	point_reapparition = joueur.global_position
	joueur.mort.connect(_joueur_mort)
	hud = HUD.instantiate()
	add_child(hud)
	hud.preparer(self)
	boss = get_node_or_null("Ennemis/Boss")
	if boss:
		boss.vie_boss_changee.connect(hud.montrer_boss)
		boss.vaincu.connect(_boss_vaincu)
	for i in Partie.NIVEAUX.size():
		if Partie.NIVEAUX[i].scene == scene_file_path:
			Partie.niveau_actuel = i
	Sons.musique(Partie.NIVEAUX[Partie.niveau_actuel].musique)
	joueur.equiper(Partie.niveau_actuel)
	message("%d. %s" % [Partie.niveau_actuel + 1, titre], 2.2)


func _process(delta: float) -> void:
	if not fini:
		duree += delta
	if combo > 0:
		_temps_combo -= delta
		if _temps_combo <= 0.0:
			casser_combo()
	_secousse = move_toward(_secousse, 0.0, 26.0 * delta)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _secousse


func _mur_invisible(x: float, normale: Vector2) -> void:
	var mur := StaticBody2D.new()
	mur.collision_layer = 8
	var forme := CollisionShape2D.new()
	var ligne := WorldBoundaryShape2D.new()
	ligne.normal = normale
	forme.shape = ligne
	mur.position.x = x
	mur.add_child(forme)
	add_child(mur)


# --- Questions posées au décor -------------------------------------------------
func _case(p: Vector2) -> Vector2i:
	return Vector2i((p / TUILE).floor())


func echelle_en(p: Vector2) -> bool:
	return echelles.get_cell_source_id(_case(p)) != -1


func piques_en(p: Vector2) -> bool:
	return pieges.get_cell_source_id(_case(p)) != -1 and fposmod(p.y, TUILE) > 34.0


func marchable(p: Vector2) -> bool:
	return terrain.get_cell_source_id(_case(p)) != -1 and not piques_en(p + Vector2(0, -14))


func centre_colonne(x: float) -> float:
	return (floorf(x / TUILE) + 0.5) * TUILE


## Vrai si on peut y réapparaître sans danger (sol fixe des deux côtés, sans piques).
func sol_sur(p: Vector2) -> bool:
	return marchable(p + Vector2(-40, 8)) and marchable(p + Vector2(40, 8)) and marchable(p + Vector2(0, 8))


# --- Score ----------------------------------------------------------------------
func ajouter_piece() -> void:
	pieces += 1
	if pieces % 50 == 0:
		vies += 1
		message("Vie supplémentaire !", 1.6)
	hud.actualiser()


func ajouter_etoile() -> void:
	message("Plaque retrouvée : %s" % Histoire.PLAQUES[(Partie.niveau_actuel * 3 + etoiles) % Histoire.PLAQUES.size()], 2.0)
	etoiles += 1
	hud.actualiser()


func prendre_cle() -> void:
	a_la_cle = true
	hud.actualiser()
	message("Carte d'accès trouvée : va au coffre !", 2.2)


func lacher_pieces(ou: Vector2, nombre: int) -> void:
	for i in nombre:
		var p := PIECE.instantiate()
		p.position = ou + Vector2((i - (nombre - 1) * 0.5) * 34.0, 0)
		objets.add_child.call_deferred(p)


# --- Combat -----------------------------------------------------------------------
const PALIERS := {10: "SAUVAGE !", 20: "BRUTAL !", 35: "APOCALYPTIQUE !"}


func coup_porte(genre: StringName) -> void:
	if duree - _dernier_coup < 0.04 and combo > 0:
		return  # les plombs d'une même cartouche comptent pour un seul coup
	_dernier_coup = duree
	combo += 1
	meilleur_combo = maxi(meilleur_combo, combo)
	_temps_combo = 3.0
	joueur.gagner_fureur(4.0 if genre == &"lame" else 2.0)
	hud.montrer_combo(combo, PALIERS.get(combo, ""))


func casser_combo() -> void:
	combo = 0
	hud.montrer_combo(0, "")


func ennemi_tue(e: Ennemi, genre: StringName) -> void:
	tues += 1
	joueur.gagner_fureur(20.0 if genre in [&"lame", &"renvoi", &"pied"] else 12.0)
	var ou := e.global_position + Vector2(0, -34)
	if combo >= 10:  # un long combo rapporte des capsules en plus
		lacher_pieces(ou + Vector2(0, -34), mini(combo / 10, 3))
	if e.elite or randf() < 0.25:
		lacher_munitions(ou + Vector2(26, 0))
	if genre in [&"lame", &"pompe", &"plasma"]:
		Partie.ralentir(0.08, 0.06)


func lacher_munitions(ou: Vector2) -> void:
	var m := MUNITIONS.instantiate()
	m.position = ou
	objets.add_child.call_deferred(m)


## Petit texte qui s'envole (dégâts, « ESQUIVE PARFAITE »...).
func texte(ou: Vector2, contenu: String, couleur: Color, taille: int) -> Label:
	var l := Interface.texte(contenu, taille, couleur)
	l.z_index = 20
	l.size = Vector2(240, 30)
	l.position = ou - Vector2(120, 26)
	l.pivot_offset = Vector2(120, 15)
	l.scale = Vector2.ONE * 1.5
	add_child(l)
	var a := l.create_tween()
	a.tween_property(l, "scale", Vector2.ONE, 0.1)
	a.parallel().tween_property(l, "position:y", l.position.y - 30.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	a.tween_property(l, "modulate:a", 0.0, 0.2)
	a.tween_callback(l.queue_free)
	return l


# --- Fin de partie ----------------------------------------------------------------
func _joueur_mort() -> void:
	vies -= 1
	hud.actualiser()
	await get_tree().create_timer(1.3).timeout
	if vies <= 0:
		fini = true
		Partie.ralentir(1.0, 0.01)
		Sons.musique("")
		Sons.jouer("gameover", 0.0)
		hud.montrer_defaite()
		return
	_remettre_en_jeu()


## Game over : on peut repartir du dernier feu, contre la moitié de sa ferraille.
func continuer() -> void:
	if continues <= 0 or not fini:
		return
	continues -= 1
	vies = difficulte.vies
	pieces /= 2
	fini = false
	_remettre_en_jeu()
	hud.actualiser()
	Sons.musique(Partie.NIVEAUX[Partie.niveau_actuel].musique)


func _remettre_en_jeu() -> void:
	if boss and boss.vivant and boss.eveille:
		boss.reinitialiser()
		get_tree().call_group("renforts", "queue_free")
		hud.cacher_boss()
		Sons.musique(Partie.NIVEAUX[Partie.niveau_actuel].musique)
	joueur.reapparaitre(point_reapparition)


func gagner() -> void:
	if fini:
		return
	fini = true
	joueur.actif = false
	joueur.anim.play(&"repos")
	Sons.musique("")
	Sons.jouer("victoire", 0.0)
	effet_explosion(joueur.global_position + Vector2(0, -60), &"craftpix_deux_couleurs", 1.0)
	Partie.terminer_niveau(etoiles, pieces, duree)
	await get_tree().create_timer(1.0).timeout
	hud.montrer_victoire()


func commencer_boss() -> void:
	if not boss or not boss.vivant or boss.eveille or _presentation:
		return
	if Partie.cinematiques and not _boss_presente:
		_boss_presente = true
		_presentation = true
		await _presenter_boss()
		_presentation = false
	boss.reveiller()


## Petite scène avant le combat : la caméra va vers le boss, puis revient.
func _presenter_boss() -> void:
	get_tree().paused = true
	Sons.musique("")
	var ecart := clampf(boss.global_position.x - joueur.global_position.x, -700.0, 700.0)
	var vers := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	vers.tween_property(camera, "offset", Vector2(ecart * 0.6, 0), 0.9).set_trans(Tween.TRANS_SINE)
	await hud.dialogue(Histoire.BOSS)
	var retour := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	retour.tween_property(camera, "offset", Vector2.ZERO, 0.35)
	await retour.finished
	get_tree().paused = false


func _boss_vaincu() -> void:
	hud.cacher_boss()
	Partie.ralentir(0.25, 1.1)
	Sons.musique("menu")  # le calme après la bataille
	var cle := CLE.instantiate()
	cle.position = boss.global_position + Vector2(0, -50)
	objets.add_child.call_deferred(cle)


## Bref éclair de lumière (tirs, explosions).
func flash(ou: Vector2, couleur: Color, taille: float, secondes: float) -> void:
	var l := Sprite2D.new()
	l.texture = LUEUR
	l.material = ADDITIF
	l.modulate = couleur
	l.position = ou
	l.scale = Vector2.ONE * taille
	l.z_index = 4
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(l)
	var a := create_tween()
	a.tween_property(l, "modulate:a", 0.0, secondes)
	a.tween_callback(l.queue_free)


# --- Effets -------------------------------------------------------------------------
func message(texte: String, secondes: float) -> void:
	hud.message(texte, secondes)


func aide(texte: String) -> void:
	hud.aide(texte)


func secouer(force: float) -> void:
	_secousse = maxf(_secousse, force)


func effet_impact(ou: Vector2, genre: StringName) -> void:
	_effet(IMPACT, ou, genre, 1.0)


func effet_explosion(ou: Vector2, genre: StringName, taille: float) -> void:
	_effet(EXPLOSION, ou, genre, taille)


func _effet(scene: PackedScene, ou: Vector2, genre: StringName, taille: float) -> void:
	var fx := scene.instantiate()
	fx.animation_par_defaut = genre
	fx.position = ou
	fx.scale = Vector2.ONE * taille
	fx.z_index = 5
	add_child(fx)


func exploser(ou: Vector2, rayon: float, degats: int, blesse_joueur: bool) -> void:
	effet_explosion(ou, &"rpg_baril", rayon / 48.0)
	flash(ou, Color(1.0, 0.6, 0.25), rayon / 26.0, 0.45)
	secouer(9.0)
	Sons.jouer("explosion")
	var cercle := CircleShape2D.new()
	cercle.radius = rayon
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = cercle
	q.transform = Transform2D(0.0, ou)
	q.collision_mask = 4 | 8 | (1 if blesse_joueur else 0)
	for r in get_world_2d().direct_space_state.intersect_shape(q, 40):
		var c: Object = r.collider
		if c is JoueurSoldat:
			c.prendre_degats(25, ou)
		elif c.has_method("prendre_degats"):
			if c is Ennemi:
				c.prendre_degats(degats, ou, &"explosion", 300.0)
			else:
				c.prendre_degats(degats, ou)
