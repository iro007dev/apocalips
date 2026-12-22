class_name BoiteTexte
extends Control
## Bandes noires de cinéma et texte qui s'écrit tout seul. Une touche accélère, puis passe à la suite.

signal suite

const HAUT := 64.0
const BAS := 138.0
var passe := false  ## vrai si le joueur a tout passé
var _ouverture := 0.0
var _nom: Label
var _texte: Label
var _fleche := false  ## petite flèche : une touche passe à la suite
var _ecrit := 0.0
var _attente := 0.0
var _parle := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nom = Interface.texte("", 22, Interface.OR)
	_texte = Interface.texte("", 25)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [_nom, _texte]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	_fleche = false
	var passer_bouton := Interface.bouton("Passer", passer, 130)
	passer_bouton.custom_minimum_size.y = 46
	passer_bouton.add_theme_font_size_override("font_size", 18)
	passer_bouton.focus_mode = Control.FOCUS_NONE
	passer_bouton.name = "Passer"
	add_child(passer_bouton)
	create_tween().tween_property(self, "_ouverture", 1.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _process(delta: float) -> void:
	var t := size
	var m := Interface.marges_sures(get_viewport()).x
	var l := minf(t.x - 2.0 * m, 980.0)
	_nom.size = Vector2(l, 28)
	_nom.position = Vector2((t.x - l) * 0.5, t.y - BAS * _ouverture + 8.0)
	_texte.size = Vector2(l, 74)
	_texte.position = _nom.position + Vector2(0, 32 if _nom.text else 20)
	$Passer.position = Vector2(t.x - m - 130.0, 8.0 - 60.0 * (1.0 - _ouverture))
	queue_redraw()
	if not _parle:
		return
	var total := _texte.text.length()
	if _texte.visible_characters < total:
		var avant := int(_ecrit)
		_ecrit += delta * 40.0
		_texte.visible_characters = mini(int(_ecrit), total)
		if int(_ecrit) / 3 != avant / 3:
			Sons.jouer("texte", 0.15)
		_attente = 1.7 + total * 0.028
	else:
		_fleche = true
		_attente -= delta
		if _attente <= 0.0:
			_finir()


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, HAUT * _ouverture), Color.BLACK)
	draw_rect(Rect2(0, size.y - BAS * _ouverture, size.x, BAS * _ouverture + 1.0), Color.BLACK)
	if _fleche:
		var p := Vector2(size.x * 0.5 + _texte.size.x * 0.5 - 16.0, size.y - 22.0 + sin(Time.get_ticks_msec() * 0.006) * 3.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -6), p + Vector2(8, -6), p + Vector2(0, 6)]), Interface.OR)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		passer()
	elif (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		avancer()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		passer()


func avancer() -> void:
	if not _parle:
		return
	if _texte.visible_characters < _texte.text.length():
		_texte.visible_characters = _texte.text.length()
		_ecrit = _texte.text.length()
	else:
		_finir()


func passer() -> void:
	passe = true
	_finir()


func _finir() -> void:
	_parle = false
	_fleche = false
	suite.emit()


## Dit les répliques une par une ; rend la main quand tout est dit (ou passé).
func dire(textes: Array) -> void:
	for t in textes:
		if passe:
			break
		_nom.text = t[0]
		_nom.add_theme_color_override("font_color", Histoire.COULEURS.get(t[0], Interface.OR))
		_texte.text = t[1]
		_texte.visible_characters = 0
		_ecrit = 0.0
		_parle = true
		await suite
	_nom.text = ""
	_texte.text = ""


func fermer() -> void:
	var a := create_tween()
	a.tween_property(self, "_ouverture", 0.0, 0.3)
	await a.finished
	queue_free()
