class_name Journal
extends Area2D
## Page de journal à ramasser : un par niveau. Placée par niveau.gd (Histoire.PLACES_JOURNAUX), relue au menu.

var numero := 0
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var c := CircleShape2D.new()
	c.radius = 26
	var f := CollisionShape2D.new()
	f.shape = c
	add_child(f)
	var l := Sprite2D.new()
	l.texture = Niveau.LUEUR
	l.material = Niveau.ADDITIF
	l.modulate = Color(1.0, 0.85, 0.5, 0.5)
	l.scale = Vector2.ONE * 0.9
	add_child(l)
	var s := Sprite2D.new()
	s.name = "Image"
	s.texture = preload("res://jeu/images/apo/journal.png")
	s.scale = Vector2.ONE * 1.2
	add_child(s)
	body_entered.connect(_lire)


func _process(delta: float) -> void:
	_t += delta * 2.6
	$Image.position.y = sin(_t) * 4.0
	$Image.rotation = sin(_t * 0.7) * 0.1


func _lire(c: Node2D) -> void:
	if not c is JoueurSoldat or not c.actif or is_queued_for_deletion():
		return
	set_deferred("monitoring", false)
	visible = false
	Partie.journaux[numero] = true
	Partie.sauvegarder()
	Sons.jouer("journal", 0.0)
	await Partie.niveau.lire_journal(numero)
	queue_free()
