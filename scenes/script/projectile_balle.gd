extends Area2D
## Projectile 2D polyvalent (balle, sniper, roquette, flamme) prêt pour Godot 4.

@export var vitesse: float = 750.0
@export var degats: int = 1
@export var duree_vie: float = 2.5
@export var type_projectile: StringName = &"standard"
@export var scene_impact: PackedScene

var direction: Vector2 = Vector2.RIGHT
var _temps_restant: float = 0.0

@onready var sprite_anime: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_temps_restant = duree_vie
	rotation = direction.angle()
	if sprite_anime and sprite_anime.sprite_frames and sprite_anime.sprite_frames.has_animation(type_projectile):
		sprite_anime.play(type_projectile)
	body_entered.connect(_on_collision)
	area_entered.connect(_on_collision)


func _physics_process(delta: float) -> void:
	position += direction * vitesse * delta
	_temps_restant -= delta
	if _temps_restant <= 0.0:
		queue_free()


func _on_collision(cible: Node) -> void:
	if cible.has_method("prendre_degats"):
		cible.prendre_degats(degats)
	if scene_impact:
		var fx := scene_impact.instantiate()
		fx.global_position = global_position
		get_tree().current_scene.add_child(fx)
	queue_free()
