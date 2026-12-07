extends CharacterBody2D

@onready var detection_area : Area2D = $DetectionArea
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var launch_sound : AudioStreamPlayer = $LaunchSound
@onready var anchor_sound : AudioStreamPlayer = $AnchorSound

@export var turn_speed : float = 4
@export var braking : float = 10.0
@export var tip_speed : float = 10.0

const State = Enums.State
const Alignment = Enums.Alignment

var current_state : State = State.Enemy
var current_alignment : Alignment = Alignment.Enemy
var floored : bool = false
var current_hand : Node2D = null
var deadly : bool = true
var was_colliding : bool = false
var anchor_sound_played : bool = false

func _process(_delta: float) -> void:
	if current_state == State.Moving:
		rotation = Vector2.RIGHT.angle_to(velocity)
	elif current_state == State.Holding:
		if current_hand && current_alignment == Alignment.Enemy && deadly:
			print("Sword held by enemy")
			rotation = current_hand.rotation + deg_to_rad(45)
		else:
			look_at(get_global_mouse_position())


func _physics_process(delta: float) -> void:
	if current_state != State.Holding && current_state != State.None:
		if deadly && current_alignment == Alignment.Player:
			deadly = false
			#detection_area.remove_from_group("CanDamage")
			#detection_area.add_to_group("CanDamageEnemy")
		elif !deadly && current_alignment == Alignment.Enemy:
			deadly = true
			#detection_area.remove_from_group("CanDamageEnemy")
			#detection_area.add_to_group("CanDamage")
	
	if current_state == State.None:
		if not is_on_floor() && !floored:
			# Add gravity and spin in the air
			velocity.y += 980.0 * delta
			if velocity.x < 0:
				rotate(-turn_speed * delta)
			elif velocity.x > 0:
				rotate(turn_speed * delta)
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
	
	var is_colliding := get_slide_collision_count() > 0
	if is_colliding and not was_colliding:
		#if !no_sound: #!anchor_sound.playing && 
		anchor_sound.play()
	was_colliding = is_colliding
	
	if current_state != State.None && current_state != State.Holding && get_slide_collision_count() > 0:
		if current_state != State.Enemy:
			current_state = State.None
	
	if current_alignment != Alignment.None && current_state != State.Holding && get_slide_collision_count() > 0:
		#detection_area.remove_from_group("CanDamage")
		#detection_area.remove_from_group("CanDamageEnemy")
		if current_state != State.Enemy:
			current_alignment = Alignment.None

func set_state(state: State, alignment: Alignment) -> void:
	floored = false
	if current_state == State.Holding && current_alignment == Alignment.Player && (alignment == Alignment.Enemy || (alignment == Alignment.None && state != State.None)):
		return
	if current_state == State.Holding && current_alignment == Alignment.Enemy && (alignment == Alignment.Player || (alignment == Alignment.None && state != State.None)):
		return
	current_hand = null
	current_state = state
	current_alignment = alignment
	if current_state != State.None:
		if deadly && current_alignment == Alignment.Player:
			deadly = false
			#detection_area.remove_from_group("CanDamage")
			#detection_area.add_to_group("CanDamageEnemy")
		elif !deadly && current_alignment == Alignment.Enemy:
			deadly = true
			#detection_area.remove_from_group("CanDamageEnemy")
			#detection_area.add_to_group("CanDamage")
	else:
		#detection_area.remove_from_group("CanDamage")
		#detection_area.remove_from_group("CanDamageEnemy")
		current_alignment = Alignment.None

func set_hand(hand: Node2D):
	current_hand = hand
