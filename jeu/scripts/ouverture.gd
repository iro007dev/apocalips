class_name Ouverture
extends Control
## Séquence d'ouverture jouée au lancement du jeu, puis le menu. N'importe quelle touche la passe.
## Calée sur musique_ouverture.ogg (1 temps = 1 seconde) : changer un moment ici oblige à le changer
## aussi dans outils/fabriquer_musique.py, fonction ouverture().

const Cine := preload("res://jeu/scripts/cinematique.gd")
const AMBIANCE := preload("res://jeu/scripts/ambiance.gd")
const TITRE := preload("res://jeu/interface/RubikDistressed-Regular.ttf")
const SOUS_TITRE := preload("res://jeu/interface/BlackOpsOne-Regular.ttf")
const EXPLOSIONS := "res://ressources_2d/effets/explosions/explosions_spriteframes.tres"
const DUREE := 41.0
const SOLEIL := 610.0  ## colonne du soleil dans les images de ciel
const NOIR := Color(0.035, 0.025, 0.04)
const VITESSES := [0.06, 0.2, 0.5, 1.0]
const PROFONDEURS := [0.3, 0.5, 0.75, 1.0]

var t := 0.0
var finie := false
var _suite: Array = []       ## [moment, action], dans l'ordre
var _ressources: Array = []
var _lancee := false
var _attend_clic := false
var _couches: Array[Sprite2D] = []
var _monde: Node2D           ## tout ce qui suit la caméra
var _sol_dessin: Node2D
var _p: Node2D               ## les acteurs du plan en cours, effacés au plan suivant
var _devant: Node2D          ## silhouettes floues au premier plan
var _tuiles: Texture2D
var _ambiance: CanvasLayer
var _calque: CanvasLayer
var _eclat: ColorRect
var _noir: ColorRect
var _bandes: Array[ColorRect] = []
var _aide: Label
var _battement: Tween
var _cam := {}
var _depuis := 0.0           ## temps écoulé depuis le début du plan
var _pan := 0.0
var _secousse := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var s := Sprite2D.new()
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if i < 3 else CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		_couches.append(s)
	_monde = Node2D.new()
	add_child(_monde)
	_sol_dessin = Node2D.new()
	_sol_dessin.draw.connect(_dessiner_sol)
	_monde.add_child(_sol_dessin)
	_devant = Node2D.new()
	add_child(_devant)
	_calque = CanvasLayer.new()
	_calque.layer = 20
	add_child(_calque)
	_eclat = _voile(Color(1, 1, 1, 0))
	_noir = _voile(Color.BLACK)
	for i in 2:
		_bandes.append(_voile(Color.BLACK))
	_aide = Interface.texte("Une touche pour passer", 18, Color(1.0, 0.95, 0.85, 0.99))
	_aide.modulate.a = 0.0
	_calque.add_child(_aide)
	_suite = [
		[0.0, _aube], [0.7, _texte.bind("2087", 2.0, 84)], [2.9, _texte.bind("Ils nous avaient promis les étoiles.", 2.7)],
		[6.0, _chute], [7.2, _texte.bind("En une nuit, le ciel est tombé.", 3.3)],
		[11.0, _horde], [12.0, _texte.bind("Les morts se sont relevés.", 3.3)],
		[16.0, _machines], [17.0, _texte.bind("Les machines ont pris le reste.", 2.3)],
		[21.0, _seul], [22.6, _texte.bind("Un seul soldat marche encore.", 3.2)],
		[27.0, _course], [28.0, _rafale], [29.0, _fente], [30.0, _salto], [30.5, _bond], [31.0, _faucheur],
		[31.5, _drones], [32.0, _visage], [32.5, _face], [33.0, _silence], [34.0, _logo],
	]
	_ressources = [EXPLOSIONS, "res://jeu/sons/musique_ouverture.ogg", "res://jeu/images/apo/fusee.png"]
	for f in ["aube", "nuit", "ruines", "hiver"]:
		for i in 4:
			_ressources.append("res://jeu/images/apo/fond_%s_%d.png" % [f, i])
		_ressources.append("res://jeu/images/apo/atlas_%s.png" % f)
	for q in ["soldat", "zombie_homme", "zombie_femme", "zombie_sauvage", "robot_fantassin", "robot_lame", "destructeur", "faucheur", "drone"]:
		_ressources.append("res://jeu/images/%s.tres" % Cine.ACTEURS[q][0])
	for c in _ressources:
		ResourceLoader.load_threaded_request(c)
	Sons.musique("")
	_charger()


func _charger() -> void:
	while _ressources.any(func(c): return ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_ressources = _ressources.map(func(c): return ResourceLoader.load_threaded_get(c))  # gardées en mémoire
	if OS.has_feature("web"):  # un navigateur ne joue aucun son avant le premier geste
		_attend_clic = true
		_aide.text = "Touche l'écran ou clique pour commencer"
		_aide.add_theme_font_size_override("font_size", 34)
		var a := _aide.create_tween().set_loops()
		a.tween_property(_aide, "modulate:a", 1.0, 0.9)
		a.tween_property(_aide, "modulate:a", 0.35, 0.9)
		_battement = a
		return
	_lancer()


func _lancer() -> void:
	_attend_clic = false
	_lancee = true
	if _battement:
		_battement.kill()
		_aide.add_theme_font_size_override("font_size", 18)
		_aide.reset_size()
	Sons.musique("ouverture")
	_aide.text = "Touche l'écran pour passer" if Partie.tactile else "Une touche pour passer"
	_aide.modulate.a = 0.0
	var a := _aide.create_tween()
	a.tween_interval(1.5)
	a.tween_property(_aide, "modulate:a", 0.55, 0.6)
	a.tween_interval(3.5)
	a.tween_property(_aide, "modulate:a", 0.0, 0.8)


func _input(event: InputEvent) -> void:
	var appui: bool = event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton)
	if appui:
		get_viewport().set_input_as_handled()
		_appuyer()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		_appuyer()


func _appuyer() -> void:
	if _attend_clic:
		_lancer()
	elif _lancee and t > 0.4:
		terminer()


func terminer() -> void:
	if finie:
		return
	finie = true
	if get_tree().current_scene == self:
		Partie.aller(Partie.MENU, ["res://jeu/sons/musique_menu.ogg"])


# --- Le temps, la caméra ------------------------------------------------------------
func _process(delta: float) -> void:
	if not _lancee:
		_cadrer_calque()
		return
	delta = minf(delta, 0.1)
	t += delta
	_depuis += delta
	# Si l'appareil a sauté des images, on rattrape la musique pour rester calé dessus.
	if Sons._musique.playing and Sons._musique.get_playback_position() > t + 0.12:
		t = Sons._musique.get_playback_position()
	while not _suite.is_empty() and t >= _suite[0][0]:
		_suite.pop_front()[1].call()
	_secousse = move_toward(_secousse, 0.0, delta * maxf(9.0, _secousse * 2.2))
	_cadrer()
	_cadrer_calque()
	if t >= DUREE:
		terminer()


func _sol() -> float:
	return size.y * 0.8


func _cadrer_calque() -> void:
	var h := size.y * 0.1
	_bandes[0].size = Vector2(size.x, h)
	_bandes[1].size = Vector2(size.x, h + 1.0)
	_bandes[1].position.y = size.y - h
	if _attend_clic:
		_aide.position = (size - _aide.size) * 0.5
		return
	_aide.position = Vector2(size.x - _aide.size.x - 40.0, size.y - h * 0.5 - _aide.size.y * 0.5)


func _cadrer() -> void:
	if _cam.is_empty():
		return
	var k := clampf(_depuis / _cam.duree, 0.0, 1.0)
	var z: float = lerpf(_cam.zoom[0], _cam.zoom[1], ease(k, _cam.courbe))
	var vise := Vector2(_cam.vise.x * size.x, _cam.vise.y * size.y)
	_pan = _cam.pan * _depuis
	var tremble := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _secousse * (0.3 if Partie.effets_reduits else 1.0)
	for i in 4:
		var c := _couches[i]
		var zi: float = lerpf(1.0, z, PROFONDEURS[i]) * (_cam.ciel if i == 0 else 1.0)
		var e := (_sol() + 40.0) / 360.0
		c.scale = Vector2.ONE * e * zi
		var haut := vise.y - vise.y * zi
		if i == 0 and _cam.ciel > 1.0:  # un ciel agrandi garde son soleil à la hauteur demandée
			haut = minf(_cam.hauteur * size.y - 170.0 * e * zi, 0.0)
		c.position = Vector2(-20.0, haut) + tremble * PROFONDEURS[i]
		var debut: float = (SOLEIL - _cam.soleil * size.x / (e * zi)) if i == 0 else (_cam.decor + vise.x / e - vise.x / (e * zi))
		c.region_rect = Rect2(debut + (_pan * VITESSES[i]) / e, 0, (size.x + 60.0) / (e * zi), 360)
	_monde.scale = Vector2.ONE * z
	_monde.position = vise - vise * z + tremble
	_devant.position = Vector2(-_pan * 2.2, 0) + tremble * 1.6
	_sol_dessin.queue_redraw()


func _dessiner_sol() -> void:
	if _tuiles == null:
		return
	var cote := 96.0
	var n := int(floorf(_pan / cote)) - 1
	while n * cote - _pan < size.x + cote:
		var x := floorf(n * cote - _pan)
		for l in 3:
			_sol_dessin.draw_texture_rect_region(_tuiles, Rect2(x, _sol() + l * cote, cote + 1.0, cote + 1.0), Rect2((posmod(n, 4) + (4 if l else 0)) * 64, 128, 64, 64))
		n += 1


# --- Fabriques ----------------------------------------------------------------------
func _voile(c: Color) -> ColorRect:
	var v := ColorRect.new()
	v.color = c
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calque.add_child(v)
	return v


## Nouveau plan. cam : zoom [début, fin], vise (0 à 1), pan (pixels par seconde), soleil (0 à 1),
## hauteur du soleil, ciel (grossit le ciel), teinte, couches (numéros visibles), decor (décalage), courbe.
func _plan(fond: String, duree: float, cam := {}) -> void:
	if _p:
		_p.queue_free()
	for c in _devant.get_children():
		c.queue_free()
	_p = Node2D.new()
	_monde.add_child(_p)
	_cam = {"zoom": [1.0, 1.1], "vise": Vector2(0.5, 0.6), "pan": 0.0, "soleil": 0.7, "ciel": 1.0, "hauteur": 0.4, "teinte": Color.WHITE,
		"couches": [0, 1, 2, 3], "decor": 0.0, "courbe": 1.0, "meteo": "aucune", "sol": Color.WHITE}
	_cam.merge(cam, true)
	_cam.duree = duree
	_depuis = 0.0
	for i in 4:
		_couches[i].texture = load("res://jeu/images/apo/fond_%s_%d.png" % [fond, i])
		_couches[i].visible = i in _cam.couches
		_couches[i].modulate = _cam.teinte
	_tuiles = load("res://jeu/images/apo/atlas_%s.png" % fond)
	_sol_dessin.modulate = _cam.teinte * _cam.sol
	if _ambiance:
		_ambiance.queue_free()
	_ambiance = CanvasLayer.new()
	_ambiance.set_script(AMBIANCE)
	_ambiance.meteo = _cam.meteo
	if fond == "nuit":
		_ambiance.couleur_brume = Color(0.45, 0.95, 0.6, 0.12)
	elif fond == "hiver":
		_ambiance.couleur_brume = Color(0.75, 0.86, 1.0, 0.22)
	elif fond == "aube":
		_ambiance.couleur_brume = Color(1.0, 0.8, 0.75, 0.14)
		_ambiance.couleur_cendres = Color(1.0, 0.9, 0.7, 0.5)
	add_child(_ambiance)
	_cadrer()


## Un personnage. o : face, k (échelle), couleur, vers + duree (fraction d'écran), vol, depuis (image de départ).
func _acteur(qui: String, anim: String, x: float, o := {}) -> AnimatedSprite2D:
	var info: Array = Cine.ACTEURS[qui]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://jeu/images/%s.tres" % info[0])
	s.centered = false
	s.offset = Vector2(-info[1], -info[2])
	var k: float = o.get("k", 2.6)
	s.scale = Vector2(o.get("face", 1) * k, k)
	s.modulate = o.get("couleur", Color.WHITE)
	s.position = Vector2(x * size.x, _sol() - o.get("vol", 0.0) + o.get("bas", 0.0))
	_p.add_child(s)
	s.play(anim)
	s.frame = o.get("depuis", 0)
	if o.has("vers"):
		s.create_tween().tween_property(s, "position:x", o.vers * size.x, o.duree)
	return s


func _lueur(parent: Node, ou: Vector2, couleur: Color, taille: float) -> Sprite2D:
	var l := Sprite2D.new()
	l.texture = Niveau.LUEUR
	l.material = Niveau.ADDITIF
	l.modulate = couleur
	l.position = ou
	l.scale = Vector2.ONE * taille
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(l)
	return l


func _exploser(ou: Vector2, k := 2.0, son := true) -> void:
	var e: Node2D = preload("res://scenes/effets/explosion_fx.tscn").instantiate()
	e.animation_par_defaut = &"craftpix_explosion"
	e.position = ou
	e.scale = Vector2.ONE * k
	_p.add_child(e)
	var l := _lueur(_p, ou, Color(1.0, 0.55, 0.2, 0.9), k * 5.0)
	l.create_tween().tween_property(l, "modulate:a", 0.0, 0.7)
	if son:
		Sons.jouer("explosion", 0.2, -5.0)


func _flash(couleur: Color, duree: float) -> void:
	if Partie.effets_reduits:
		couleur.a *= 0.25
	_eclat.color = couleur
	_eclat.create_tween().tween_property(_eclat, "color:a", 0.0, duree)


## Une action dans le plan en cours ; oubliée si le plan change avant.
func _apres(secondes: float, action: Callable) -> void:
	var a := _p.create_tween()
	a.tween_interval(secondes)
	a.tween_callback(action)


func _texte(contenu: String, duree: float, taille := 38) -> void:
	var l := Interface.texte(contenu, taille)
	var police := FontVariation.new()
	police.base_font = SOUS_TITRE
	police.spacing_glyph = 3
	l.add_theme_font_override("font", police)
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_calque.add_child(l)
	l.size.x = size.x
	l.position.y = size.y * (0.4 if taille > 60 else 0.815) - l.size.y * 0.5 + (0.0 if taille > 60 else 8.0)
	l.pivot_offset = Vector2(size.x * 0.5, l.size.y * 0.5)
	if taille > 60:  # la date, à gauche de la fusée
		l.position.x = -size.x * 0.22
	l.modulate.a = 0.0
	var g := l.create_tween()
	g.tween_property(l, "scale", Vector2.ONE * 1.05, duree).from(Vector2.ONE)
	var a := l.create_tween()
	a.tween_property(l, "modulate:a", 1.0, 0.45)
	a.tween_interval(duree - 0.9)
	a.tween_property(l, "modulate:a", 0.0, 0.45)
	a.tween_callback(l.queue_free)


## Silhouette noire au premier plan, qui défile plus vite que le reste.
func _premier_plan(image: String, x: float, k: float) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://jeu/images/apo/%s.png" % image)
	s.offset.y = -s.texture.get_height() * 0.5
	s.scale = Vector2.ONE * k
	s.position = Vector2(x * size.x, size.y * 0.95)
	s.modulate = Color(0.02, 0.015, 0.02)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_devant.add_child(s)


# --- Les plans ----------------------------------------------------------------------
func _aube() -> void:
	_plan("aube", 6.0, {"zoom": [1.45, 1.0], "vise": Vector2(0.66, 0.75), "soleil": 0.36, "ciel": 1.35, "courbe": 0.6, "decor": 140.0})
	_noir.create_tween().tween_property(_noir, "color:a", 0.0, 1.6)
	var f := Sprite2D.new()
	f.texture = load("res://jeu/images/apo/fusee.png")
	f.offset.y = -f.texture.get_height() * 0.5
	f.scale = Vector2.ONE * 1.25
	f.position = Vector2(size.x * 0.66, _sol())
	var feu := _lueur(f, Vector2(-8, 10), Color(1.0, 0.7, 0.3, 0.0), 1.6)
	var coeur := _lueur(f, Vector2(-8, 2), Color(1.0, 0.95, 0.8, 0.0), 0.7)
	var fumee := CPUParticles2D.new()
	fumee.texture = Niveau.LUEUR
	fumee.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fumee.amount = 60 if Partie.effets_reduits else 150
	fumee.lifetime = 2.6
	fumee.local_coords = false
	fumee.position = Vector2(-8, 4)
	fumee.direction = Vector2.DOWN
	fumee.spread = 28.0
	fumee.gravity = Vector2(0, -12)
	fumee.initial_velocity_min = 60.0
	fumee.initial_velocity_max = 210.0
	fumee.damping_min = 60.0
	fumee.damping_max = 110.0
	fumee.scale_amount_min = 0.5
	fumee.scale_amount_max = 1.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.4, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.8, 0.4, 0.9), Color(1.0, 0.75, 0.6, 0.6), Color(0.85, 0.72, 0.76, 0.4), Color(0.6, 0.55, 0.68, 0.0)])
	fumee.color_ramp = g
	fumee.emitting = false
	_p.add_child(fumee)  # derrière la fusée
	_p.add_child(f)
	_acteur("soldat", "repos", 0.2, {"couleur": Color(0.16, 0.13, 0.2), "k": 2.2})
	_acteur("soldat2", "repos", 0.135, {"couleur": Color(0.16, 0.13, 0.2), "k": 2.2, "depuis": 3})
	_apres(1.4, func():
		fumee.emitting = true
		_secousse = 7.0
		Sons.jouer("tonnerre", 0.0, -3.0, 0.8)
		feu.create_tween().tween_property(feu, "modulate:a", 0.95, 0.5)
		coeur.create_tween().tween_property(coeur, "modulate:a", 1.0, 0.4))
	var m := f.create_tween().set_parallel()
	m.tween_property(f, "position:y", -size.y * 0.75, 3.9).set_delay(2.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	m.tween_method(func(_x: float): fumee.position = f.position + Vector2(-10, 4), 0.0, 1.0, 6.0)


func _chute() -> void:
	_plan("nuit", 5.0, {"zoom": [1.0, 1.16], "vise": Vector2(0.55, 0.75), "soleil": 0.2, "teinte": Color(1.25, 0.95, 0.95), "decor": 330.0})
	_flash(Color(1.0, 0.95, 0.85, 1.0), 1.1)
	_secousse = 22.0
	_acteur("soldat", "repos", 0.2, {"couleur": NOIR, "k": 2.2})
	_acteur("soldat2", "repos", 0.135, {"couleur": NOIR, "k": 2.2, "depuis": 3})
	for m in [[0.25, 0.5, 1.4], [0.75, 0.86, 1.0], [1.4, 0.4, 2.2], [1.8, 0.66, 1.0], [2.3, 0.95, 2.4], [2.7, 0.52, 1.2], [3.1, 0.78, 3.0], [3.5, 0.36, 1.4], [3.8, 0.6, 3.4], [4.2, 0.9, 1.6]]:
		_apres(m[0], _meteore.bind(m[1], m[2]))
	for i in 9:  # au loin, une pluie de petits débris
		_apres(0.2 + i * 0.5, _meteore.bind(randf_range(0.1, 1.0), 0.45))


func _meteore(x: float, k: float) -> void:
	var au_sol := Vector2(x * size.x, _sol() - (4.0 if k >= 1.0 else 90.0))
	var n := Node2D.new()
	n.position = au_sol + Vector2(620, -760)
	_p.add_child(n)
	var trait_ := Line2D.new()
	trait_.points = PackedVector2Array([Vector2.ZERO, Vector2(150, -184) * (0.6 + k * 0.5)])
	trait_.width = 7.0 * k
	var forme := Curve.new()
	forme.add_point(Vector2(0, 1))
	forme.add_point(Vector2(1, 0))
	trait_.width_curve = forme
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.95, 0.75), Color(1.0, 0.55, 0.2, 0.85), Color(0.9, 0.2, 0.1, 0.0)])
	trait_.gradient = g
	trait_.material = Niveau.ADDITIF
	n.add_child(trait_)
	_lueur(n, Vector2.ZERO, Color(1.0, 0.6, 0.25, 0.9), 0.9 * k)
	var a := n.create_tween()
	a.tween_property(n, "position", au_sol, 0.75 if k >= 1.0 else 1.2)
	a.tween_callback(func():
		n.queue_free()
		if k < 1.0:
			var l := _lueur(_p, au_sol, Color(1.0, 0.5, 0.2, 0.8), 1.6)
			l.create_tween().tween_property(l, "modulate:a", 0.0, 0.6)
			return
		_secousse = maxf(_secousse, 7.0 * k)
		_flash(Color(1.0, 0.6, 0.3, 0.2), 0.3)
		_exploser(au_sol + Vector2(0, -26.0 * k), 0.9 + k * 0.75))


func _horde() -> void:
	_plan("ruines", 5.0, {"zoom": [1.0, 1.22], "vise": Vector2(0.5, 0.72), "soleil": 0.5, "ciel": 2.5, "hauteur": 0.5, "couches": [0], "sol": Color(0.35, 0.3, 0.3)})
	_flash(Color(0, 0, 0, 1.0), 0.9)
	var types := ["zombie_homme", "zombie_femme", "zombie_homme", "zombie_sauvage"]
	for i in 26:
		var fond_ := i < 15  # un rang loin derrière, puis les premiers rangs
		var x := randf_range(-0.02, 1.02) if fond_ else (i - 15 + randf_range(0.1, 0.9)) / 11.0
		var sens := 1 if x < 0.5 else -1
		var s := _acteur(types[i % 4], "marche", x, {"face": sens, "k": randf_range(1.7, 2.1) if fond_ else randf_range(2.6, 3.3),
			"couleur": Color(0.3, 0.13, 0.08) if fond_ else NOIR, "depuis": i % 7, "vers": x + sens * randf_range(0.04, 0.09), "duree": 5.0, "bas": 0.0 if fond_ else 10.0})
		s.speed_scale = randf_range(0.7, 1.0)
	# celui du milieu se relève, tout seul, contre le soleil
	var leve := _acteur("zombie_homme", "mort", 0.5, {"k": 4.2, "couleur": NOIR, "bas": 16.0})
	leve.pause()
	leve.frame = leve.sprite_frames.get_frame_count("mort") - 1
	_apres(1.1, func(): leve.play_backwards("mort"))
	leve.animation_finished.connect(func(): leve.play("repos"), CONNECT_ONE_SHOT)
	_apres(2.6, func(): Sons.jouer("horde", 0.0, -4.0))
	_premier_plan("barbeles", 0.12, 4.5)
	_premier_plan("barbeles", 0.9, 5.0)


func _machines() -> void:
	_plan("nuit", 5.0, {"zoom": [1.05, 1.25], "vise": Vector2(0.5, 0.6), "soleil": 0.5, "teinte": Color(0.3, 0.32, 0.36), "couches": [0, 2, 3], "decor": 90.0})
	_flash(Color(0, 0, 0, 1.0), 0.6)
	var tous: Array[AnimatedSprite2D] = []
	var k := 0
	for a in [["robot_fantassin", 0.22, 3.0, 1], ["robot_lame", 0.8, 3.0, -1], ["destructeur", 0.5, 5.0, -1], ["robot_fantassin", 0.93, 2.5, -1], ["robot_lame", 0.08, 2.5, 1], ["robot_fantassin", 0.34, 2.5, 1], ["robot_lame", 0.67, 2.5, -1]]:
		var s := _acteur(a[0], "repos", a[1], {"k": a[2], "face": a[3], "couleur": NOIR})
		tous.append(s)
		var moment: float = [0.5, 1.5, 2.5, 2.8, 2.95, 3.1, 3.25][k]
		_apres(moment, _yeux.bind(s, a[0]))
		k += 1
	_apres(3.5, func():  # l'éclair les montre en entier
		_secousse = 26.0
		_flash(Color(0.85, 0.95, 1.0, 0.9), 0.5)
		Sons.jouer("tonnerre", 0.0, 0.0)
		Sons.jouer("machine", 0.0, -4.0)
		for i in 4:
			_couches[i].modulate = Color(1.1, 1.2, 1.3)
		get_tree().call_group("yeux", "hide")
		for s in tous:
			s.modulate = Color(0.95, 1.05, 1.15)
			s.play("attaque" if s != tous[2] else "charge"))


func _yeux(s: AnimatedSprite2D, qui: String) -> void:
	var tete: Vector2 = {"robot_fantassin": Vector2(4, -66), "robot_lame": Vector2(4, -66), "destructeur": Vector2(5, -70)}[qui]
	# posées à côté du robot, pas dedans : sa teinte noire les éteindrait
	var ou := s.position + tete * s.scale
	var k := s.scale.y
	_lueur(_p, ou, Color(1.0, 0.85, 0.75, 1.0), 0.07 * k).add_to_group("yeux")
	_lueur(_p, ou, Color(1.0, 0.12, 0.08, 1.0), 0.2 * k).add_to_group("yeux")
	var halo := _lueur(_p, ou, Color(1.0, 0.1, 0.05, 0.9), 0.75 * k)
	halo.add_to_group("yeux")
	halo.create_tween().tween_property(halo, "modulate:a", 0.4, 0.5)
	Sons.jouer("equipement", 0.05, -10.0, 0.6)


func _seul() -> void:
	_plan("hiver", 6.0, {"zoom": [1.9, 1.0], "vise": Vector2(0.44, 0.7), "pan": 62.0, "soleil": 0.62, "ciel": 1.7, "courbe": 0.55, "meteo": "neige", "teinte": Color(0.82, 0.86, 0.95)})
	_flash(Color(0, 0, 0, 1.0), 1.6)
	var s := _acteur("soldat", "marche", 0.44, {"couleur": Color(0.34, 0.36, 0.46)})
	s.speed_scale = 0.8
	for b in 5:
		_apres(0.5 + b, func(): Sons.jouer("coeur", 0.0, -6.0))
	_premier_plan("arbre_mort", 0.6, 5.5)
	_premier_plan("epave_voiture", 1.3, 3.0)


# Le montage : un plan par coup de tambour.
func _coup(force := 10.0) -> void:
	_secousse = force
	_flash(Color(1.0, 0.9, 0.75, 0.35), 0.18)


func _course() -> void:
	_plan("ruines", 1.0, {"zoom": [1.35, 1.5], "vise": Vector2(0.45, 0.75), "pan": 560.0, "soleil": 0.8, "ciel": 1.5})
	_coup()
	_acteur("soldat", "course", 0.42, {"vers": 0.48, "duree": 1.0}).speed_scale = 1.3
	for i in 3:
		_apres(0.12 + i * 0.3, func(): _exploser(Vector2(size.x * (0.3 - i * 0.03), _sol() - 50), 2.2))


func _rafale() -> void:
	_plan("nuit", 1.0, {"zoom": [1.25, 1.4], "vise": Vector2(0.4, 0.75), "soleil": 0.75, "teinte": Color(1.1, 1.1, 1.1)})
	_coup()
	var s := _acteur("soldat", "tir", 0.3)
	var cibles: Array[AnimatedSprite2D] = []
	for i in 3:
		cibles.append(_acteur(["zombie_homme", "zombie_femme", "zombie_sauvage"][i], "course", 0.6 + i * 0.13, {"face": -1, "vers": 0.54 + i * 0.1, "duree": 1.0}))
	for i in 8:
		_apres(i * 0.11, func():
			s.play("tir")
			_tir(s.position + Vector2(84, -92), 1.0))
	for i in 3:
		_apres(0.2 + i * 0.25, func():
			cibles[i].play("mort")
			Sons.jouer("impact", 0.1, -4.0))


func _tir(bouche: Vector2, sens: float) -> void:
	Sons.jouer("tir", 0.05, -5.0)
	var l := _lueur(_p, bouche, Color(1.0, 0.8, 0.4, 1.0), 1.3)
	l.create_tween().tween_property(l, "modulate:a", 0.0, 0.08)
	var b := Line2D.new()
	b.points = PackedVector2Array([Vector2.ZERO, Vector2(-120 * sens, 0)])
	b.width = 5.0
	b.default_color = Color(1.0, 0.85, 0.5)
	b.material = Niveau.ADDITIF
	b.position = bouche + Vector2(120 * sens, randf_range(-5, 5))
	_p.add_child(b)
	b.create_tween().tween_property(b, "position:x", bouche.x + sens * size.x, 0.22)


func _fente() -> void:
	_plan("hiver", 1.0, {"zoom": [1.45, 1.3], "vise": Vector2(0.5, 0.75), "soleil": 0.5, "ciel": 1.4, "teinte": Color(0.7, 0.75, 0.9)})
	_coup()
	var robots: Array[AnimatedSprite2D] = []
	for i in 3:
		robots.append(_acteur("robot_lame" if i % 2 else "robot_fantassin", "repos", 0.38 + i * 0.13, {"face": -1}))
	var s := _acteur("soldat", "frappe", 0.2)
	_apres(0.28, func():
		Sons.jouer("fente", 0.0)
		_secousse = 14.0
		for i in 5:  # images fantômes le long de la fente
			var f := _acteur("soldat", "frappe", 0.26 + i * 0.1, {"couleur": Color(0.5, 0.85, 1.0, 0.55)})
			f.pause()
			f.create_tween().tween_property(f, "modulate:a", 0.0, 0.25 + i * 0.06)
		s.position.x = size.x * 0.8
		var l := Line2D.new()
		l.points = PackedVector2Array([Vector2(size.x * 0.18, _sol() - 84), Vector2(size.x * 0.5, _sol() - 96), Vector2(size.x * 0.84, _sol() - 84)])
		l.width = 16.0
		var forme := Curve.new()
		for c in [Vector2(0, 0), Vector2(0.6, 1), Vector2(1, 0)]:
			forme.add_point(c)
		l.width_curve = forme
		l.material = Niveau.ADDITIF
		l.default_color = Color(0.75, 0.95, 1.0)
		_p.add_child(l)
		l.create_tween().tween_property(l, "width", 0.0, 0.4))
	_apres(0.5, func():
		Sons.jouer("execution", 0.0, -3.0)
		for r in robots:
			r.play("mort")
			_lueur(r, Vector2(0, -36), Color(1.0, 0.7, 0.3, 0.8), 0.8).create_tween().tween_interval(0.1))


func _salto() -> void:
	_plan("ruines", 0.5, {"zoom": [1.5, 1.6], "vise": Vector2(0.5, 0.5), "soleil": 0.5, "ciel": 2.2, "couches": [0, 3]})
	_coup()
	_exploser(Vector2(size.x * 0.5, _sol() - 50), 3.6)
	var s := _acteur("soldat", "boule", 0.4, {"k": 3.0, "vol": 200.0, "couleur": Color(0.12, 0.08, 0.08)})
	s.create_tween().tween_property(s, "position", Vector2(size.x * 0.58, _sol() - 270), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _bond() -> void:
	_plan("nuit", 0.5, {"zoom": [1.0, 1.25], "vise": Vector2(0.45, 0.55), "soleil": 0.72, "ciel": 1.6})
	_coup()
	var s := _acteur("zombie_sauvage", "saut", 0.8, {"face": -1, "k": 6.5, "vol": 60.0, "vers": 0.42, "duree": 0.5})
	s.speed_scale = 1.4
	Sons.jouer("zombie_sauvage_cri", 0.0, -2.0)


func _faucheur() -> void:
	_plan("hiver", 0.5, {"zoom": [1.2, 1.45], "vise": Vector2(0.55, 0.6), "soleil": 0.55, "ciel": 2.4, "couches": [0, 3], "teinte": Color(1.0, 0.45, 0.5)})
	_coup(16.0)
	_acteur("faucheur", "attaque", 0.55, {"face": -1, "k": 5.0, "couleur": Color(0.25, 0.1, 0.13)})
	Sons.jouer("faucheur", 0.0, -6.0)


func _drones() -> void:
	_plan("nuit", 0.5, {"zoom": [1.3, 1.1], "vise": Vector2(0.5, 0.4), "soleil": 0.4, "ciel": 1.8, "couches": [0, 1, 3]})
	_coup()
	for i in 9:
		var s := _acteur("drone", "course", 0.3 + i * 0.13, {"face": -1, "k": 1.6 + (i % 3) * 0.8, "vol": 170.0 + (i * 97) % 260, "vers": -0.1 + i * 0.13, "duree": 0.6, "depuis": i % 4})
		_lueur(s, Vector2(0, -20), Color(1.0, 0.2, 0.1, 0.7), 0.3)


func _visage() -> void:
	_plan("ruines", 0.5, {"zoom": [1.0, 1.08], "vise": Vector2(0.4, 0.5), "soleil": 0.72, "ciel": 1.8, "couches": [0]})
	_coup()
	_sol_dessin.modulate = Color(0.2, 0.15, 0.15)
	_acteur("soldat", "tir", 0.34, {"k": 8.0, "bas": 210.0})
	for i in 3:
		_apres(0.05 + i * 0.15, func(): _tir(Vector2(size.x * 0.34 + 258, _sol() - 72), 1.0))


func _face() -> void:
	_plan("ruines", 0.5, {"zoom": [1.5, 1.0], "vise": Vector2(0.24, 0.8), "soleil": 0.56, "ciel": 2.4, "couches": [0], "courbe": 0.4, "sol": Color(0.35, 0.3, 0.3)})
	_coup(4.0)
	_acteur("soldat", "repos", 0.22, {"couleur": NOIR})
	for i in 16:
		_acteur(["zombie_homme", "zombie_sauvage", "robot_lame", "zombie_femme"][i % 4], "course", 0.56 + i * 0.035, {"face": -1, "k": 2.2 + (i % 5) * 0.25, "couleur": NOIR, "depuis": i % 6, "vers": 0.5 + i * 0.035, "duree": 0.5})


func _silence() -> void:
	_noir.color.a = 1.0
	_secousse = 0.0


func _logo() -> void:
	_noir.color.a = 0.0
	_plan("ruines", 7.0, {"zoom": [1.0, 1.1], "vise": Vector2(0.5, 0.75), "soleil": 0.5, "ciel": 2.6, "hauteur": 0.52, "couches": [0], "sol": Color(0.3, 0.25, 0.25)})
	_flash(Color(1.0, 0.92, 0.78, 1.0), 1.3)
	_secousse = 30.0
	Sons.jouer("explosion", 0.0, 0.0, 0.7)
	_acteur("soldat", "repos", 0.5, {"couleur": NOIR, "k": 3.0})
	for a in [["gravats", 0.33], ["mur_ecroule", 0.84], ["lampadaire", 0.14]]:
		var d := Sprite2D.new()
		d.texture = load("res://jeu/images/apo/%s.png" % a[0])
		d.offset.y = -d.texture.get_height() * 0.5
		d.scale = Vector2.ONE * 2.0
		d.modulate = NOIR
		d.position = Vector2(a[1] * size.x, _sol())
		_p.add_child(d)
	var titre := Interface.texte("APOCALIPS", 168, Color(0.98, 0.66, 0.24))
	titre.name = "Titre"
	titre.add_theme_font_override("font", TITRE)
	titre.add_theme_constant_override("outline_size", 30)
	titre.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.03))
	_calque.add_child(titre)
	titre.size.x = size.x
	titre.position.y = size.y * 0.29 - titre.size.y * 0.5
	titre.pivot_offset = titre.size * 0.5
	titre.scale = Vector2.ONE * 2.6
	var a := titre.create_tween()
	a.tween_property(titre, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	a.tween_callback(func(): _secousse = 20.0)
	a.tween_property(titre, "scale", Vector2.ONE * 1.06, 7.0)
	var bas := Interface.texte("LE DERNIER SOLDAT", 34, Color(1.0, 0.93, 0.8))
	var police := FontVariation.new()
	police.base_font = SOUS_TITRE
	bas.add_theme_font_override("font", police)
	bas.add_theme_constant_override("outline_size", 14)
	bas.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.03, 0.9))
	_calque.add_child(bas)
	bas.size.x = size.x
	bas.position.y = size.y * 0.42
	bas.modulate.a = 0.0
	var b := bas.create_tween().set_parallel()
	b.tween_property(bas, "modulate:a", 1.0, 1.2).set_delay(1.4)
	b.tween_property(police, "spacing_glyph", 12, 5.5).set_delay(1.4).from(2)
	for i in 2:  # des braises montent devant le titre
		var br := CPUParticles2D.new()
		br.amount = 24 if Partie.effets_reduits else 60
		br.lifetime = 4.0
		br.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		br.emission_rect_extents = Vector2(size.x * 0.55, 10)
		br.position = Vector2(size.x * 0.5, size.y * 0.9)
		br.direction = Vector2(0.3, -1)
		br.spread = 25.0
		br.gravity = Vector2(18, -30)
		br.initial_velocity_min = 60.0
		br.initial_velocity_max = 260.0
		br.scale_amount_min = 1.5 + i * 2
		br.scale_amount_max = 3.5 + i * 3
		br.color = Color(1.0, 0.6 + i * 0.2, 0.25, 0.9)
		br.material = Niveau.ADDITIF
		_calque.add_child(br)
	for n in _bandes:  # toujours par-dessus
		n.move_to_front()
