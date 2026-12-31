extends CanvasLayer
## Affichage en jeu, menu pause, écrans de fin et commandes tactiles.

const ETOILE := preload("res://jeu/images/apo/plaque_identite.png")
const PIECE := preload("res://jeu/images/apo/ferraille.png")
const CLE := preload("res://jeu/images/apo/carte.png")
const GRENADE := preload("res://ressources_2d/interface/HUD/CHARACTER HUD/Grenade Icon.png")
const SOLDAT := preload("res://ressources_2d/joueur/soldat/Soldier_1/Idle.png")

var niveau: Niveau
var _vie: BarreVie
var _rouge: TextureRect
var _choc := 0.0
var _boite: BoiteTexte
var _etoiles: Array[TextureRect] = []
var _cle: TextureRect
var _t_pieces: Label
var _t_grenades: Label
var _t_vies: Label
var _message: Label
var _aide: PanelContainer
var _t_aide: Label
var _barre: ProgressBar
var _bloc_boss: VBoxContainer
var _t_boss: Label
var _t_vague: Label
var _ombre: ColorRect
var _panneau: PanelContainer
var _tactile: Node2D
var _touches := {}
var _anim_message: Tween
var _haut: HBoxContainer
var _ligne: HBoxContainer
var _icone_arme: TextureRect
var _t_munitions: Label
var _jauge: ProgressBar
var _t_fureur: Label
var _bloc_combo: VBoxContainer
var _t_combo: Label
var _t_palier: Label
var _t_rang: Label
var _barre_style: ProgressBar
var _eclair: ColorRect
var _anim_combo: Tween
var _temps := 0.0
var _paye := false  ## ferraille du game over déjà mise de côté


func preparer(n: Niveau) -> void:
	niveau = n
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_creer_haut()
	_creer_tactile()
	_creer_panneau()
	n.joueur.vie_changee.connect(func(_v): actualiser())
	n.joueur.grenades_changees.connect(func(_g): actualiser())
	n.joueur.arme_changee.connect(_actualiser_arme)
	n.joueur.fureur_changee.connect(_actualiser_fureur)
	get_viewport().size_changed.connect(_placer)
	_placer()
	actualiser()


func _creer_haut() -> void:
	_rouge = TextureRect.new()  # bords rouges : coup reçu ou vie basse
	_rouge.texture = load("res://jeu/images/apo/vignette_blanche.png")
	_rouge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rouge.stretch_mode = TextureRect.STRETCH_SCALE
	_rouge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rouge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rouge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_rouge.modulate = Color(0.9, 0.08, 0.05, 0.0)
	add_child(_rouge)
	_haut = HBoxContainer.new()
	_haut.add_theme_constant_override("separation", 5)
	_haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_haut)
	var tete := AtlasTexture.new()
	tete.atlas = SOLDAT
	tete.region = Rect2(50, 60, 26, 26)
	_haut.add_child(Interface.image(tete, 44, true))
	_t_vies = Interface.texte("", 24)
	_haut.add_child(_t_vies)
	_haut.add_child(_espace(10))
	_vie = BarreVie.new()
	_vie.maximum = niveau.joueur.vie_max
	_vie.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_haut.add_child(_vie)
	_haut.add_child(_espace(16))
	var capsule := AtlasTexture.new()
	capsule.atlas = PIECE
	capsule.region = Rect2(0, 0, 32, 32)
	_haut.add_child(Interface.image(capsule, 38, true))
	_t_pieces = Interface.texte("", 26)
	_haut.add_child(_t_pieces)
	_haut.add_child(_espace(12))
	_haut.add_child(Interface.image(GRENADE, 44, true))
	_t_grenades = Interface.texte("", 26)
	_haut.add_child(_t_grenades)
	_haut.add_child(_espace(16))
	for i in 3:
		_etoiles.append(Interface.image(ETOILE, 40, true))
		_haut.add_child(_etoiles[i])
	_haut.add_child(_espace(12))
	_cle = Interface.image(CLE, 44, true)
	_haut.add_child(_cle)
	if niveau is Survie:  # ni plaques ni carte : le numéro de la vague
		_cle.visible = false
		for e in _etoiles:
			e.visible = false
		_t_vague = Interface.texte("", 24, Interface.OR)
		_haut.add_child(_t_vague)

	_ligne = HBoxContainer.new()
	_ligne.add_theme_constant_override("separation", 8)
	_ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ligne)
	_icone_arme = Interface.image(load("res://jeu/images/apo/arme_fusil.png"), 34, true)
	_icone_arme.custom_minimum_size = Vector2(84, 32)
	_ligne.add_child(_icone_arme)
	_t_munitions = Interface.texte("", 24)
	_t_munitions.custom_minimum_size.x = 66
	_ligne.add_child(_t_munitions)
	_jauge = ProgressBar.new()
	_jauge.show_percentage = false
	_jauge.max_value = 100.0
	_jauge.custom_minimum_size = Vector2(150, 14)
	_jauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ligne.add_child(_jauge)
	_t_fureur = Interface.texte("", 18, Color(1.0, 0.55, 0.2))
	_ligne.add_child(_t_fureur)
	_bloc_combo = VBoxContainer.new()
	_bloc_combo.add_theme_constant_override("separation", -6)
	_bloc_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_t_rang = Interface.texte("", 76, Interface.OR)
	_t_rang.add_theme_font_override("font", load("res://jeu/interface/RubikDistressed-Regular.ttf"))
	_t_rang.add_theme_constant_override("outline_size", 14)
	_t_rang.pivot_offset = Vector2(150, 48)
	_barre_style = ProgressBar.new()
	_barre_style.show_percentage = false
	_barre_style.max_value = 1.0
	_barre_style.custom_minimum_size = Vector2(150, 8)
	_barre_style.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_t_combo = Interface.texte("", 24, Interface.CREME)
	_t_palier = Interface.texte("", 22, Color(1.0, 0.45, 0.2))
	_bloc_combo.add_child(_t_rang)
	_bloc_combo.add_child(_t_palier)
	_bloc_combo.add_child(_barre_style)
	_bloc_combo.add_child(_t_combo)
	_eclair = ColorRect.new()  # grand flash (Déluge)
	_eclair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eclair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclair.color = Color(1, 1, 1, 0)
	add_child(_eclair)
	_bloc_combo.modulate.a = 0.0
	add_child(_bloc_combo)

	_message = Interface.texte("", 40, Interface.OR)
	_message.modulate.a = 0.0
	add_child(_message)
	_aide = PanelContainer.new()
	_t_aide = Interface.texte("", 22)
	_aide.add_child(_t_aide)
	_aide.visible = false
	_aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aide)
	_bloc_boss = VBoxContainer.new()
	_t_boss = Interface.texte("", 20, Interface.OR)
	_bloc_boss.add_child(_t_boss)
	_barre = ProgressBar.new()
	_barre.show_percentage = false
	_barre.custom_minimum_size = Vector2(460, 18)
	_bloc_boss.add_child(_barre)
	_bloc_boss.visible = false
	add_child(_bloc_boss)


func _espace(l: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = l
	return c


func _creer_tactile() -> void:
	_tactile = Node2D.new()
	add_child(_tactile)
	for duo in [["gauche", "move_left"], ["droite", "move_right"], ["haut", "move_up"], ["bas", "move_down"], ["saut", "sauter"], ["tir", "tirer"], ["grenade", "grenade"], ["frappe", "frappe"], ["esquive", "esquive"], ["arme", "arme"], ["fureur", "fureur"], ["harpon", "harpon"], ["pause", ""]]:
		var b := TouchScreenButton.new()
		b.texture_normal = load("res://jeu/images/tactile_%s.png" % duo[0])
		b.texture_pressed = load("res://jeu/images/tactile_%s_appui.png" % duo[0])
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		b.action = duo[1]
		b.passby_press = duo[0] in ["gauche", "droite", "haut", "bas"]
		var rond := CircleShape2D.new()
		rond.radius = b.texture_normal.get_width() * 0.58  # zone un peu plus large que le dessin
		b.shape = rond
		_touches[duo[0]] = b
		if duo[0] == "pause":
			b.pressed.connect(pause)
			add_child(b)  # toujours visible, même à la souris
		else:
			_tactile.add_child(b)
	_touches.pause.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS


func _creer_panneau() -> void:
	_ombre = ColorRect.new()
	_ombre.color = Color(0, 0, 0, 0.6)
	_ombre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ombre.visible = false
	add_child(_ombre)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ombre.add_child(centre)
	_panneau = PanelContainer.new()
	centre.add_child(_panneau)


func _placer() -> void:
	var t := get_viewport().get_visible_rect().size
	var m := Interface.marges_sures(get_viewport())
	_haut.position = m - Vector2(4, 8)
	_ligne.position = m + Vector2(0, 40)
	_bloc_combo.size = Vector2(300, 70)
	_bloc_combo.position = Vector2(t.x - m.x - 300, 84)
	_bloc_combo.pivot_offset = Vector2(150, 30)
	_message.size = Vector2(t.x, 60)
	_message.position = Vector2(0, t.y * 0.2)
	_bloc_boss.position = Vector2(t.x * 0.5 - 230, 74)
	_mettre(_touches.gauche, Vector2(m.x + 70, t.y - 100))
	_mettre(_touches.droite, Vector2(m.x + 232, t.y - 100))
	_mettre(_touches.haut, Vector2(m.x + 151, t.y - 222))
	_mettre(_touches.bas, Vector2(m.x + 260, t.y - 222))
	_mettre(_touches.saut, Vector2(t.x - m.x - 76, t.y - 104))
	_mettre(_touches.tir, Vector2(t.x - m.x - 240, t.y - 104))
	_mettre(_touches.grenade, Vector2(t.x - m.x - 100, t.y - 246))
	_mettre(_touches.frappe, Vector2(t.x - m.x - 382, t.y - 84))
	_mettre(_touches.esquive, Vector2(t.x - m.x - 232, t.y - 246))
	_mettre(_touches.arme, Vector2(t.x - m.x - 352, t.y - 204))
	_mettre(_touches.fureur, Vector2(t.x - m.x - 100, t.y - 372))
	_mettre(_touches.harpon, Vector2(t.x - m.x - 232, t.y - 362))
	_mettre(_touches.pause, Vector2(t.x - m.x - 32, m.y + 28))


func _mettre(b: TouchScreenButton, centre: Vector2) -> void:
	b.position = centre - b.texture_normal.get_size() * 0.5


func _process(delta: float) -> void:
	_temps += delta
	_choc = move_toward(_choc, 0.0, 2.2 * delta)
	var part := float(niveau.joueur.vie) / niveau.joueur.vie_max
	var alerte := (0.45 + 0.25 * sin(_temps * 6.0)) if part <= 0.3 and part > 0.0 else 0.0
	_rouge.modulate.a = 0.0 if niveau.fini else maxf(_choc * 0.9, alerte)
	var plein := niveau.joueur.fureur >= 100.0 or niveau.joueur.en_fureur > 0.0
	_jauge.modulate = Color(1.0, 0.9, 0.7).lerp(Color(1.9, 1.2, 0.6), 0.5 + 0.5 * sin(_temps * 9.0)) if plein else Color.WHITE
	if niveau.joueur.recharge_en_cours() >= 0.0:
		_t_munitions.modulate.a = 0.45 + 0.4 * sin(_temps * 14.0)
	else:
		_t_munitions.modulate.a = 1.0
	var libre := not get_tree().paused and not niveau.fini
	_tactile.visible = Partie.tactile and libre
	_touches.pause.visible = libre
	if _tactile.visible:
		# Haut / bas n'apparaissent que près d'une échelle, pour ne pas encombrer l'écran.
		var p := niveau.joueur.global_position
		var pres := niveau.joueur.sur_echelle or niveau.echelle_en(p + Vector2(0, -6)) or niveau.echelle_en(p + Vector2(0, 10))
		_touches.haut.visible = pres
		_touches.bas.visible = pres
		_touches.fureur.visible = niveau.joueur.fureur >= 100.0 or niveau.joueur.en_fureur > 0.0
		_touches.harpon.modulate.a = 0.35 if niveau.joueur.tech.attente_harpon > 0.0 else 1.0
	if _aide.visible:
		var t := get_viewport().get_visible_rect().size
		_aide.reset_size()
		_aide.position = Vector2((t.x - _aide.size.x) * 0.5, 78)


func _unhandled_input(event: InputEvent) -> void:
	if _boite:
		return
	if event.is_action_pressed("pause"):
		basculer_pause()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _touches.pause.visible:
		# Le bouton pause marche aussi à la souris sur PC.
		var centre: Vector2 = _touches.pause.position + _touches.pause.texture_normal.get_size() * 0.5
		if event.device != InputEvent.DEVICE_ID_EMULATION and event.position.distance_to(centre) < 38.0:
			pause()


func _notification(quoi: int) -> void:
	if niveau == null or _boite:
		return
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		basculer_pause()
	elif quoi == NOTIFICATION_APPLICATION_PAUSED or (quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile")):
		pause()


func actualiser() -> void:
	if niveau.joueur.vie < _vie.vie:
		_choc = 1.0
	_vie.changer(niveau.joueur.vie)
	for i in 3:
		_etoiles[i].modulate = Color.WHITE if i < niveau.etoiles else Color(0.42, 0.42, 0.46, 0.6)
	_cle.modulate = Color.WHITE if niveau.a_la_cle else Color(0.42, 0.42, 0.46, 0.6)
	_t_pieces.text = str(niveau.pieces)
	_t_grenades.text = str(niveau.joueur.grenades)
	_t_vies.text = "x%d" % niveau.vies
	if _t_vague:
		_t_vague.text = "VAGUE %d   RECORD %d" % [niveau.vague, Partie.record_survie]


func _actualiser_arme() -> void:
	var j := niveau.joueur
	_icone_arme.texture = load("res://jeu/images/apo/%s.png" % Armes.LISTE[j.arme].icone)
	_t_munitions.text = str(j.chargeur if j.arme == 0 else j.munitions[j.arme])
	var peu: bool = (j.chargeur <= 6) if j.arme == 0 else j.munitions[j.arme] <= 2
	_t_munitions.self_modulate = Color(1.0, 0.45, 0.35) if peu else Color.WHITE


func _actualiser_fureur() -> void:
	var j := niveau.joueur
	_jauge.value = j.fureur
	_t_fureur.text = ("DÉLUGE !" if Partie.tactile else "DÉLUGE : E") if j.en_fureur > 0.0 else ("" if j.fureur < 100.0 else ("PRÊTE" if Partie.tactile else "FUREUR : E"))


func montrer_combo(n: int) -> void:
	_t_combo.text = "%d COUPS" % n if n >= 3 else ""


func montrer_style(rang: int, part: float, monte: bool) -> void:
	_barre_style.value = part
	if rang == 0:
		if _bloc_combo.modulate.a > 0.0 and (_anim_combo == null or not _anim_combo.is_running()):
			_anim_combo = create_tween()
			_anim_combo.tween_property(_bloc_combo, "modulate:a", 0.0, 0.3)
		return
	if _anim_combo:
		_anim_combo.kill()
		_anim_combo = null
	_bloc_combo.modulate.a = 1.0
	var r: Array = Niveau.RANGS[rang]
	if _t_rang.text != r[0]:
		_t_rang.text = r[0]
		_t_palier.text = r[1]
		_t_rang.add_theme_color_override("font_color", r[3])
		_t_palier.add_theme_color_override("font_color", r[3])
		_barre_style.modulate = r[3]
	if monte:
		if rang >= 3:
			Sons.jouer("palier", 0.0, -8.0 + rang)
		_t_rang.scale = Vector2.ONE * 1.8
		create_tween().tween_property(_t_rang, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func eclair(couleur: Color, force: float) -> void:
	_eclair.color = Color(couleur, force * (0.35 if Partie.effets_reduits else 1.0))
	create_tween().tween_property(_eclair, "color:a", 0.0, 0.5)


func message(texte: String, secondes: float) -> void:
	_message.text = texte
	if _anim_message:
		_anim_message.kill()
	_anim_message = create_tween()
	_anim_message.tween_property(_message, "modulate:a", 1.0, 0.15)
	_anim_message.tween_interval(secondes)
	_anim_message.tween_property(_message, "modulate:a", 0.0, 0.4)


func aide(texte: String) -> void:
	_t_aide.text = texte
	_aide.visible = texte != ""


func montrer_boss(vie: int, maximum: int) -> void:
	_bloc_boss.visible = vie > 0
	if is_instance_valid(niveau.boss):
		_t_boss.text = niveau.boss.nom_boss
	_barre.max_value = maximum
	_barre.value = vie


func cacher_boss() -> void:
	_bloc_boss.visible = false


## Réplique pendant le jeu (le jeu est en pause, l'affichage s'efface).
func dialogue(textes: Array) -> void:
	for c in [_haut, _ligne, _bloc_combo, _aide, _message]:
		c.modulate.a = 0.0
	_boite = BoiteTexte.new()
	add_child(_boite)
	await _boite.dire(textes)
	await _boite.fermer()
	_boite = null
	for c in [_haut, _ligne, _aide]:
		c.modulate.a = 1.0


# --- Panneaux ---------------------------------------------------------------------
func _ouvrir(elements: Array) -> void:
	for e in _panneau.get_children():
		e.queue_free()
		_panneau.remove_child(e)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_panneau.add_child(v)
	var focus_donne := false
	for e in elements:
		v.add_child(e)
		if e is Button and not focus_donne:
			focus_donne = true
			e.grab_focus()
	_panneau.reset_size()
	_ombre.visible = true
	_aide.visible = false


func basculer_pause() -> void:
	if get_tree().paused:
		reprendre()
	else:
		pause()


func pause() -> void:
	if niveau.fini or get_tree().paused:
		return
	get_tree().paused = true
	_ouvrir([
		Interface.texte("PAUSE", 42, Interface.OR),
		Interface.texte("Difficulté : %s" % niveau.difficulte.nom, 20, niveau.difficulte.couleur),
		Interface.bouton("Reprendre", reprendre),
		Interface.bouton("Recommencer", _recommencer),
		Interface.reglages_sons(),
		Interface.bouton("Menu principal", _menu),
	])


func reprendre() -> void:
	if niveau.fini:
		return
	_ombre.visible = false
	get_tree().paused = false


func _recommencer() -> void:
	niveau.recommencer()


func _menu() -> void:
	Partie.aller(Partie.MENU)


func montrer_defaite() -> void:
	var titre := Interface.texte("GAME OVER", 104, Color(0.86, 0.17, 0.11))
	titre.add_theme_font_override("font", load("res://jeu/interface/RubikDistressed-Regular.ttf"))
	titre.add_theme_constant_override("outline_size", 20)
	if niveau is Survie:
		_defaite_survie(titre)
		return
	var garde := niveau.pieces / 2  # la moitié de la ferraille est sauvée, même en cas d'échec
	var elements := [
		titre,
		Interface.texte(Histoire.CHUTES.pick_random(), 24, Color(0.93, 0.83, 0.68)),
		Interface.texte("Ennemis battus : %d      Ferraille : %d      Plaques : %d / 3" % [niveau.tues, niveau.pieces, niveau.etoiles], 22),
	]
	if niveau.continues > 0:
		elements.append(Interface.bouton("Repartir du dernier feu  (reste %d)" % niveau.continues, _continuer, 470))
		elements.append(Interface.texte("Tu perds la moitié de ta ferraille.", 17))
	elements.append(Interface.bouton("Recommencer le niveau", func():
		_empocher(garde)
		_recommencer(), 470))
	elements.append(Interface.bouton("Abandonner", func():
		_empocher(garde)
		_menu(), 470))
	if garde > 0:
		elements.append(Interface.texte("%d ferrailles gardées pour l'atelier si tu arrêtes ici." % garde, 17))
	_tomber(titre, elements)


func _empocher(nombre: int) -> void:
	niveau.pieces = 0  # un double appui ne paie pas deux fois
	if Partie.niveau == niveau and not _paye:
		_paye = true
		Partie.pieces += nombre
		Partie.sauvegarder()


func _defaite_survie(titre: Label) -> void:
	var elements := [
		titre,
		Interface.texte("%d vague%s repoussée%s" % [niveau.vagues_tenues(), "s" if niveau.vagues_tenues() > 1 else "", "s" if niveau.vagues_tenues() > 1 else ""], 34, Interface.OR),
		Interface.texte("NOUVEAU RECORD !" if niveau.record_battu else "Record : %d" % Partie.record_survie, 24, Color(0.6, 0.95, 0.5) if niveau.record_battu else Interface.CREME),
		Interface.texte("Ennemis battus : %d      Ferraille gagnée : %d      Meilleur combo : %d" % [niveau.tues, niveau.pieces, niveau.meilleur_combo], 22),
		Interface.bouton("Retenter", _recommencer, 470),
		Interface.bouton("Atelier", _atelier.bind(_defaite_survie_retour), 470),
		Interface.bouton("Menu principal", _menu, 470),
	]
	_tomber(titre, elements)


func _defaite_survie_retour() -> void:
	montrer_defaite()


## L'atelier par-dessus l'écran de fin ; « retour » le réaffiche.
func _atelier(retour: Callable) -> void:
	_panneau.remove_theme_stylebox_override("panel")
	var fermer := Interface.bouton("Retour", retour, 240)
	fermer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ouvrir([Interface.texte("ATELIER", 38, Interface.OR), Atelier.page(), fermer])


## Entrée en scène de l'écran GAME OVER.
func _tomber(titre: Label, elements: Array) -> void:
	_panneau.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_ouvrir(elements)
	_ombre.color = Color(0.03, 0.0, 0.0, 0.0)
	_panneau.modulate.a = 0.0
	titre.pivot_offset = Vector2(400, 60)
	titre.scale = Vector2.ONE * 1.7
	var a := create_tween()
	a.tween_property(_ombre, "color:a", 0.86, 0.9)
	a.parallel().tween_property(_panneau, "modulate:a", 1.0, 0.5).set_delay(0.5)
	a.parallel().tween_property(titre, "scale", Vector2.ONE, 0.45).set_delay(0.5).set_ease(Tween.EASE_IN)
	a.tween_callback(Sons.musique.bind("histoire"))


func _continuer() -> void:
	_ombre.visible = false
	_ombre.color = Color(0, 0, 0, 0.6)
	_panneau.remove_theme_stylebox_override("panel")
	niveau.continuer()


func montrer_victoire() -> void:
	var rang := HBoxContainer.new()
	rang.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var e := Interface.image(ETOILE, 96, true)
		e.modulate = Color(0.35, 0.35, 0.38, 0.6)
		rang.add_child(e)
		if i < niveau.etoiles:
			var a := create_tween()
			a.tween_interval(0.35 + i * 0.35)
			a.tween_callback(Sons.jouer.bind("etoile", 0.0))
			a.tween_property(e, "modulate", Color.WHITE, 0.2)
	var elements := [
		Interface.texte((niveau.nom_boss + (" EST TOMBÉE" if niveau.nom_boss == "MÈRE" else " EST TOMBÉ")) if niveau.nom_boss else "NIVEAU TERMINÉ", 42, Interface.OR),
		rang,
		Interface.texte("Ferraille : %d      Temps : %s" % [niveau.pieces, Partie.format_temps(niveau.duree)], 24),
		Interface.texte("Ennemis battus : %d      Meilleur combo : %d" % [niveau.tues, niveau.meilleur_combo], 24),
		Interface.texte("Style : %s   (+%d ferraille)" % [Niveau.RANGS[niveau.meilleur_rang][1] if niveau.meilleur_rang else "aucun", niveau.meilleur_rang * 4], 24, Niveau.RANGS[niveau.meilleur_rang][3]),
		Interface.texte("Difficulté : %s" % niveau.difficulte.nom, 20, niveau.difficulte.couleur),
	]
	if not Partie.dernier_niveau():
		elements.append(Interface.bouton("Niveau suivant", Partie.niveau_suivant))
	else:
		elements.append(Interface.bouton("Faire face à MÈRE", Partie.raconter.bind("fin", -1)))
		elements.append(Interface.texte("Plaques au total : %d / %d" % [Partie.total_etoiles(), Partie.NIVEAUX.size() * 3], 24))
	elements.append(Interface.bouton("Atelier  (%d)" % Partie.pieces, _atelier.bind(montrer_victoire)))
	elements.append(Interface.bouton("Rejouer", _recommencer))
	elements.append(Interface.bouton("Menu principal", _menu))
	_ouvrir(elements)
