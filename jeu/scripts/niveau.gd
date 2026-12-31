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
var nom_boss := ""  ## gardé pour l'écran de victoire, quand le boss a disparu
var particules: Particules
var enneige := false
var _secousse := 0.0
var _zoom := 1.3
var _boss_presente := false
var _presentation := false
var combo := 0
var meilleur_combo := 0
var tues := 0
var _temps_combo := 0.0
var _dernier_coup := 0.0
var style := 0.0          ## points de style : montent en variant les coups, baissent avec le temps
var rang := 0             ## numéro dans RANGS
var meilleur_rang := 0
var _derniers_genres: Array[StringName] = []
var _repit_style := 0.0
var _gros_plan := 0.0
var _gros_plan_t := 0.0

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
	Atelier.appliquer(joueur)
	particules = Particules.new()
	particules.name = "Particules"
	add_child(particules)
	var ambiance := get_node_or_null("Ambiance")
	if ambiance and ambiance.meteo not in ["aucune", "cendres"] or ambiance and ambiance.has_meta("sombre"):  # nuit ou tempête : lampe torche
		enneige = ambiance.meteo == "neige"
		_allumer_lampe()
	hud = HUD.instantiate()
	add_child(hud)
	hud.preparer(self)
	boss = get_node_or_null("Ennemis/Boss")
	if boss:
		nom_boss = boss.nom_boss
		boss.vie_boss_changee.connect(hud.montrer_boss)
		boss.vaincu.connect(_boss_vaincu)
	for i in Partie.NIVEAUX.size():
		if Partie.NIVEAUX[i].scene == scene_file_path:
			Partie.niveau_actuel = i
	_garnir()
	_demarrer()


## Le journal et l'embuscade du niveau, posés d'après les tables d'histoire.gd et d'embuscade.gd.
func _garnir() -> void:
	if self is Survie:
		return
	var i := Partie.niveau_actuel
	if i < Histoire.PLACES_JOURNAUX.size() and not Partie.journaux.has(i):
		var place: Array = Histoire.PLACES_JOURNAUX[i]
		var o := Journal.new()
		o.name = "Journal"
		o.numero = i
		o.position = Vector2((place[0] + 0.5) * TUILE, sol_colonne(place[0]) - place[1] * TUILE - 34.0)
		add_child(o)
	if Embuscade.PLACES.has(i):
		var e: Array = Embuscade.PLACES[i]
		var piege := Embuscade.new()
		piege.name = "Embuscade"
		piege.demi = e[1]
		piege.vagues = e[2]
		piege.position = Vector2((e[0] + 0.5) * TUILE, sol_colonne(e[0]))
		add_child(piege)


## Hauteur (en pixels) du sol plein dans cette colonne, sans compter les passerelles.
func sol_colonne(colonne: int) -> float:
	var y := int(limite_basse / TUILE) - 1
	while terrain.get_cell_source_id(Vector2i(colonne, y)) != -1:
		y -= 1
	return (y + 1) * TUILE


## Un journal ramassé se lit tout de suite, jeu en pause (on peut passer).
func lire_journal(numero: int) -> void:
	var page: Array = Histoire.JOURNAUX[numero]
	if not Partie.cinematiques:
		message("Journal : %s" % page[0], 1.6)
		return
	get_tree().paused = true
	await hud.dialogue([["%s  (%s)" % [page[0].to_upper(), page[1]], page[2]]])
	get_tree().paused = false
	message("Journal gardé : %d / %d" % [Partie.journaux.size(), Histoire.JOURNAUX.size()], 1.6)


## Un conseil de combat par niveau, donné une seule fois. [clavier, téléphone]
const CONSEILS := {
	0: ["Lame (F) pendant une esquive : la fente traverse les ennemis", "Lame pendant une esquive : la fente traverse les ennemis"],
	1: ["Garde F appuyé : coup montant. En l'air : plongeon. Losange rouge : F pour achever !", "Garde la lame appuyée : coup montant. En l'air : plongeon. Losange rouge : la lame achève !"],
	2: ["G : harpon. Il attire les ennemis, et te tire vers les anneaux et les gros", "Crochet : le harpon attire les ennemis, et te tire vers les gros"],
	3: ["Frappe (F) juste au moment où il t'attaque : CONTRE ! Il reste sans défense", "Lame juste au moment où il t'attaque : CONTRE ! Il reste sans défense"],
	4: ["Pendant la fureur, appuie encore sur E : le Déluge balaie tout l'écran", "Pendant la fureur, appuie encore sur la flamme : le Déluge balaie tout l'écran"],
	5: ["Varie tes coups : plus ton rang de style est haut, plus tu gagnes de ferraille", ""],
}


func _conseiller() -> void:
	var i := Partie.niveau_actuel
	if not CONSEILS.has(i) or Partie.conseils.has(i) or not Partie.cinematiques:
		return
	await get_tree().create_timer(9.0, false).timeout
	if fini:
		return
	Partie.conseils[i] = true
	Partie.sauvegarder()
	var c: Array = CONSEILS[i]
	aide(c[1] if Partie.tactile and c[1] else c[0])
	await get_tree().create_timer(7.0, false).timeout
	aide("")


func _demarrer() -> void:
	_conseiller()
	Sons.musique(Partie.NIVEAUX[Partie.niveau_actuel].musique)
	joueur.equiper(Partie.niveau_actuel)
	message("%d. %s" % [Partie.niveau_actuel + 1, titre], 2.2)


func recommencer() -> void:
	Partie.jouer_niveau(Partie.niveau_actuel)


func _process(delta: float) -> void:
	if not fini:
		duree += delta
	if combo > 0:
		_temps_combo -= delta
		if _temps_combo <= 0.0:
			casser_combo()
	_refroidir_style(delta)
	_secousse = move_toward(_secousse, 0.0, 26.0 * delta)
	if joueur.actif:  # la caméra regarde un peu devant, et recule face à un boss
		camera.position.x = lerpf(camera.position.x, joueur.regard * 55.0 + joueur.velocity.x * 0.12, 1.0 - exp(-2.2 * delta))
	var voulu := 1.12 if is_instance_valid(boss) and boss.vivant and boss.eveille else 1.3
	if not is_equal_approx(_zoom, voulu):
		_zoom = move_toward(_zoom, voulu, 0.25 * delta)
		camera.zoom = Vector2.ONE * _zoom
	_gros_plan_t -= delta / maxf(Engine.time_scale, 0.01)  # en temps réel : le ralenti ne le rallonge pas
	if _gros_plan_t > 0.0 or _gros_plan > 0.001:
		_gros_plan = move_toward(_gros_plan, 1.0 if _gros_plan_t > 0.0 else 0.0, delta / maxf(Engine.time_scale, 0.01) * (9.0 if _gros_plan_t > 0.0 else 4.0))
		camera.zoom = Vector2.ONE * lerpf(_zoom, _zoom_plan, smoothstep(0.0, 1.0, _gros_plan))
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _secousse


func _allumer_lampe() -> void:
	var l := Sprite2D.new()
	l.name = "Lampe"
	l.texture = load("res://jeu/images/apo/faisceau.png")
	l.material = ADDITIF
	l.modulate = Color(1.0, 0.95, 0.8, 0.26)
	l.position = Vector2(26, -40)
	l.centered = false
	l.offset = Vector2(0, -64)
	l.scale = Vector2(1.5, 1.2)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	joueur.visuel.add_child(l)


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
const CORPS_A_CORPS := [&"lame", &"renvoi", &"pied", &"montant", &"plongeon", &"fente", &"harpon", &"execution", &"deluge"]
## Rangs de style : [lettre, nom, points, couleur]
const RANGS := [["", "", 0.0, Color.WHITE], ["D", "DÉBUT", 22.0, Color(0.75, 0.75, 0.78)], ["C", "COSTAUD", 60.0, Color(0.55, 0.85, 0.55)], ["B", "BRUTAL", 115.0, Color(0.45, 0.8, 1.0)],
	["A", "ACHARNÉ", 185.0, Color(1.0, 0.8, 0.3)], ["S", "SAUVAGE", 270.0, Color(1.0, 0.5, 0.2)], ["Ω", "APOCALYPTIQUE", 370.0, Color(1.0, 0.22, 0.18)]]
const STYLE_MAX := 440.0
const POINTS := {&"balle": 3.0, &"pompe": 9.0, &"plasma": 9.0, &"lame": 7.0, &"pied": 9.0, &"renvoi": 16.0, &"explosion": 10.0, &"montant": 12.0, &"plongeon": 12.0, &"fente": 13.0, &"harpon": 10.0, &"execution": 26.0, &"deluge": 20.0}
var _zoom_plan := 1.7


## Le style récompense la variété : répéter le même coup rapporte de moins en moins.
func noter_style(genre: StringName, points: float) -> void:
	var deja := _derniers_genres.count(genre)
	_derniers_genres.append(genre)
	if _derniers_genres.size() > 7:
		_derniers_genres.pop_front()
	style = minf(style + points * maxf(1.0 - deja * 0.16, 0.12), STYLE_MAX)
	_repit_style = 1.6
	_calculer_rang()


func _refroidir_style(delta: float) -> void:
	_repit_style -= delta
	if style > 0.0 and _repit_style <= 0.0:
		style = maxf(style - (14.0 + rang * 7.0) * delta, 0.0)
		_calculer_rang()


func _calculer_rang() -> void:
	var r := 0
	for i in RANGS.size():
		if style >= RANGS[i][2]:
			r = i
	var monte := r > rang
	rang = r
	meilleur_rang = maxi(meilleur_rang, r)
	hud.montrer_style(rang, _part_du_rang(), monte)


func _part_du_rang() -> float:
	var bas: float = RANGS[rang][2]
	var haut: float = RANGS[rang + 1][2] if rang + 1 < RANGS.size() else STYLE_MAX
	return clampf((style - bas) / (haut - bas), 0.0, 1.0)


func coup_porte(genre: StringName, en_l_air := false) -> void:
	if duree - _dernier_coup < 0.04 and combo > 0:
		return  # les plombs d'une même cartouche comptent pour un seul coup
	_dernier_coup = duree
	combo += 1
	meilleur_combo = maxi(meilleur_combo, combo)
	_temps_combo = 3.0
	joueur.gagner_fureur(4.0 if genre in CORPS_A_CORPS else 2.0)
	hud.montrer_combo(combo)
	noter_style(genre, POINTS.get(genre, 5.0) * (1.6 if en_l_air else 1.0))


func casser_combo() -> void:
	combo = 0
	hud.montrer_combo(0)


func ennemi_tue(e: Ennemi, genre: StringName) -> void:
	tues += 1
	joueur.gagner_fureur(20.0 if genre in CORPS_A_CORPS else 12.0)
	var ou := e.ou_lacher() + Vector2(0, -34)
	if combo >= 10:  # un long combo rapporte des capsules en plus
		lacher_pieces(ou + Vector2(0, -34), mini(combo / 10, 3))
	if rang >= 4:  # à partir du rang A, le style paie
		lacher_pieces(ou + Vector2(-20, -20), rang - 3)
		joueur.soigner(rang - 3)
	if e.elite or randf() < 0.25:
		lacher_munitions(ou + Vector2(26, 0))
	if genre in [&"lame", &"pompe", &"plasma", &"montant", &"fente"]:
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
	pieces += meilleur_rang * 4  # prime de style
	Partie.terminer_niveau(etoiles, pieces, duree, meilleur_rang)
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
	await hud.dialogue(Histoire.BOSS[boss.nom_boss])
	var retour := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	retour.tween_property(camera, "offset", Vector2.ZERO, 0.35)
	await retour.finished
	get_tree().paused = false


func _boss_vaincu() -> void:
	hud.cacher_boss()
	Partie.ralentir(0.25, 1.1)
	Sons.musique("menu")  # le calme après la bataille
	var cle := CLE.instantiate()
	cle.position = boss.ou_lacher() + Vector2(0, -50)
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


## Gros plan bref sur le soldat (exécutions). Durée en secondes réelles.
func gros_plan(zoom: float, secondes: float) -> void:
	_zoom_plan = zoom
	_gros_plan_t = secondes


## Cercle de choc qui s'élargit.
func anneau(ou: Vector2, rayon: float, couleur: Color) -> void:
	var l := Line2D.new()
	l.width = 9.0
	l.default_color = couleur
	l.material = ADDITIF
	l.z_index = 4
	l.position = ou
	for i in 33:
		l.add_point(Vector2.from_angle(TAU * i / 32.0) * rayon)
	l.scale = Vector2.ONE * 0.1
	add_child(l)
	var a := l.create_tween().set_parallel()
	a.tween_property(l, "scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	a.tween_property(l, "modulate:a", 0.0, 0.32)
	a.chain().tween_callback(l.queue_free)


## Silhouette qui s'efface derrière un mouvement très rapide.
func fantome(anim: AnimatedSprite2D, couleur: Color) -> void:
	var f := Sprite2D.new()
	f.texture = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	f.offset = anim.offset
	f.centered = anim.centered
	f.modulate = couleur
	add_child(f)
	f.global_transform = anim.global_transform
	var a := f.create_tween()
	a.tween_property(f, "modulate:a", 0.0, 0.25)
	a.tween_callback(f.queue_free)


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
	particules.jeter(ou, &"beton", 16, 0.0, 1.5)
	particules.jeter(ou, &"etincelles", 10, 0.0, 1.4)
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
