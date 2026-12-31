class_name Atelier
## L'atelier : on y dépense la ferraille ramassée pour améliorer le soldat. Tout l'équilibrage se fait ici.

const PRIX := [30, 70, 130]  ## prix des niveaux 1, 2 et 3
const LISTE := [
	{"id": "fusil", "nom": "Fusil d'assaut", "icone": "arme_fusil", "texte": "+8 balles, recharge plus rapide"},
	{"id": "pompe", "nom": "Fusil à pompe", "icone": "arme_pompe", "texte": "+2 plombs par tir, +6 cartouches"},
	{"id": "plasma", "nom": "Canon à plasma", "icone": "arme_plasma", "texte": "+1 dégât, +3 cellules"},
	{"id": "lame", "nom": "Baïonnette", "icone": "atelier_lame", "texte": "+1 dégât à chaque coup"},
	{"id": "gilet", "nom": "Gilet renforcé", "icone": "atelier_gilet", "texte": "+20 points de vie"},
	{"id": "grenades", "nom": "Grenades", "icone": "boite_grenades", "texte": "+1 au départ, explosion plus large"},
	{"id": "bottes", "nom": "Bottes légères", "icone": "atelier_bottes", "texte": "Esquive prête plus vite, course +4 %"},
	{"id": "fureur", "nom": "Fureur", "icone": "atelier_fureur", "texte": "Dure 1,5 seconde de plus"},
]


static func niveau(id: String) -> int:
	return clampi(int(Partie.ameliorations.get(id, 0)), 0, PRIX.size())


## Prix du prochain niveau, ou -1 si l'amélioration est au maximum.
static func prix(id: String) -> int:
	return PRIX[niveau(id)] if niveau(id) < PRIX.size() else -1


static func acheter(id: String) -> bool:
	var p := prix(id)
	if p < 0 or Partie.pieces < p:
		return false
	Partie.pieces -= p
	Partie.ameliorations[id] = niveau(id) + 1
	Partie.sauvegarder()
	return true


## Vrai s'il y a quelque chose à acheter (petit signal dans les menus).
static func abordable() -> bool:
	return LISTE.any(func(a): return prix(a.id) > 0 and Partie.pieces >= prix(a.id))


static func appliquer(j: JoueurSoldat) -> void:
	j.chargeur_max = Armes.CHARGEUR + 8 * niveau("fusil")
	j.duree_recharge = Armes.RECHARGE * (1.0 - 0.13 * niveau("fusil"))
	j.munitions_max = [0, Armes.LISTE[1].max + 6 * niveau("pompe"), Armes.LISTE[2].max + 3 * niveau("plasma")]
	j.plombs = 2 * niveau("pompe")
	j.degats_plasma = niveau("plasma")
	j.degats_lame = niveau("lame")
	j.vie_max += 20 * niveau("gilet")
	j.grenades_max += niveau("grenades")
	j.grenades += niveau("grenades")
	j.rayon_grenade = 1.0 + 0.12 * niveau("grenades")
	j.repos_esquive *= 1.0 - 0.18 * niveau("bottes")
	j.vitesse *= 1.0 + 0.04 * niveau("bottes")
	j.duree_fureur += 1.5 * niveau("fureur")
	j.chargeur = j.chargeur_max
	j.vie = j.vie_max


# --- Affichage ----------------------------------------------------------------------
## Grille d'achat, la même dans le menu et après un niveau.
static func page() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_remplir(v, "")
	return v


static func _remplir(v: VBoxContainer, garder: String) -> void:
	for e in v.get_children():
		v.remove_child(e)
		e.queue_free()
	var banque := HBoxContainer.new()
	banque.alignment = BoxContainer.ALIGNMENT_CENTER
	var piece := AtlasTexture.new()
	piece.atlas = load("res://jeu/images/apo/ferraille.png")
	piece.region = Rect2(0, 0, 32, 32)
	banque.add_child(Interface.image(piece, 36, true))
	banque.add_child(Interface.texte("%d" % Partie.pieces, 28))
	v.add_child(banque)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for a in LISTE:
		var b := _case(v, a)
		g.add_child(b)
		if a.id == garder:
			b.grab_focus()


static func _case(v: VBoxContainer, a: Dictionary) -> Button:
	var p := prix(a.id)
	var b := Interface.bouton("", func():
		if acheter(a.id):
			Sons.jouer("recharge", 0.0)
			_remplir(v, a.id)
		else:
			Sons.jouer("refus", 0.0), 510)
	b.name = a.id
	b.custom_minimum_size.y = 90
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var icone := Interface.image(load("res://jeu/images/apo/%s.png" % a.icone), 48, true)
	icone.custom_minimum_size.x = 76
	h.add_child(icone)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_theme_constant_override("separation", 0)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t)
	for l in [Interface.texte(a.nom, 20, Interface.OR), Interface.texte(a.texte, 16)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(l)
	var crans := HBoxContainer.new()
	crans.add_theme_constant_override("separation", 5)
	crans.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in PRIX.size():
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(30, 6)
		c.color = Interface.OR if i < niveau(a.id) else Color(0.0, 0.0, 0.0, 0.55)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crans.add_child(c)
	t.add_child(crans)
	var cout := Interface.texte("MAX" if p < 0 else str(p), 26, Color(0.6, 0.9, 0.5) if p < 0 or Partie.pieces >= p else Color(0.75, 0.4, 0.32))
	cout.custom_minimum_size.x = 62
	cout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(cout)
	return b
