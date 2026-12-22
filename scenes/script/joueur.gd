extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

@onready var sprite_anime: AnimatedSprite2D = $AnimatedSprite2D


func _physics_process(delta: float) -> void:
	# Gravité
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Saut (Espace / Entrée)
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Déplacement horizontal (Flèches ou A/D)
	var direction := Input.get_axis("ui_left", "ui_right")
	if direction == 0.0:
		direction = Input.get_axis("move_left", "move_right")

	if direction != 0.0:
		velocity.x = direction * SPEED
		if sprite_anime:
			sprite_anime.flip_h = direction < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
