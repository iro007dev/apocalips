class_name Interface
## Petites fabriques communes au menu et au HUD.

const OR := Color(0.91, 0.7, 0.27)
const CREME := Color(1.0, 0.95, 0.85)


static func bouton(texte: String, action: Callable, largeur := 320.0) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(largeur, 64)
	b.pressed.connect(func():
		Sons.jouer("clic", 0.0)
		action.call())
	return b


static func texte(contenu: String, taille := 24, couleur := CREME) -> Label:
	var l := Label.new()
	l.text = contenu
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if couleur != CREME:
		l.add_theme_font_override("font", load("res://jeu/interface/BlackOpsOne-Regular.ttf"))
	return l


static func image(texture: Texture2D, taille: float, nette := false) -> TextureRect:
	var i := TextureRect.new()
	i.texture = texture
	i.custom_minimum_size = Vector2(taille, taille)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if nette else CanvasItem.TEXTURE_FILTER_LINEAR
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


static func reglage(nom: String, valeur: float, change: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var l := texte(nom, 24)
	l.custom_minimum_size.x = 120
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(l)
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = valeur
	s.custom_minimum_size = Vector2(280, 56)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float):
		change.call(v)
		Sons.appliquer_volumes())
	s.drag_ended.connect(func(_c):
		Sons.jouer("piece", 0.0)
		Partie.sauvegarder())
	h.add_child(s)
	return h


static func reglages_sons() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_child(reglage("Musique", Partie.volume_musique, func(x): Partie.volume_musique = x))
	v.add_child(reglage("Effets", Partie.volume_effets, func(x): Partie.volume_effets = x))
	return v


## Marges pour éviter l'encoche et les coins arrondis des téléphones.
static func marges_sures(vue: Viewport) -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2(48, 20) if Partie.mobile() else Vector2(20, 20)
	var sur := DisplayServer.get_display_safe_area()
	var fenetre := DisplayServer.window_get_size()
	var k := vue.get_visible_rect().size.x / maxf(fenetre.x, 1.0)
	return Vector2(maxf(sur.position.x, fenetre.x - sur.end.x) * k + 24.0, 20.0)
