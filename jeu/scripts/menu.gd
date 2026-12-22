extends Control
## Menu principal : jouer, choix du niveau, réglages, aide et crédits.

const ETOILE := preload("res://jeu/images/apo/plaque_identite.png")
var _page: Control
var _accueil := true


func _ready() -> void:
	get_tree().paused = false
	Sons.musique("menu")
	$Soldat.play(&"course")
	get_viewport().size_changed.connect(_placer)
	_placer()
	accueil()


func _placer() -> void:
	var t := get_viewport_rect().size
	$Sol.position = Vector2(-40, t.y - 96)
	$Sol.size = Vector2(t.x * 0.5 + 200, 64)
	$Soldat.position = Vector2(t.x * 0.2, t.y - 96)


func _process(delta: float) -> void:
	$Fond.defilement += 150.0 * delta
	$Sol.position.x = -fposmod($Fond.defilement, 128.0)


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		_retour()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_retour()


func _retour() -> void:
	if _accueil:
		if not OS.has_feature("web"):
			get_tree().quit()
	else:
		accueil()


func _changer(contenu: Control, focus: Control) -> void:
	if _page:
		_page.queue_free()
	_page = CenterContainer.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	_page.add_child(contenu)
	if focus:
		focus.grab_focus()


func accueil() -> void:
	_accueil = true
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var titre := Interface.texte("APOCALIPS", 84, Color(0.96, 0.66, 0.26))
	titre.add_theme_font_override("font", load("res://jeu/interface/RubikDistressed-Regular.ttf"))
	titre.add_theme_constant_override("outline_size", 18)
	titre.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.04))
	v.add_child(titre)
	v.add_child(Interface.texte("LE DERNIER SOLDAT", 24, Color(0.93, 0.83, 0.68)))
	var bilan := HBoxContainer.new()
	bilan.alignment = BoxContainer.ALIGNMENT_CENTER
	bilan.add_child(Interface.image(ETOILE, 38, true))
	bilan.add_child(Interface.texte("%d / %d" % [Partie.total_etoiles(), Partie.NIVEAUX.size() * 3], 26))
	var d: Dictionary = Difficulte.LISTE[Partie.difficulte]
	if not (Partie.debloques == 1 and Partie.etoiles.is_empty()):
		bilan.add_child(Interface.texte("     %s" % d.nom, 22, d.couleur))
	v.add_child(bilan)
	var nouveau := Partie.debloques == 1 and Partie.etoiles.is_empty()
	var b := Interface.bouton("Jouer" if nouveau else "Continuer", difficulte.bind(Partie.commencer) if nouveau else Partie.commencer)
	var suite: Array[Button] = [b, Interface.bouton("Niveaux", niveaux), Interface.bouton("Histoire", histoire), Interface.bouton("Réglages", reglages), Interface.bouton("Commandes", commandes), Interface.bouton("Quitter", get_tree().quit)]
	if OS.has_feature("web"):  # dans un navigateur, on ferme l'onglet
		suite.pop_back().free()
	for s in suite:
		s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		s.custom_minimum_size.y = 52
		v.add_child(s)
	_changer(v, b)


func _cadre(titre: String, contenu: Control, focus: Control = null) -> void:
	_accueil = false
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(Interface.texte(titre, 38, Interface.OR))
	v.add_child(contenu)
	var retour := Interface.bouton("Retour", accueil, 240)
	retour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(retour)
	_changer(p, focus if focus else retour)


func niveaux() -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	var premier: Button
	for i in Partie.NIVEAUX.size():
		var ouvert: bool = i < Partie.debloques
		var b := Interface.bouton("%d\n%s" % [i + 1, Partie.NIVEAUX[i].titre if ouvert else "Verrouillé"], Partie.jouer_niveau.bind(i), 290)
		b.custom_minimum_size.y = 136
		b.add_theme_font_size_override("font_size", 18)
		b.disabled = not ouvert
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		if ouvert:
			premier = b
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			h.offset_top = -40
			h.offset_bottom = -8
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for e in 3:
				var im := Interface.image(ETOILE, 32, true)
				im.modulate = Color.WHITE if e < Partie.etoiles.get(i, 0) else Color(0.35, 0.35, 0.38, 0.6)
				h.add_child(im)
			b.add_child(h)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(b)
	_cadre("CHOISIS TON NIVEAU", g, premier)


## Revoir les cinématiques déjà débloquées.
func histoire() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var vues := Partie.histoires_vues()
	var premier: Button
	for i in Histoire.ORDRE.size():
		var nom: String = Histoire.ORDRE[i]
		var ouvert := i < vues
		var b := Interface.bouton("%d.  %s" % [i + 1, Histoire.TITRES[nom] if ouvert else "???"], Partie.raconter.bind(nom, -1), 420)
		b.custom_minimum_size.y = 48
		b.add_theme_font_size_override("font_size", 20)
		b.disabled = not ouvert
		if ouvert and not premier:
			premier = b
		v.add_child(b)
	_cadre("HISTOIRE", v, premier)


## Choix de la difficulté, puis « suite » : la partie qui commence, ou le retour aux réglages.
func difficulte(suite: Callable) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var choisi: Button
	for i in Difficulte.LISTE.size():
		var d: Dictionary = Difficulte.LISTE[i]
		var actuel := i == Partie.difficulte
		var b := Interface.bouton(("> %s <" if actuel else "%s") % d.nom, func():
			Partie.difficulte = i
			Partie.sauvegarder()
			suite.call(), 420)
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for etat in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(etat, d.couleur)
		if actuel:
			choisi = b
		v.add_child(b)
		v.add_child(Interface.texte(d.texte, 17))
	_cadre("DIFFICULTÉ", v, choisi)


func reglages() -> void:
	var v := Interface.reglages_sons()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Interface.bouton("Difficulté : %s" % Difficulte.LISTE[Partie.difficulte].nom, difficulte.bind(reglages)))
	if not Partie.mobile():
		v.add_child(Interface.bouton("Plein écran", func():
			var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)))
	var effacer := Interface.bouton("Effacer ma progression", func(): pass)
	effacer.pressed.connect(func():
		if effacer.has_meta("sur"):
			Partie.effacer_progression()
			effacer.text = "Progression effacée"
			effacer.disabled = true
		else:
			effacer.set_meta("sur", true)
			effacer.text = "Appuie encore pour confirmer")
	v.add_child(effacer)
	_cadre("RÉGLAGES", v)


func commandes() -> void:
	var t := Interface.texte("""PC  —  Se déplacer : A / D ou flèches     Sauter : Espace, W ou haut
Tirer : J, X ou clic gauche     Baïonnette : F ou molette appuyée     Esquive : Maj ou L
Changer d'arme : Q ou molette     Recharger : R     Grenade : K, C ou clic droit     Fureur : E
Manette  —  A sauter, X tirer, Y baïonnette, B grenade, LB esquive, LT arme, RT fureur
Téléphone  —  boutons à l'écran (la flamme apparaît quand la fureur est prête)

Éclair rouge = l'ennemi attaque : esquive ! La baïonnette renvoie les tirs des robots.
Garde le tir appuyé et pars en arrière : le soldat recule en tirant, sans tourner le dos.
En sautant, vise la tête : dégâts doublés. Enchaîne les coups pour remplir la fureur.
Trouve la carte d'accès, puis ouvre le coffre blindé. 3 plaques de ton unité par niveau.

Images : CraftPix.net     Polices : Rubik, Black Ops One (OFL)     Moteur : Godot""", 19)
	_cadre("COMMANDES", t)
