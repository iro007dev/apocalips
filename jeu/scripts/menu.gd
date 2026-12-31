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
	var suite: Array[Button] = [b, Interface.bouton("Niveaux", niveaux), Interface.bouton("Survie", survie), Interface.bouton("Atelier  !" if Atelier.abordable() else "Atelier", atelier), Interface.bouton("Histoire", histoire), Interface.bouton("Journaux", journaux), Interface.bouton("Réglages", reglages), Interface.bouton("Commandes", commandes), Interface.bouton("Quitter", get_tree().quit)]
	if OS.has_feature("web"):  # dans un navigateur, on ferme l'onglet
		suite.pop_back().free()
	var grille := GridContainer.new()
	grille.columns = 2
	grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grille.add_theme_constant_override("h_separation", 12)
	grille.add_theme_constant_override("v_separation", 10)
	suite[2].disabled = not Partie.survie_ouverte()
	for s in suite:
		s.custom_minimum_size = Vector2(270, 56)
		if s == b:  # « Jouer » en grand, le reste sur deux colonnes
			s.custom_minimum_size = Vector2(320, 68)
			s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(s)
		else:
			grille.add_child(s)
	v.add_child(grille)
	if not OS.has_feature("web"):  # seul sur la dernière ligne : on le centre
		suite[-1].reparent(v)
		suite[-1].size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
		b.custom_minimum_size.y = 124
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


func atelier() -> void:
	_cadre("ATELIER", Atelier.page())


func survie() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(Interface.texte("Une arène. Une seule vie. Des vagues sans fin.\nToutes les 5 vagues, un boss. Toute la ferraille est gardée.", 21))
	v.add_child(Interface.texte("Record : %d vague%s" % [Partie.record_survie, "s" if Partie.record_survie > 1 else ""], 28, Interface.OR))
	var b := Interface.bouton("Entrer dans l'arène", Partie.jouer_survie, 420)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	_cadre("SURVIE", v, b)


## Revoir les cinématiques déjà débloquées.
func histoire() -> void:
	var v := GridContainer.new()
	v.columns = 2
	v.add_theme_constant_override("h_separation", 14)
	v.add_theme_constant_override("v_separation", 10)
	var premier: Button
	for i in Histoire.ORDRE.size():
		var nom: String = Histoire.ORDRE[i]
		var ouvert := Partie.histoire_ouverte(nom)
		var b := Interface.bouton("%d.  %s" % [i + 1, Histoire.TITRES[nom] if ouvert else "???"], Partie.raconter.bind(nom, -1), 420)
		b.custom_minimum_size.y = 58
		b.add_theme_font_size_override("font_size", 19)
		b.disabled = not ouvert
		if ouvert and not premier:
			premier = b
		v.add_child(b)
	var o := Interface.bouton("Séquence d'ouverture", Partie.aller.bind(Partie.OUVERTURE), 420)
	o.custom_minimum_size.y = 58
	o.add_theme_font_size_override("font_size", 19)
	v.add_child(o)
	_cadre("HISTOIRE", v, premier if premier else o)


## Les journaux trouvés : la liste à gauche, la page à droite.
func journaux() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	var liste := GridContainer.new()
	liste.columns = 2
	liste.add_theme_constant_override("h_separation", 8)
	liste.add_theme_constant_override("v_separation", 6)
	h.add_child(liste)
	var page := VBoxContainer.new()
	page.custom_minimum_size = Vector2(500, 400)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 12)
	h.add_child(page)
	var titre := Interface.texte("", 27, Interface.OR)
	var auteur := Interface.texte("", 18, Color(0.75, 0.68, 0.58))
	var texte := Interface.texte("Un journal est caché dans chaque niveau.\nTrouve-les pour comprendre ce qui s'est vraiment passé." if Partie.journaux.is_empty() else "Choisis une page.", 21)
	for l in [titre, auteur, texte]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(l)
	var premier: Button
	for i in Histoire.JOURNAUX.size():
		var j: Array = Histoire.JOURNAUX[i]
		var trouve := Partie.journaux.has(i)
		var b := Interface.bouton("%d.  %s" % [i + 1, j[0] if trouve else "???"], func():
			titre.text = j[0]
			auteur.text = j[1]
			texte.text = "« %s »" % j[2].replace("« ", "“").replace(" »", "”"), 292)
		b.custom_minimum_size.y = 56
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = not trouve
		if trouve and not premier:
			premier = b
		liste.add_child(b)
	_cadre("JOURNAUX  %d / %d" % [Partie.journaux.size(), Histoire.JOURNAUX.size()], h, premier)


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
	var effets := Interface.bouton("", func(): pass)
	var nommer := func(): effets.text = "Effets visuels : %s" % ("réduits" if Partie.effets_reduits else "complets")
	nommer.call()
	effets.pressed.connect(func():
		Partie.effets_reduits = not Partie.effets_reduits
		Partie.sauvegarder()
		nommer.call())
	v.add_child(effets)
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
	var t := Interface.texte("""PC  —  Se déplacer : A / D ou flèches     Sauter : Espace, W ou haut     Tirer : J, X ou clic gauche
Lame : F ou molette appuyée     Esquive : Maj ou L     Harpon : G     Grenade : K, C ou clic droit
Changer d'arme : Q ou molette     Recharger : R     Fureur : E, puis encore E pour le Déluge
Manette  —  A sauter, X tirer, Y lame, B grenade, LB esquive, RB harpon, LT arme, RT fureur

COMBAT
Coup montant : garde la lame appuyée (ou haut + lame), puis continue à frapper en l'air
Plongeon : garde la lame appuyée en l'air (ou bas + lame)     Fente : lame pendant une esquive
Contre : frappe juste au moment où l'ennemi t'attaque     Exécution : lame sur un losange rouge (rend de la vie)
Harpon : attire les ennemis légers, te tire vers les gros et les anneaux
Varie tes coups pour monter en style, de D jusqu'à Ω : le style rapporte de la ferraille.

Images : CraftPix.net     Polices : Rubik, Black Ops One (OFL)     Moteur : Godot""", 19)
	_cadre("COMMANDES", t)
