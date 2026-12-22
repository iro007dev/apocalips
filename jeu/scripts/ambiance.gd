extends CanvasLayer
## Par-dessus le jeu : brume qui dérive, cendres ou spores, coins assombris.

const BRUME := preload("res://jeu/images/apo/brume.png")
const VIGNETTE := preload("res://jeu/images/apo/vignette.png")

@export var couleur_brume := Color(0.95, 0.6, 0.35, 0.16)
@export var couleur_cendres := Color(1.0, 0.75, 0.5, 0.75)
@export var braises := true
var _t := 0.0
var _dessin: Control
var _cendres: CPUParticles2D


func _ready() -> void:
	layer = 5
	_dessin = Control.new()
	_dessin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dessin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_dessin.draw.connect(_dessiner)
	add_child(_dessin)
	_cendres = CPUParticles2D.new()
	_cendres.amount = 46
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
	add_child(_cendres)
	get_viewport().size_changed.connect(_placer)
	_placer()


func _placer() -> void:
	var t := get_viewport().get_visible_rect().size
	_cendres.position = t * Vector2(0.65, 0.5)
	_cendres.emission_rect_extents = t * Vector2(0.65, 0.55)


func _process(delta: float) -> void:
	_t += delta
	_dessin.queue_redraw()


func _dessiner() -> void:
	var t := _dessin.size
	var cam := get_viewport().get_camera_2d()
	var cx := cam.get_screen_center_position().x if cam else 0.0
	for k in 2:
		var h := t.y * (0.42 if k == 0 else 0.3)
		var l := h * 5.0
		var c := couleur_brume
		c.a *= 1.0 if k == 0 else 0.7
		var x := -fposmod(cx * (0.9 + k * 0.5) + _t * (14.0 + k * 22.0), l)
		while x < t.x:
			_dessin.draw_texture_rect(BRUME, Rect2(x, t.y - h * (1.0 - 0.18 * k), l, h), false, c)
			x += l
	_dessin.draw_texture_rect(VIGNETTE, Rect2(Vector2.ZERO, t), false)
