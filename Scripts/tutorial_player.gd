extends CharacterBody2D

@onready var body_sprite : Sprite2D = $Body
@onready var arm : Node2D = $Arm
@onready var hand : Marker2D = $Arm/Hand
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var line_drawer: Node2D = $LineDrawer
@onready var immunity_timer : Timer = $ImmunityTimer
@onready var action_time : Timer = $ActionTime
@onready var pull_wait_time : Timer = $PullWaitTime
@onready var push_wait_time : Timer = $PushWaitTime
@onready var end_wait_time : Timer = $EndWaitTime
@onready var walking_sound : AudioStreamPlayer = $RuningSound
@onready var death_sound : AudioStreamPlayer = $DeathSound
@onready var pull_sound : AudioStreamPlayer = $PullSound
@onready var push_sound : AudioStreamPlayer = $PushSound
@onready var hit_sound : AudioStreamPlayer = $HitSound
@onready var catch_sound : AudioStreamPlayer = $CatchSound
@onready var bullet_sound : AudioStreamPlayer = $CoinSound
@onready var jump_sound : AudioStreamPlayer = $JumpSound
@onready var level_name : CanvasLayer = $"../LevelName"

@onready var mouse : CanvasLayer = $"../Mouse"

@export var move_speed : float = 120
@export var air_move_speed : float = 20
@export var acceleration : float = 50
@export var braking : float = 15
@export var jump_force : float = 300
@export var action_force : float = 1500
@export var shoot_speed : float = 300
@export var gravity : float = 980
@export var facing_left : bool = false

@export var pull_tutorial : bool = false
@export var push_tutorial : bool = false
@export var coin_tutorial : bool = false

const DoppelAction = Enums.DoppelAction
const Action = Enums.Action
const State = Enums.State
const Alignment = Enums.Alignment
const bullet_scene = preload("res://Scenes/Metal/coin.tscn")

var move_input : float
var jump : bool = false
var player : CharacterBody2D = null
var targets : Array[TargetData] = []
var shot_coins : Array[CharacterBody2D] = []
var current_target : Node2D = null
var current_level : Area2D = null
var holding_coin : bool = false
var priority_action : Action
var doppel_action : DoppelAction
var is_dropping : bool = false
var previously_falling : bool = false
var dying : bool = false
var hurting : bool = false
var in_danger : Array[CharacterBody2D] = []
var immune : bool = false
var current_health : int = 3
var _time := 0.0

var turn_speed : float = 4
var start_pulling : bool = false
var pulling : bool = false
var start_pushing : bool = false
var pushing : bool = false
var shooting : bool = false
var aiming : bool = false
var waiting : bool = true
var done_with_room : bool = false
var enemy : CharacterBody2D = null

func _ready() -> void:
	if facing_left:
		body_sprite.flip_h = true
		arm.position.x = -4
		arm.rotation = deg_to_rad(90)
	else:
		body_sprite.flip_h = false
		arm.position.x = 4
	line_drawer.draw.connect(_draw_lines)
	immunity_timer.timeout.connect(_on_immunity_ends)
	action_time.timeout.connect(_start_wait_time)
	pull_wait_time.timeout.connect(_start_pull_time)
	push_wait_time.timeout.connect(_start_push_time)
	end_wait_time.timeout.connect(_end_wait_time)

func _process(delta):
	# flip sprite to face movement direction
	if velocity.x != 0:
		body_sprite.flip_h = velocity.x < 0
		if velocity.x < 0:
			arm.position.x = -4
		else:
			arm.position.x = 4
	
	if current_target:
		if pulling && current_target && priority_action == Action.Pull && !holding_coin:
			arm.look_at(current_target.global_position)
		elif pushing && current_target && priority_action == Action.Push:
			arm.look_at(current_target.global_position)
		else:
			var target_angle = global_position.direction_to(current_target.global_position).angle() + deg_to_rad(315)
			arm.rotation = rotate_toward(arm.rotation, target_angle, 5 * delta)
	elif coin_tutorial && current_level:
		if current_level.name == "Coin":
			arm.rotation = rotate_toward(arm.rotation, deg_to_rad(270), 5 * delta)
		else:
			arm.rotation = rotate_toward(arm.rotation, 0, 5 * delta)
		
	else:
		arm.rotation = rotate_toward(arm.rotation, 0, 5 * delta)
	
	_time += delta * 4
	line_drawer.queue_redraw()
	_manage_animation()
	_handle_sound()

func _physics_process(delta: float) -> void:
	if pull_tutorial:
		if !waiting:
			if targets.is_empty():
				move_input = 1
			elif !current_target:
				var min_x_distance = 999
				for tar in targets:
					var target = tar.target
					var x_diff = target.global_position.x - global_position.x
					if x_diff > 0.0 and x_diff < min_x_distance:
						min_x_distance = x_diff
						current_target = target
				if !current_target:
					move_input = 1
			elif !pulling:
				if global_position.x+10 <= current_target.global_position.x:
					move_input = 1
				elif global_position.x+10 >= current_target.global_position.x:
					move_input = 0
					global_position.x = current_target.global_position.x - 10
					#put timer here
					pull_wait_time.start()
					waiting = true
			else:
				move_input = 0
		else:
			move_input = 0
	elif push_tutorial:
		if !waiting:
			if targets.is_empty():
				move_input = 1
			elif !current_target:
				var min_x_distance = 999
				for tar in targets:
					var target = tar.target
					var x_diff = target.global_position.x - global_position.x
					if x_diff > 0.0 and x_diff < min_x_distance:
						min_x_distance = x_diff
						current_target = target
				if !current_target:
					move_input = 1
			elif !pushing:
				if global_position.x+10 <= current_target.global_position.x:
					move_input = 1
				elif global_position.x+10 >= current_target.global_position.x:
					move_input = 0
					global_position.x = current_target.global_position.x - 10
					#put timer here
					push_wait_time.start()
					waiting = true
					jump_sound.play()
					velocity.y = -jump_force
			else:
				move_input = 0
		else:
			move_input = 0
	elif coin_tutorial:
		if !waiting:
			# first walk towards center of room
			if !current_level:
				move_input = 1
			elif global_position.x < current_level.global_position.x:
				move_input = 1
			elif !done_with_room:
				# do action based on room
				if current_level.name == "Coin":
					_shoot_bullet()
					_start_push_time()
					done_with_room = true
				elif current_level.name == "Push":
					_shoot_bullet()
					jump_sound.play()
					velocity.y = -jump_force
					push_wait_time.start()
					done_with_room = true
			else:
				move_input = 1
		else:
			move_input = 0
	
	# set priority
	if pulling && !start_pulling:
		start_pulling = true
		mouse.set_left_click(true)
		priority_action = Action.Pull
		if current_target is CharacterBody2D:
			current_target.set_state(State.Moving, Alignment.Enemy)
	if pushing && !start_pushing:
		start_pushing = true
		mouse.set_right_click(true)
		priority_action = Action.Push
		if current_target is CharacterBody2D:
			if holding_coin:
				holding_coin = false
				current_target.hitbox.set_deferred("disabled", false)
				_launch_bullet_from_hold(current_target)
			current_target.set_state(State.Moving, Alignment.Enemy)
		else:
			holding_coin = false
	
	var moving_self = false
	var allow_movement = false
	var anchoring = false
	
	#handle pull, push, and regular movement
	if pulling && current_target && priority_action == Action.Pull:
		if !pull_sound.playing:
			pull_sound.play()
		if push_sound.playing:
			push_sound.stop()
		# handle pull
		var distance = hand.global_position.distance_to(current_target.global_position)
		if holding_coin && current_target && current_target is CharacterBody2D:
			allow_movement = true
			current_target.velocity = Vector2.ZERO
			current_target.global_position = hand.global_position
		elif distance < 5 && current_target is CharacterBody2D:
			allow_movement = true
			holding_coin = true
			catch_sound.play()
			current_target.hitbox.set_deferred("disabled", true)
			current_target.set_state(State.Holding, Alignment.Enemy)
			current_target.set_hand(hand)
			current_target.velocity = Vector2.ZERO
			current_target.global_position = hand.global_position
			
		elif distance < 500:
			distance -= 100
			var distance_mult = 1 - (distance / 400)
			var direction = global_position.direction_to(current_target.global_position)
			if current_target is CharacterBody2D:
				moving_self = _colliding_with_wall(current_target.velocity - (direction * action_force * distance_mult * delta), delta, current_target)
				if moving_self:
					current_target.set_state(State.Anchoring, Alignment.Enemy)
					anchoring = true
					current_target.velocity = Vector2.ZERO
					velocity += direction * action_force * distance_mult * delta
				else:
					current_target.set_state(State.Moving, Alignment.Enemy)
					allow_movement = true
					current_target.velocity -= direction * action_force * distance_mult * delta
			else:
				moving_self = true
				velocity += direction * action_force * distance_mult * delta
	elif pushing && current_target && priority_action == Action.Push:
		if pull_sound.playing:
			pull_sound.stop()
		if !push_sound.playing:
			push_sound.play()
		# handle push
		var distance = hand.global_position.distance_to(current_target.global_position)
		if distance < 500:
			distance -= 100
			var distance_mult = 1 - (distance / 400)
			var direction = global_position.direction_to(current_target.global_position)
			if current_target is CharacterBody2D:
				moving_self = _colliding_with_wall(current_target.velocity + (direction * action_force * distance_mult * delta), delta, current_target)
				if moving_self:
					current_target.set_state(State.Anchoring, Alignment.Enemy)
					anchoring = true
					current_target.velocity = Vector2.ZERO
					velocity -= direction * action_force * distance_mult * delta
				else:
					current_target.set_state(State.Moving, Alignment.Enemy)
					allow_movement = true
					current_target.velocity += direction * action_force * distance_mult * delta
			else:
				moving_self = true
				velocity -= direction * action_force * distance_mult * delta
	else:
		if pull_sound.playing:
			pull_sound.stop()
		if push_sound.playing:
			push_sound.stop()
		allow_movement = true
	
	# handle shoot bullet
	if shooting:
		_shoot_bullet();
	
	if allow_movement:
		if jump and is_on_floor():
			jump = false
			jump_sound.play()
			velocity.y = -jump_force
		
		# handle movement
		if is_on_floor():
			if move_input != 0:
				velocity.x = lerp(velocity.x, move_input * move_speed, acceleration * delta)
			else:
				velocity.x = lerp(velocity.x, 0.0, braking * delta)
			
		elif ((velocity.x > move_input * move_speed && move_input == -1) || (velocity.x < move_input * move_speed && move_input == 1)):
			velocity.x += move_input * move_speed * 0.1
	
	if is_on_floor() && anchoring:
		velocity.x = lerp(velocity.x, 0.0, braking * delta)
	
	velocity = velocity.limit_length(500)
	
	# handle gravity
	if not is_on_floor() && ((!pulling || priority_action != Action.Pull) || !current_target || !moving_self) && ((!pushing || priority_action != Action.Push) || !current_target || !moving_self):
		velocity.y += 980 * delta
	
	move_and_collide(Vector2.ZERO)
	move_and_slide()

func _start_pull_time():
	waiting = false
	start_pulling = false
	mouse.set_left_click(false)
	pulling = true
	action_time.start()

func _start_push_time():
	waiting = false
	start_pushing = false
	mouse.set_right_click(false)
	pushing = true
	action_time.start()

func _end_aim_time():
	aiming = false
	pulling = false
	start_pulling = false
	_start_push_time()

func _start_wait_time():
	if pulling:
		if current_target is CharacterBody2D:
			if holding_coin:
				holding_coin = false
				current_target.hitbox.set_deferred("disabled", false)
				_launch_bullet_from_spawn(current_target)
			current_target.set_state(State.None, Alignment.Enemy)
		else:
			holding_coin = false
	if pushing:
		if current_target is CharacterBody2D:
			if !holding_coin:
				current_target.set_state(State.None, Alignment.Enemy)
	pulling = false
	start_pulling = false
	pushing = false
	start_pushing = false
	mouse.set_left_click(false)
	current_target = null
	waiting = true
	end_wait_time.start()

func _end_wait_time():
	waiting = false

func _manage_animation():
	if dying:
		anim_player.play("idle")
	elif hurting:
		anim_player.play("hurt")
	elif !is_on_floor():
		if velocity.y < 0:
			anim_player.play("jump")
		else:
			anim_player.play("fall")
	else:
		if move_input != 0:
			anim_player.play("run")
		else:
			anim_player.play("idle")

func _handle_sound():
	if is_on_floor() && velocity.x != 0:
		if !walking_sound.playing:
			walking_sound.play()
	else:
		if walking_sound.playing:
			walking_sound.stop()

func _draw_lines() -> void:
	if !dying:
		for tar in targets:
			var target = tar.target
			var start := line_drawer.to_local(global_position)
			var end := line_drawer.to_local(target.global_position)
			var distance = global_position.distance_to(target.global_position)
			var color
			if target == current_target:
				var transparency : float = 1 - ((distance-(tar.radius-20))/20)
				transparency = clampf(transparency, 0.2, 0.5)
				color = Color(1, 1, 1, transparency) #0.5
				if pulling && priority_action == Action.Pull:
					color = Color(0, 0, 1, transparency)
					line_drawer.draw_line(start, end, color, 1.5)
					continue
				elif pushing && priority_action == Action.Push:
					color = Color(1, 0.5, 0, transparency)
					line_drawer.draw_line(start, end, color, 1.5)
					continue
			else:
				var transparency : float = 1 - (distance/tar.radius)
				transparency = clampf(transparency, 0, 0.1)
				color = Color(1, 1, 1, transparency) #0.1
				
			var points := PackedVector2Array()
			var delta_vec := end - start
			var normal := Vector2(-delta_vec.y, delta_vec.x).normalized()
			
			for i in range(80 + 1):
				var t := float(i) / float(80)
				var base_pt := start.lerp(end, t)
				var taper := sin(t * PI)
				var offset := sin(t * TAU * 3 - _time) * 2 * taper
				points.append(base_pt + normal * offset)
			
			line_drawer.draw_polyline(points, color, 1.5, true)

func handle_drop():
	is_dropping = true
	set_collision_mask_value(4, false)
	await get_tree().create_timer(0.15).timeout
	set_collision_mask_value(4, true)
	is_dropping = false

func _get_best_target():
	var best_target = null
	var best_alignment = -1
	var up = Vector2.UP
	for tar in targets:
		var target = tar.target
		var target_dir_from_player = (target.global_position - global_position).normalized()
		var alignment = up.dot(target_dir_from_player)
		if best_target == null || alignment > best_alignment:
			best_target = target
			best_alignment = alignment
	return best_target

func _colliding_with_wall(test_velocity: Vector2, delta: float, target: CharacterBody2D) -> bool:
	if test_velocity.is_zero_approx():
		return false
	
	var motion := test_velocity * delta
	var min_distance := target.safe_margin + 0.5
	
	if motion.length() < min_distance:
		motion = test_velocity.normalized() * min_distance
	
	return target.move_and_collide(motion, true) != null

func _shoot_bullet():
	# spawn bullet
	var bullet = bullet_scene.instantiate()
	bullet.global_position = hand.global_position
	_launch_bullet_from_spawn(bullet)
	current_target = bullet
	bullet_sound.play()
	shot_coins.append(bullet)
	get_parent().add_child(bullet)

func _launch_bullet_from_spawn(coin: CharacterBody2D):
	var hand_dir_from_player = (hand.global_position - coin.global_position).normalized()
	if "launch_sound" in coin && coin.launch_sound:
		coin.launch_sound.play()
	coin.velocity = hand_dir_from_player * shoot_speed

func _launch_bullet_from_hold(coin: CharacterBody2D):
	coin.global_position = global_position
	var hand_dir_from_player = (hand.global_position - coin.global_position).normalized()
	if "launch_sound" in coin && coin.launch_sound:
		coin.launch_sound.play()
	coin.velocity = hand_dir_from_player * shoot_speed

func start_hurt_player():
	#health -= 1
	current_health -= 1
	
	hit_sound.play()
	
	#play animation
	hurting = true

func end_hurt_player():
	#check health to see if player should die
	hurting = false
	if current_health <= 0:
		immune = false
		in_danger = []
		start_kill_player()
		return
	else:
		immunity_timer.start()

func _on_immunity_ends() -> void:
	immune = false

func start_kill_player():
	#stop player movement, diable input, play death animation of player
	velocity = Vector2.ZERO
	dying = true
	death_sound.play()
	holding_coin = false
	if current_target && current_target is CharacterBody2D:
		current_target.hitbox.set_deferred("disabled", false)
		current_target.set_state(State.None, Alignment.None)
	
	#play animation
	aiming = false
	action_time.stop()
	dying = true

func clear_coins():
	for coin in shot_coins:
		if (current_target == coin):
			holding_coin = false
		coin.queue_free()
	shot_coins = []

func _on_detection_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Level"):
		clear_coins()
		done_with_room = false
		if current_level != area:
			area.update_camera_limits()
			if current_level:
				current_level.set_level_targets_active(false)
			current_level = area
			level_name.update_level_name(area.level_name)
			area.set_level_targets_active(true)
		return
	elif area.is_in_group("Metal"):
		var radius = area.get_node("Area").shape.radius
		var parent = area.get_parent()
		var target
		if (parent is CharacterBody2D):
			if parent.scale.x != 1:
				radius *= parent.scale.x
			target = TargetData.new(parent, radius)
		else:
			target = TargetData.new(area, radius)
		targets.append(target)
	elif area.is_in_group("CanDamageEnemy"):
		var parent = area.get_parent()
		if parent.velocity.length() > 300 && parent.current_alignment == Alignment.Player:
			start_hurt_player()
		elif parent:
			in_danger.append(parent)
	elif area.is_in_group("EndZone"):
		global_position.x = -50

func _on_detection_hitbox_area_exited(area: Area2D) -> void:
	if area.is_in_group("Metal"):
		var parent = area.get_parent()
		if (parent is CharacterBody2D):
			targets = targets.filter(func(t: TargetData) -> bool:
				return is_instance_valid(t.target) and t.target != parent
			)
			if current_target == parent:
				if current_target.current_alignment == Alignment.Enemy:
					current_target.set_state(State.None, Alignment.None)
				current_target = null
		else:
			targets = targets.filter(func(t: TargetData) -> bool:
				return is_instance_valid(t.target) and t.target != area
			)
			if current_target == area:
				current_target = null
	elif area.is_in_group("CanDamageEnemy"):
		var parent = area.get_parent()
		if parent:
			in_danger.erase(parent)
