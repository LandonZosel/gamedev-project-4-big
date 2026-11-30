extends CharacterBody2D

@onready var body_sprite : Sprite2D = $Body
@onready var anim_player : AnimationPlayer = $AnimationPlayer

var target : CharacterBody2D = null

func _process(_delta: float) -> void:
	# flip sprite to face movement direction
	if velocity.x != 0:
		body_sprite.flip_h = velocity.x < 0
	
	_manage_animation()

func _physics_process(delta: float) -> void:
	if target:
		var direction = global_position.direction_to(target.global_position)
		velocity.x = 20 * direction.x
	else:
		velocity.x = 0

	
	# Add the gravity.
	if not is_on_floor():
		velocity.y += 980 * delta
	
	move_and_slide()

func _manage_animation():
	#if dying:
		#anim_player.play("die")
	#if !is_on_floor():
		#if velocity.y < 0:
			#anim_player.play("jump")
		#else:
			#anim_player.play("fall")
	#else:
	if is_on_floor():
		if velocity.x != 0:
			anim_player.play("run")
		else:
			anim_player.play("idle")

func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		target = body

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		target = null
