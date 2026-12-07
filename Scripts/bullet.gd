extends CharacterBody2D

@onready var lifetime_timer : Timer = $LifetimeTimer
@onready var detection_area : Area2D = $ButtonDetectionArea
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var anchor_sound : AudioStreamPlayer = $AnchorSound
@onready var launch_sound : AudioStreamPlayer = $LaunchSound

@export var turn_speed : float = 20
@export var braking : float = 10

const State = Enums.State
const Alignment = Enums.Alignment

var timer_started : bool = false
var deadly : bool = true
var current_state : State = State.Moving
var current_alignment : Alignment = Alignment.Enemy
var current_hand : Node2D = null
var was_colliding : bool = false

func _ready():
	lifetime_timer.timeout.connect(fade_and_destroy)

func _process(_delta):
	if current_state == State.Moving:
		rotation = Vector2.RIGHT.angle_to(velocity)
	elif current_state == State.Anchoring:
		if global_rotation != 0:
			if !anchor_sound.playing:
				anchor_sound.play()
			global_rotation = 0
	elif current_state == State.Holding:
		if current_hand && current_alignment == Alignment.Enemy && deadly:
			global_rotation = current_hand.global_rotation + deg_to_rad(45)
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
		if !timer_started:
			timer_started = true
			lifetime_timer.start()
		
		if not is_on_floor():
			# Add the gravity.
			velocity.y += 980 * delta
			rotate(turn_speed * delta)
		else:
			# On floor, set flat and apply friction
			if (global_rotation != 0):
				if !anchor_sound.playing:
					anchor_sound.play()
				global_rotation = 0
			if (velocity.x != 0):
				velocity.x = lerp(velocity.x, 0.0, braking * delta)
	else:
		if timer_started:
			timer_started = false
			lifetime_timer.stop()
	
	velocity = velocity.limit_length(500)
	
	move_and_slide()
	
	var is_colliding := get_slide_collision_count() > 0
	if is_colliding and not was_colliding:
		#if !anchor_sound.playing:
		anchor_sound.play()
	was_colliding = is_colliding
	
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

func fade_and_destroy():
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)
