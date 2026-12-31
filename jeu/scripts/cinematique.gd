extends Control
## Joue une cinématique décrite dans histoire.gd, puis passe à la suite (Partie.apres_histoire).

signal finie

const ACTEURS := {"soldat": ["soldat", 57, 128], "soldat2": ["soldat2", 57, 128], "soldat3": ["soldat3", 57, 128], "zombie_homme": ["zombie_homme", 50, 96], "zombie_femme": ["zombie_femme", 48, 96], "zombie_sauvage": ["zombie_sauvage", 48, 96], "robot_fantassin": ["robot_fantassin", 60, 128], "robot_lame": ["robot_lame", 60, 128], "destructeur": ["robot_destructeur", 62, 128], "faucheur": ["robot_faucheur", 62, 128], "drone": ["drone", 32, 50], "passager": ["passager", 50, 96], "mere": ["mere", 96, 192]}
const ECHELLE := 2.6
const AMBIANCE := preload("res://jeu/scripts/ambiance.gd")

var nom := ""
var plan := {}
var _images: Array[Texture2D] = []
var _tuiles: Texture2D
var _defilement := 0.0
var _t := 0.0
var _decor: Control
var _scene: Node2D
var _halo: Sprite2D
var _eclat: ColorRect
var _noir: ColorRect
var _boite: BoiteTexte
var _ambiance: CanvasLayer
var _prochaine := 0.0


## Tout ce qu'une cinématique affiche ou joue, pour le charger d'avance (Partie.aller).
static func ressources(histoire: String) -> Array:
	var liste := {"res://jeu/sons/musique_histoire.ogg": true, "res://ressources_2d/effets/explosions/explosions_spriteframes.tres": true}
	var tous := Histoire.plans(histoire)
	if histoire == "fin":
		tous += Histoire.plans("fin_reveil") + Histoire.plans("fin_silence")
	for p in tous:
		for i in 4:
			liste["res://jeu/images/apo/fond_%s_%d.png" % [p.fond, i]] = true
		liste["res://jeu/images/apo/atlas_%s.png" % p.fond] = true
		if p.has("son"):
			liste["res://jeu/sons/%s.wav" % p.son] = true
		for a in p.acteurs:
			liste["res://jeu/images/%s.tres" % ACTEURS[a.qui][0] if a.has("qui") else "res://jeu/images/apo/%s.png" % a.image] = true
	return liste.keys().filter(func(c): return ResourceLoader.exists(c))


func _ready() -> void:
	if nom == "":
		nom = Partie.histoire
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Sons.musique("histoire")
	_decor = Control.new()
	_decor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor.draw.connect(_dessiner)
	add_child(_decor)
	_scene = Node2D.new()
	add_child(_scene)
	_eclat = _voile(Color(1, 1, 1, 0))
	_noir = _voile(Color.BLACK)
	var calque := CanvasLayer.new()
	calque.layer = 20
	add_child(calque)
	_noir.reparent(calque)
	_boite = BoiteTexte.new()
	calque.add_child(_boite)
	_jouer()


func _voile(c: Color) -> ColorRect:
	var v := ColorRect.new()
	v.color = c
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	return v


func _jouer() -> void:
	await _derouler(nom)
	if nom == "fin":
		var choix: String = await _choisir()
		Partie.fins[choix] = true
		Partie.sauvegarder()
		_boite.passe = false
		nom = "fin_" + choix
		await _derouler(nom)
	if nom.begins_with("fin_") and not _boite.passe:
		await _generique()
	finie.emit()
	if get_tree().current_scene == self:
		Partie.apres_histoire()


func _derouler(quoi: String) -> void:
	for p in Histoire.plans(quoi):
		if _boite.passe:
			break
		_monter(p)
		await _fondu(0.0, 0.5)
		await _boite.dire(p.textes)
		await _fondu(1.0, 0.2 if _boite.passe else 0.4)


## Le choix final : réveiller les passagers, ou couper MÈRE pour toujours.
func _choisir() -> String:
	Sons.jouer("mere", 0.02, -4.0)
	_boite.visible = false
	var centre := CenterContainer.new()
	centre.name = "Choix"
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.add_child(centre)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	centre.add_child(v)
	v.add_child(Interface.texte("C'EST À TOI DE CHOISIR", 44, Interface.OR))
	var pris := [""]
	var premier: Button
	for c in [["reveil", "Réveiller les passagers", "MÈRE reste allumée, avec une nouvelle consigne. Dix mille personnes se lèvent aujourd'hui.", Color(0.6, 0.95, 1.0)],
			["silence", "Couper MÈRE pour toujours", "Les machines tombent partout. Les dormeurs seront réveillés à la main, un par un.", Color(1.0, 0.55, 0.4)]]:
		var b := Interface.bouton(c[1], func(): pris[0] = c[0], 560)
		b.name = c[0]
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_color_override("font_color", c[3])
		v.add_child(b)
		v.add_child(Interface.texte(c[2], 19))
		if premier == null:
			premier = b
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 0.8)
	premier.grab_focus()
	while pris[0] == "":
		await get_tree().process_frame
	centre.queue_free()
	_boite.visible = true
	return pris[0]


func _fondu(a: float, secondes: float) -> void:
	var f := create_tween()
	f.tween_property(_noir, "color:a", a, secondes)
	await f.finished


func _generique() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	var titre := Interface.texte("APOCALIPS", 72, Color(0.96, 0.66, 0.26))
	titre.add_theme_font_override("font", load("res://jeu/interface/RubikDistressed-Regular.ttf"))
	v.add_child(titre)
	for l in ["Le dernier soldat n'était pas le dernier.", "Journaux retrouvés : %d / %d" % [Partie.journaux.size(), Histoire.JOURNAUX.size()], "Plaques retrouvées : %d / %d" % [Partie.total_etoiles(), Histoire.PLAQUES.size()], "Merci d'avoir joué."]:
		v.add_child(Interface.texte(l, 26))
	v.modulate.a = 0.0
	_noir.add_child(v)
	var a := create_tween()
	a.tween_property(v, "modulate:a", 1.0, 1.0)
	a.tween_interval(5.0)
	a.tween_property(v, "modulate:a", 0.0, 0.8)
	await a.finished


# --- Mise en scène ------------------------------------------------------------------
func _sol() -> float:
	return size.y - BoiteTexte.BAS - 34.0


func _monter(p: Dictionary) -> void:
	plan = p
	_t = 0.0
	_prochaine = 0.6
	for c in _scene.get_children():
		c.queue_free()
	_images.clear()
	for i in 4:
		_images.append(load("res://jeu/images/apo/fond_%s_%d.png" % [p.fond, i]))
	_tuiles = load("res://jeu/images/apo/atlas_%s.png" % p.fond)
	if _ambiance:
		_ambiance.queue_free()
	_ambiance = CanvasLayer.new()
	_ambiance.set_script(AMBIANCE)
	if p.fond == "nuit":
		_ambiance.couleur_brume = Color(0.45, 0.95, 0.6, 0.15)
		_ambiance.couleur_cendres = Color(0.7, 1.0, 0.55, 0.7)
		_ambiance.braises = false
	elif p.fond == "hiver":
		_ambiance.couleur_brume = Color(0.75, 0.86, 1.0, 0.2)
		_ambiance.braises = false
		_ambiance.meteo = "neige"
	elif p.fond == "aube":
		_ambiance.couleur_brume = Color(1.0, 0.8, 0.75, 0.14)
		_ambiance.couleur_cendres = Color(1.0, 0.9, 0.7, 0.6)
	elif p.fond == "cendres":
		_ambiance.couleur_brume = Color(0.85, 0.72, 0.58, 0.3)
		_ambiance.couleur_cendres = Color(0.85, 0.8, 0.74, 0.8)
		_ambiance.meteo = "cendres"
	elif p.fond in ["vaisseau", "coeur"]:
		_ambiance.couleur_brume = Color(0.5, 0.75, 1.0, 0.1)
		_ambiance.couleur_cendres = Color(0.6, 0.85, 1.0, 0.45)
		_ambiance.braises = false
		_ambiance.meteo = "aucune"
	add_child(_ambiance)
	if p.has("son"):
		Sons.jouer(p.son, 0.0)
	for a in p.acteurs:
		_acteur(a)
	if "eclair" in p.get("effets", []):
		_eclat.color.a = 0.9
		create_tween().tween_property(_eclat, "color:a", 0.0, 1.2)


func _acteur(a: Dictionary) -> void:
	var k: float = a.get("echelle", ECHELLE if a.has("qui") else 2.0)
	var face: int = a.get("face", 1)
	var n: Node2D
	if a.has("qui"):
		var info: Array = ACTEURS[a.qui]
		var s := AnimatedSprite2D.new()
		s.sprite_frames = load("res://jeu/images/%s.tres" % info[0])
		s.centered = false
		s.offset = Vector2(-info[1], -info[2])
		s.scale = Vector2(face * k, k)
		n = s
	else:
		var s := Sprite2D.new()
		s.texture = load("res://jeu/images/apo/%s.png" % a.image)
		s.offset.y = -s.texture.get_height() * 0.5
		s.scale = Vector2.ONE * k
		n = s
		if a.get("feu", false):
			var f := AnimatedSprite2D.new()
			f.sprite_frames = load("res://ressources_2d/effets/explosions/explosions_spriteframes.tres")
			f.position.y = -64.0
			f.scale = Vector2.ONE * 0.62
			f.show_behind_parent = true
			s.add_child(f)
			f.play(&"feu")
			_lueur(s, Color(1.0, 0.55, 0.2), Vector2(0, -56), 4.0)
		if a.get("lueur", false):
			_lueur(s, Color(1.0, 0.85, 0.5), Vector2(0, -50), 5.0)
	n.set_meta("x", a.x)
	n.set_meta("vol", a.get("vol", 0.0))
	n.position = Vector2(a.x * size.x, _sol())
	_scene.add_child(n)
	if n is AnimatedSprite2D:
		var delai: float = a.get("delai", 0.0)
		if a.get("envers", false):
			n.animation = a.anim
			n.frame = n.sprite_frames.get_frame_count(a.anim) - 1
			await get_tree().create_timer(delai).timeout
			if is_instance_valid(n):
				n.play_backwards(a.anim)
				n.animation_finished.connect(func(): n.play(a.get("puis", "repos")), CONNECT_ONE_SHOT)
		else:
			n.play(a.anim)
	if is_instance_valid(n) and a.has("vers"):
		var m := n.create_tween()
		m.tween_interval(a.get("delai", 0.01))
		m.tween_method(func(x: float): n.set_meta("x", x), float(a.x), float(a.vers), a.duree)
		if a.has("puis"):
			m.tween_callback(func(): n.play(a.puis))


func _lueur(parent: Node, couleur: Color, ou: Vector2, taille: float) -> void:
	var l := Sprite2D.new()
	l.texture = Niveau.LUEUR
	l.material = Niveau.ADDITIF
	l.modulate = Color(couleur, 0.55)
	l.position = ou
	l.scale = Vector2.ONE * taille
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(l)


func _process(delta: float) -> void:
	if plan.is_empty():
		return
	_t += delta
	_defilement += (plan.get("pan", 0.0) + 5.0) * delta
	var effets: Array = plan.get("effets", [])
	var secousse := Vector2.ZERO
	if "tremblement" in effets:
		secousse = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * maxf(1.5, 9.0 - _t * 4.0)
	_decor.position = secousse
	_scene.position = secousse
	for n in _scene.get_children():
		n.position = Vector2(n.get_meta("x", 0.0) * size.x, _sol() - n.get_meta("vol", 0.0)) if n.has_meta("x") else n.position
	_prochaine -= delta
	if "explosions" in effets and _prochaine <= 0.0:
		_prochaine = randf_range(0.5, 1.1)
		var e: Node2D = preload("res://scenes/effets/explosion_fx.tscn").instantiate()
		e.animation_par_defaut = &"rpg_baril"
		e.position = Vector2(randf_range(0.05, 0.95) * size.x, _sol() - randf_range(70.0, 260.0))
		e.scale = Vector2.ONE * randf_range(1.0, 2.2)
		_scene.add_child(e)
		_scene.move_child(e, 0)
		_eclat.color = Color(1.0, 0.6, 0.3, 0.22)
		create_tween().tween_property(_eclat, "color:a", 0.0, 0.35)
		if _t < 6.0:
			Sons.jouer("explosion", 0.25)
	if "alarme" in effets:
		_eclat.color = Color(1.0, 0.12, 0.08, 0.1 + 0.1 * sin(_t * 5.0))
	_decor.queue_redraw()


func _dessiner() -> void:
	if _images.is_empty():
		return
	var t := size + Vector2(24, 24)
	var vit := [0.05, 0.2, 0.5, 1.0]
	for i in 4:
		var im := _images[i]
		var h := t.y - BoiteTexte.BAS + 40.0
		var l := im.get_width() * h / im.get_height()
		var x := -fposmod(_defilement * vit[i], l) - 12.0
		while x < t.x:
			_decor.draw_texture_rect(im, Rect2(floorf(x), -12.0, ceilf(l) + 1.0, h), false)
			x += l
	if "morse" in plan.get("effets", []):  # trois lumières au loin : courte, courte, longue
		var c := fposmod(_t, 3.4)
		if c < 0.2 or (c > 0.5 and c < 0.7) or (c > 1.0 and c < 1.9):
			var ou := Vector2(size.x * 0.8, _sol() - 120.0)
			for k in 4:
				_decor.draw_circle(ou, 6.0 + k * 9.0, Color(1.0, 0.95, 0.6, 0.9 if k == 0 else 0.16))
	var cote := 96.0
	var x2 := -fposmod(_defilement * 2.0, cote * 4.0) - 12.0
	var n := 0
	while x2 < t.x:
		_decor.draw_texture_rect_region(_tuiles, Rect2(floorf(x2), _sol(), cote + 1.0, cote), Rect2((n % 4) * 64, 128, 64, 64))
		_decor.draw_texture_rect_region(_tuiles, Rect2(floorf(x2), _sol() + cote, cote + 1.0, cote), Rect2((4 + n % 4) * 64, 128, 64, 64))
		x2 += cote
		n += 1
