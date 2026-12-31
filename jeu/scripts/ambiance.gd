extends CanvasLayer
## Par-dessus le jeu : brume qui dérive, cendres ou spores, pluie ou neige, éclairs, coins assombris.

const BRUME := preload("res://jeu/images/apo/brume.png")
const VIGNETTE := preload("res://jeu/images/apo/vignette.png")

@export var couleur_brume := Color(0.95, 0.6, 0.35, 0.16)
@export var couleur_cendres := Color(1.0, 0.75, 0.5, 0.75)
@export var braises := true
## "auto" : pluie et orage la nuit, rien ailleurs. Sinon "aucune", "pluie", "neige" ou "cendres"
## (tempête de cendres : le vent se lève par vagues et cache presque tout).
@export_enum("auto", "aucune", "pluie", "neige", "cendres") var meteo := "auto"
var _t := 0.0
var _dessin: Control
var _cendres: CPUParticles2D
var _orage := randf_range(5.0, 11.0)
var _eclair := 0.0
var tempete := 0.0  ## 0 à 1 : force de la tempête de cendres
var _gouttes: Array[Vector3] = []  ## x, y (0 à 1) et profondeur


func _ready() -> void:
	layer = 5
	if meteo == "auto":
		meteo = "aucune" if braises else "pluie"
	var leger: bool = Partie.effets_reduits
	_dessin = Control.new()
	_dessin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dessin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_dessin.draw.connect(_dessiner)
	add_child(_dessin)
	if meteo != "aucune":
		for i in (45 if leger else 130):
			_gouttes.append(Vector3(randf(), randf(), randf_range(0.45, 1.0)))
	_cendres = CPUParticles2D.new()
	_cendres.amount = 20 if leger else 46
	_cendres.lifetime = 7.0
	_cendres.preprocess = 7.0
	_cendres.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_cendres.direction = Vector2(-1, 0.15 if braises else -0.4)
	_cendres.spread = 25.0
	_cendres.gravity = Vector2(0, -6 if braises else 5)
	_cendres.initial_velocity_min = 30.0
	_cendres.initial_velocity_max = 95.0
	_cendres.scale_amount_min = 1.5
	_cendres.scale_amount_max = 4.0
	_cendres.color = couleur_cendres
	var fondu := Gradient.new()
	fondu.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	fondu.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_cendres.color_ramp = fondu
	_cendres.emitting = meteo != "neige"
	add_child(_cendres)
	get_viewport().size_changed.connect(_placer)
	_placer()


func _placer() -> void:
	var t := get_viewport().get_visible_rect().size
	_cendres.position = t * Vector2(0.65, 0.5)
	_cendres.emission_rect_extents = t * Vector2(0.65, 0.55)


func _process(delta: float) -> void:
	_t += delta
	_eclair = move_toward(_eclair, 0.0, 1.6 * delta)
	if meteo == "pluie" and not Partie.effets_reduits:
		_orage -= delta
		if _orage <= 0.0:
			_orage = randf_range(9.0, 20.0)
			_eclair = 0.42
			get_tree().create_timer(randf_range(0.3, 1.2)).timeout.connect(Sons.jouer.bind("tonnerre", 0.15))
	if meteo == "cendres":  # le vent se lève 6 secondes, toutes les 20 secondes environ
		var phase := fposmod(_t, 21.0)
		var voulu := smoothstep(12.0, 14.5, phase) * (1.0 - smoothstep(19.0, 21.0, phase))
		if voulu > 0.02 and tempete <= 0.02:
			Sons.jouer("esquive", 0.05, -4.0, 0.35)
		tempete = voulu
	_dessin.queue_redraw()


func _dessiner() -> void:
	var t := _dessin.size
	var cam := get_viewport().get_camera_2d()
	var vue := cam.get_screen_center_position() if cam else Vector2.ZERO
	for k in 2:
		var h := t.y * (0.42 if k == 0 else 0.3)
		var l := h * 5.0
		var c := couleur_brume
		c.a *= 1.0 if k == 0 else 0.7
		var x := -fposmod(vue.x * (0.9 + k * 0.5) + _t * (14.0 + k * 22.0), l)
		while x < t.x:
			_dessin.draw_texture_rect(BRUME, Rect2(x, t.y - h * (1.0 - 0.18 * k), l, h), false, c)
			x += l
	if meteo == "pluie":
		_pleuvoir(t, vue)
	elif meteo == "neige":
		_neiger(t, vue)
	elif meteo == "cendres":
		_souffler(t, vue)
	if _eclair > 0.0:
		_dessin.draw_rect(Rect2(Vector2.ZERO, t), Color(0.75, 0.95, 0.9, _eclair * (0.6 + 0.4 * sin(_t * 45.0))))
	_dessin.draw_texture_rect(VIGNETTE, Rect2(Vector2.ZERO, t), false)


func _pleuvoir(t: Vector2, vue: Vector2) -> void:
	var traits := PackedVector2Array()
	for g in _gouttes:
		var x := fposmod(g.x * t.x * 1.2 - _t * 230.0 * g.z - vue.x * g.z, t.x * 1.2) - t.x * 0.1
		var y := fposmod(g.y * t.y + _t * 1050.0 * g.z - vue.y * g.z, t.y + 60.0) - 30.0
		traits.append(Vector2(x, y))
		traits.append(Vector2(x - 6.0 * g.z, y + 27.0 * g.z))
	_dessin.draw_multiline(traits, Color(0.65, 0.9, 0.85, 0.24), 1.5)


## Cendres : traits qui filent, voile qui s'épaissit. Un cercle reste lisible autour du joueur.
func _souffler(t: Vector2, vue: Vector2) -> void:
	var fort := tempete * (0.6 if Partie.effets_reduits else 1.0)
	for i in _gouttes.size():
		var g := _gouttes[i]
		if i > _gouttes.size() * (0.35 + 0.65 * fort):
			break
		var vit := (190.0 + 900.0 * fort) * g.z
		var x := fposmod(g.x * t.x * 1.2 - _t * vit - vue.x * g.z, t.x * 1.2) - t.x * 0.1
		var y := fposmod(g.y * t.y + _t * 40.0 * g.z + sin(_t * 1.7 + i) * 10.0 - vue.y * g.z, t.y + 20.0) - 10.0
		_dessin.draw_line(Vector2(x, y), Vector2(x + 3.0 + 34.0 * fort * g.z, y - 3.0 * fort), Color(0.86, 0.79, 0.7, 0.25 + 0.4 * g.z), 1.0 + 2.0 * g.z)
	if fort > 0.01:
		_dessin.draw_rect(Rect2(Vector2.ZERO, t), Color(0.55, 0.46, 0.38, 0.42 * fort))
		for k in 3:
			var h := t.y * (0.7 + 0.2 * k)
			var l := h * 3.0
			var x := -fposmod(vue.x * 0.8 + _t * (420.0 + 190.0 * k), l)
			while x < t.x:
				_dessin.draw_texture_rect(BRUME, Rect2(x, t.y * 0.1 * k - 40.0, l, h), false, Color(0.72, 0.62, 0.52, 0.55 * fort))
				x += l


func _neiger(t: Vector2, vue: Vector2) -> void:
	var rafale := 60.0 + 45.0 * sin(_t * 0.35)
	for i in _gouttes.size():
		var g := _gouttes[i]
		var x := fposmod(g.x * t.x * 1.1 - _t * rafale * 0.2 - _t * 70.0 * g.z - vue.x * g.z + sin(_t * 1.3 + i) * 14.0, t.x * 1.1) - t.x * 0.05
		var y := fposmod(g.y * t.y + _t * 95.0 * g.z - vue.y * g.z, t.y + 20.0) - 10.0
		var c := 1.5 + 3.5 * g.z * g.z
		_dessin.draw_rect(Rect2(x, y, c, c), Color(0.93, 0.97, 1.0, 0.3 + 0.5 * g.z))
