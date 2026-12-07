extends CharacterBody2D

@export var facing_left : bool = false

@onready var body_sprite : Sprite2D = $Body
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var gun_node : Node2D = $GunNode
@onready var shoot_cooldown : Timer = $ShootCooldown
@onready var aim_time : Timer = $AimTime
@onready var gun : Node2D = $"GunNode/Gun"
@onready var line_drawer: Node2D = $"GunNode/LineDrawer"
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var death_sound : AudioStreamPlayer = $DeathSound
@onready var door : StaticBody2D = get_node_or_null("../../Door")

const State = Enums.State

var turn_speed : float = 4
var target : CharacterBody2D = null
var aiming : bool = false
var cooldown : bool = false
var dying : bool = false

func _ready():
	if facing_left:
		body_sprite.flip_h = true
		gun_node.position = Vector2(-4, 1)
		gun_node.scale = Vector2(-1, 1)
		gun_node.rotation += deg_to_rad(90)
	else:
		body_sprite.flip_h = false
		gun_node.position = Vector2(4, 1)
		gun_node.scale = Vector2(1, 1)
	
	line_drawer.draw.connect(_draw_aim_lines)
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
		
	
	line_drawer.queue_redraw()
	_manage_animation()

func _physics_process(delta: float) -> void:
	if dying:
		position.y += 1
		rotate(turn_speed*delta)
		if position.y > 1200:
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

func kill_enemy():
	#play animation
	aim_time.stop()
	shoot_cooldown.stop()
	aiming = false
	death_sound.play()
	dying = true
	hitbox.set_deferred("disabled", true)
	#check open door
	if door:
		door.check_open_door()

func _draw_aim_lines() -> void:
	if aiming && target:
		var start = line_drawer.to_local(line_drawer.global_position)
		var end = line_drawer.to_local(target.global_position)
		var color = Color(1.0, 0.0, 0.0, 0.2)
		line_drawer.draw_line(start, end, color, 1.5)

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
				elif area.is_in_group("Sword") && (body.velocity.length() > 100 || body.current_state == State.Holding):
					kill_enemy()
