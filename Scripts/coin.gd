extends CharacterBody2D

@export var turn_speed : float = 20
@export var braking : float = 10

@onready var detection_area : Area2D = $ButtonDetectionArea
@onready var hitbox : CollisionShape2D = $Hitbox

const State = Enums.State
const Alignment = Enums.Alignment

var current_state : State = State.None
var current_alignment : Alignment = Alignment.Player
var current_hand : Node2D = null
var deadly : bool = false

func _process(_delta):
	if current_state == State.Moving:
		rotation = Vector2.RIGHT.angle_to(velocity)
	elif current_state == State.Anchoring:
		global_rotation = 0
	elif current_state == State.Holding:
		if current_hand && current_alignment == Alignment.Enemy && deadly:
			global_rotation = current_hand.global_rotation + deg_to_rad(45)
		else:
			look_at(get_global_mouse_position())
	

func _physics_process(delta: float) -> void:
	#if current_state != State.Holding && current_state != State.None:
		#if deadly && current_alignment == Alignment.Player:
			#deadly = false
			#detection_area.remove_from_group("CanDamage")
			#detection_area.add_to_group("CanDamageEnemy")
		#elif !deadly && current_alignment == Alignment.Enemy:
			#deadly = true
			#detection_area.remove_from_group("CanDamageEnemy")
			#detection_area.add_to_group("CanDamage")
	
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
	
	if current_state != State.None && get_slide_collision_count() > 0:
		current_state = State.None
	
	if current_alignment != Alignment.None && get_slide_collision_count() > 0:
		#detection_area.remove_from_group("CanDamage")
		#detection_area.remove_from_group("CanDamageEnemy")
		current_alignment = Alignment.None

func set_state(state: State, alignment: Alignment):
	if current_state == State.Holding && current_alignment == Alignment.Player && (alignment == Alignment.Enemy || (alignment == Alignment.None && state != State.None)):
		return
	if current_state == State.Holding && current_alignment == Alignment.Enemy && (alignment == Alignment.Player || (alignment == Alignment.None && state != State.None)):
		return
	current_hand = null
	current_state = state
	current_alignment = alignment
	if current_state != State.None:
		if current_alignment == Alignment.Player:
			deadly = false
			#detection_area.remove_from_group("CanDamage")
			#detection_area.add_to_group("CanDamageEnemy")
		elif current_alignment == Alignment.Enemy:
			deadly = true
			#detection_area.remove_from_group("CanDamageEnemy")
			#detection_area.add_to_group("CanDamage")
	else:
		#detection_area.remove_from_group("CanDamage")
		#detection_area.remove_from_group("CanDamageEnemy")
		current_alignment = Alignment.None

func set_hand(hand: Node2D):
	current_hand = hand
