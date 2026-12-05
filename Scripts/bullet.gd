extends CharacterBody2D

@onready var lifetime_timer : Timer = $LifetimeTimer
@onready var detection_area : Area2D = $ButtonDetectionArea

@export var turn_speed : float = 20
@export var braking : float = 10

const State = Enums.State

var timer_started : bool = false
var deadly : bool = true
var current_state : State = State.Enemy

func _ready():
	lifetime_timer.timeout.connect(fade_and_destroy)

func _process(_delta):
	if current_state == State.Moving || current_state == State.Enemy:
		rotation = Vector2.RIGHT.angle_to(velocity)
	elif current_state == State.Anchoring:
		global_rotation = 0
	elif current_state == State.Holding:
		look_at(get_global_mouse_position())
	

func _physics_process(delta: float) -> void:
	if deadly && current_state != State.Enemy:
		deadly = false
		detection_area.remove_from_group("CanDamage")
		detection_area.add_to_group("CanDamageEnemy")
	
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
				global_rotation = 0
			if (velocity.x != 0):
				velocity.x = lerp(velocity.x, 0.0, braking * delta)
	else:
		if timer_started:
			timer_started = false
			lifetime_timer.stop()
	
	velocity = velocity.limit_length(500)
	
	move_and_slide()
	
	if current_state == State.Enemy && get_slide_collision_count() > 0:
		current_state = State.None
	

func set_state(state: State):
	current_state = state

func fade_and_destroy():
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)
