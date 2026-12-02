#extends CharacterBody2D
#
#@export var turn_speed : float = 0.1
#@export var braking : float = 10
#
#const State = Enums.State
#
#var current_state : State = State.Enemy
#
#func _process(_delta):
	#if current_state == State.Moving:
		#rotation = Vector2.RIGHT.angle_to(velocity)
	#elif current_state == State.Anchoring:
		#global_rotation = 0
	#elif current_state == State.Holding:
		#look_at(get_global_mouse_position())
#
#func _physics_process(delta: float) -> void:
	#if current_state == State.None:
		#if not is_on_floor():
			## Add the gravity.
			#velocity.y += 980 * delta
			#rotate(turn_speed)
		#else:
			## On floor, set flat and apply friction
			##if (global_rotation != 0):
				##global_rotation = 0
			#if (velocity.x != 0):
				#velocity.x = lerp(velocity.x, 0.0, braking * delta)
	#
	#velocity = velocity.limit_length(500)
	#
	#move_and_slide()
	#
#
#func set_state(state: State):
	#current_state = state

extends CharacterBody2D

@onready var detection_area : Area2D = $DetectionArea

@export var turn_speed : float = 0.1
@export var braking : float = 10.0
@export var tip_speed : float = 10.0

const State = Enums.State

var current_state : State = State.Enemy
var floored : bool = false


func _process(_delta: float) -> void:
	if current_state == State.Moving:
		rotation = Vector2.RIGHT.angle_to(velocity)
	#elif current_state == State.Anchoring:
		#var target_angle := 0.0
		#if abs(rotation) > PI / 2.0:
			#target_angle = PI if rotation >= 0.0 else -PI
		#rotation = target_angle
	elif current_state == State.Holding:
		look_at(get_global_mouse_position())


func _physics_process(delta: float) -> void:
	if current_state == State.None:
		if not is_on_floor() && !floored:
			# Add gravity and spin in the air
			velocity.y += 980.0 * delta
			if velocity.x < 0:
				rotate(-turn_speed)
			elif velocity.x > 0:
				rotate(turn_speed)
		else:
			floored = true
			velocity.y += 980.0 * delta
			#rotation = wrapf(rotation, -PI, PI)
			# Target 0.0 if facing right half, or +-PI (180 deg) if facing left half
			var target_angle := 0.0
			if abs(rotation) > PI / 2.0:
				target_angle = PI if rotation >= 0.0 else -PI
			## Tip onto whichever side the capsule is currently leaning toward
			#var normalized_rot := wrapf(rotation, -PI, PI)
			#var target_angle := PI if normalized_rot >= 0.0 else -PI
			rotation = rotate_toward(rotation, target_angle, tip_speed * delta)
			# Apply floor friction
			if velocity.x != 0.0:
				velocity.x = lerp(velocity.x, 0.0, braking * delta)
	
	velocity = velocity.limit_length(500.0)
	move_and_slide()

func set_state(state: State) -> void:
	floored = false
	current_state = state
