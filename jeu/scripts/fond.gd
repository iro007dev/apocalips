@tool
extends CanvasLayer
## Ville en ruine en parallaxe (4 plans), adaptée à toutes les tailles d'écran.

@export var images: Array[Texture2D] = []
@export var vitesses := PackedFloat32Array([0.02, 0.07, 0.17, 0.34])
var defilement := 0.0

@onready var _dessin: Control = $Dessin


func _ready() -> void:
	_dessin.draw.connect(_dessiner)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		var cam := get_viewport().get_camera_2d()
		if cam:
			defilement = cam.get_screen_center_position().x
	_dessin.queue_redraw()


func _dessiner() -> void:
	var t := _dessin.size
	for i in images.size():
		var im := images[i]
		if im == null:
			continue
		# Les images se répètent sans raccord visible.
		var l: float = im.get_width() * t.y / im.get_height()
		var x: float = -fposmod(defilement * vitesses[i], l)
		while x < t.x:
			_dessin.draw_texture_rect(im, Rect2(floorf(x), 0, ceilf(l) + 1.0, t.y), false)
			x += l
