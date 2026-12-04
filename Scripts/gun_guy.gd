extends CharacterBody2D

@export var turn_speed : float = 0.1

@onready var body_sprite : Sprite2D = $Body
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var gun_node : Node2D = $GunNode
@onready var shoot_cooldown : Timer = $ShootCooldown
@onready var aim_time : Timer = $AimTime
@onready var gun : Node2D = $"GunNode/Gun"
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var door : StaticBody2D = $"../../Door"

const State = Enums.State

var target : CharacterBody2D = null
var aiming : bool = false
var cooldown : bool = false
var dying : bool = false

func _ready():
	aim_time.timeout.connect(_finish_aim)
	shoot_cooldown.timeout.connect(_finish_cooldown)


func _process(_delta: float) -> void:
	# flip sprite to face target direction
	if target && !dying:
		gun_node.look_at(target.global_position)
		
		if target.global_position.x < global_position.x:
			body_sprite.flip_h = true
			gun_node.position = Vector2(-4, 1)
			gun_node.scale = Vector2(-1, 1)
			gun_node.rotation += deg_to_rad(225)
		elif target.global_position.x > global_position.x:
			body_sprite.flip_h = false
			gun_node.position = Vector2(4, 1)
			gun_node.scale = Vector2(1, 1)
			gun_node.rotation += deg_to_rad(315)
		
		
	_manage_animation()

func _physics_process(delta: float) -> void:
	if dying:
		position.y += 1
		rotate(turn_speed)
		if position.y > 300:
			queue_free()
		return
		#if position.y out of screen, queue free
	
	if target:
		if !cooldown && !aiming:
			#start aiming and timer
			aiming = true
			aim_time.start()
	elif aiming:
		#no more target, stop aiming and stop timer
		aiming = false
		aim_time.stop()
	
	# Add the gravity.
	if not is_on_floor():
		velocity.y += 980 * delta
	
	move_and_slide()

func _finish_aim():
	#shoot and cooldown
	gun.shoot_gun(target)
	shoot_cooldown.start()
	cooldown = true
	aiming = false

func _finish_cooldown():
	cooldown = false

func _manage_animation():
	anim_player.play("idle")
	#if dying:
		#anim_player.play("idle")
	#if has_sword:
		#if attacking:
			#anim_player.play("attack")
		#elif is_on_floor():
			#if velocity.x != 0:
				#anim_player.play("run")
			#else:
				#anim_player.play("idle")
	#else:
		#if is_on_floor():
			#if velocity.x != 0:
				#anim_player.play("run_no_sword")
			#else:
				#anim_player.play("idle_no_sword")

func kill_enemy():
	#play animation
	aim_time.stop()
	shoot_cooldown.stop()
	dying = true
	hitbox.set_deferred("disabled", true)
	#check open door
	door.check_open_door()

func _on_player_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		target = body

func _on_player_detection_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		target = null

func _on_damage_detection_area_area_entered(area: Area2D) -> void:
	if area.is_in_group("CanDamageEnemy"):
		if !dying:
			var body = area.get_parent()
			if (body is CharacterBody2D):
				if area.is_in_group("Coin") && body.velocity.length() > 300:
					kill_enemy()
				elif area.is_in_group("Sword") && (body.current_state == State.Moving || body.current_state == State.Holding):
					kill_enemy()
