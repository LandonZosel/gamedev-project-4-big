extends CharacterBody2D

@export var turn_speed : float = 0.1
@export var braking : float = 10

@onready var hitbox : CollisionShape2D = $Hitbox

const State = Enums.State
const Alignment = Enums.Alignment

var current_state : State = State.None
var current_alignment : Alignment = Alignment.None

func _process(_delta):
	if current_state == State.Moving:
		rotate(turn_speed)
	elif current_state == State.Anchoring:
		global_rotation = 0
	elif current_state == State.Holding:
		look_at(get_global_mouse_position())
	

func _physics_process(delta: float) -> void:
	if current_state == State.None:
		if not is_on_floor():
			# Add the gravity.
			velocity.y += 980 * delta
			rotate(turn_speed * delta)
		else:
			# On floor, set flat and apply friction
			if (global_rotation != 0):
				global_rotation = 0
			if (velocity.x != 0):
				velocity.x = lerp(velocity.x, 0.0, braking * delta)
	
	velocity = velocity.limit_length(500)
	
	move_and_slide()
	

func set_state(state: State, alignment: Alignment):
	current_state = state
	current_alignment = alignment
