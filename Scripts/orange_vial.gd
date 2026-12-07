extends CharacterBody2D

@onready var player : CharacterBody2D = $"../../Player"
@onready var item_woosh_sound : AudioStreamPlayer = $ItemWooshSound

@export var turn_speed : float = 0.1

var launch : bool = false
var launched : bool = false

func _ready() -> void:
	velocity = Vector2.UP * 300

func _process(_delta):
	if launched:
		rotate(turn_speed)

func _physics_process(delta: float) -> void:
	if launch && ! launched:
		velocity = Vector2.UP * 300
		launched = true
	elif launched:
		if !item_woosh_sound.playing:
			item_woosh_sound.play()
		if player.global_position.y > global_position.y:
			if velocity.y > 200:
				global_position.x = move_toward(global_position.x, player.global_position.x, delta*100)
			elif velocity.y > -100:
				global_position.x = move_toward(global_position.x, player.global_position.x, delta*50)
			velocity.y += 200 * delta
		else:
			var direction = global_position.direction_to(player.global_position)
			global_position += direction * 700 * delta
		move_and_slide()
	
