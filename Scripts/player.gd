extends CharacterBody2D

@onready var body_sprite : Sprite2D = $Body
@onready var arm : Node2D = $Arm
@onready var hand : Marker2D = $Arm/Hand
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var line_drawer: Node2D = $LineDrawer
@onready var screen : CanvasLayer = $"../ScreenWipe"
@onready var coins_ui : CanvasLayer = $"../CoinsUi"
@onready var coins_ui_label : Label = $"../CoinsUi/HBoxContainer/Label"
@onready var empty_hearts : HBoxContainer = $"../HealthBar/EmptyHearts"
@onready var full_hearts : HBoxContainer = $"../HealthBar/FullHearts"
@onready var level_name : CanvasLayer = $"../LevelName"
@onready var immunity_timer : Timer = $ImmunityTimer
@onready var run_sound : AudioStreamPlayer = $RuningSound
@onready var pull_sound : AudioStreamPlayer = $PullSound
@onready var push_sound : AudioStreamPlayer = $PushSound
@onready var jump_sound : AudioStreamPlayer = $JumpSound
@onready var coin_sound : AudioStreamPlayer = $CoinSound
@onready var catch_sound : AudioStreamPlayer = $CatchSound
@onready var hit_sound : AudioStreamPlayer = $HitSound
@onready var death_sound : AudioStreamPlayer = $DeathSound
@onready var gain_item_sound : AudioStreamPlayer = $GainItemSound
@onready var rain_sound : AudioStreamPlayer = $LightRain

@onready var pull_book : CanvasLayer = $"../PullBook"
@onready var push_book : CanvasLayer = $"../PushBook"
@onready var coin_book : CanvasLayer = $"../CoinBook"

@onready var deaths_label : Label = $"../F-1/DeathCount"
@onready var time_label : Label = $"../F-1/Time"

@export var move_speed : float = 160
@export var air_move_speed : float = 20
@export var acceleration : float = 50
@export var braking : float = 15
@export var jump_force : float = 300
@export var action_force : float = 1500
@export var shoot_speed : float = 300
@export var gravity : float = 980

const Action = Enums.Action
const State = Enums.State
const Alignment = Enums.Alignment
const coin_scene = preload("res://Scenes/Metal/coin.tscn")
const full_heart_scene = preload("res://Scenes/UI/heart.tscn")
const empty_heart_scene = preload("res://Scenes/UI/empty_heart.tscn")

var move_input : float
var targets : Array[TargetData] = []
var shot_coins : Array[CharacterBody2D] = []
var max_coins : int = 10
var current_target : Node2D = null
var current_level : Area2D = null
var holding_coin : bool = false
var priority_action : Action
var jump_started : bool = false
var fall_started : bool = false
var land_started : bool = true
var is_dropping : bool = false
var previously_falling : bool = false
var dying : bool = false
var hurting : bool = false
var in_danger : Array[CharacterBody2D] = []
var immune : bool = false
var no_power : bool = false
var max_health : int = 3
var current_health : int = 3
var _time := 0.0
var cant_move : bool = false
var death_count : int = 0
var finished : bool = false
var elapsed_time: float = 0.0

@export var unlocked_pull : bool = false
@export var unlocked_push : bool = false
@export var unlocked_coins : bool = false

func _ready() -> void:
	if unlocked_coins:
		coins_ui.visible = true
	line_drawer.draw.connect(_draw_lines)
	immunity_timer.timeout.connect(_on_immunity_ends)

func _process(delta):
	if !finished:
		elapsed_time += delta
	# flip sprite to face movement direction
	if velocity.x != 0:
		body_sprite.flip_h = velocity.x < 0
		if velocity.x < 0:
			arm.position.x = -4
		else:
			arm.position.x = 4
	
	if Input.is_action_pressed("Pull") && current_target && priority_action == Action.Pull && !holding_coin && unlocked_pull:
		arm.look_at(current_target.global_position)
	elif Input.is_action_pressed("Push") && current_target && priority_action == Action.Push && unlocked_push:
		arm.look_at(current_target.global_position)
	else:
		arm.look_at(get_global_mouse_position())
	arm.rotation += deg_to_rad(315)
	
	if jump_started:
		if velocity.y >= 0:
			jump_started = false
	
	if fall_started:
		if velocity.y < 0:
			fall_started = false
	
	_time += delta * 4
	line_drawer.queue_redraw()
	_manage_animation()
	_handle_sound()

func _physics_process(delta: float) -> void:
	if cant_move:
		if pull_sound.playing:
			pull_sound.stop()
		if push_sound.playing:
			push_sound.stop()
		if run_sound.playing:
			run_sound.stop()
		return
	
	if dying:
		if pull_sound.playing:
			pull_sound.stop()
		if push_sound.playing:
			push_sound.stop()
		if run_sound.playing:
			run_sound.stop()
		return
	
	if !immune:
		in_danger = in_danger.filter(func(obj): return is_instance_valid(obj))
		
		for dangerous_object in in_danger:
			if dangerous_object.current_alignment == Alignment.Enemy:
				immune = true
				start_hurt_player()
				break
	
	if Input.is_action_pressed("Down") && is_on_floor() && !is_dropping:
		handle_drop()
	
	if !no_power:
		if Input.is_action_just_released("Pull") && unlocked_pull:
			if current_target is CharacterBody2D:
				if holding_coin:
					holding_coin = false
					current_target.hitbox.set_deferred("disabled", false)
					_launch_coin_from_spawn(current_target)
				current_target.set_state(State.None, Alignment.Player)
			else:
				holding_coin = false
		if Input.is_action_just_released("Push") && unlocked_push:
			if current_target is CharacterBody2D:
				if !holding_coin:
					current_target.set_state(State.None, Alignment.Player)
		
		# set current target
		if (!Input.is_action_pressed("Pull") || priority_action != Action.Pull) && (!Input.is_action_pressed("Push") || priority_action != Action.Push):
			current_target = _get_best_target()
		
		# set priority
		if Input.is_action_just_pressed("Pull") && unlocked_pull:
			priority_action = Action.Pull
			if current_target is CharacterBody2D:
				current_target.set_state(State.Moving, Alignment.Player)
		if Input.is_action_just_pressed("Push") && unlocked_push:
			priority_action = Action.Push
			if current_target is CharacterBody2D:
				if holding_coin:
					holding_coin = false
					current_target.hitbox.set_deferred("disabled", false)
					_launch_coin_from_hold(current_target)
				current_target.set_state(State.Moving, Alignment.Player)
			else:
				holding_coin = false
	else:
		current_target = null
	
	move_input = Input.get_axis("Left", "Right")
	
	var moving_self = false
	var allow_movement = false
	var anchoring = false
	
	#handle pull, push, and regular movement
	if Input.is_action_pressed("Pull") && current_target && priority_action == Action.Pull && !no_power:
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
			current_target.set_state(State.Holding, Alignment.Player)
			current_target.velocity = Vector2.ZERO
			current_target.global_position = hand.global_position
		elif distance < 500:
			distance -= 100
			var distance_mult = 1 - (distance / 400)
			var direction = global_position.direction_to(current_target.global_position)
			if current_target is CharacterBody2D:
				moving_self = _colliding_with_wall(current_target.velocity - (direction * action_force * distance_mult * delta), delta, current_target)
				if moving_self:
					current_target.set_state(State.Anchoring, Alignment.Player)
					anchoring = true
					current_target.velocity = Vector2.ZERO
					velocity += direction * action_force * distance_mult * delta
				else:
					current_target.set_state(State.Moving, Alignment.Player)
					allow_movement = true
					current_target.velocity -= direction * action_force * distance_mult * delta
			else:
				moving_self = true
				velocity += direction * action_force * distance_mult * delta
	elif Input.is_action_pressed("Push") && current_target && priority_action == Action.Push && !no_power:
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
					current_target.set_state(State.Anchoring, Alignment.Player)
					anchoring = true
					current_target.velocity = Vector2.ZERO
					velocity -= direction * action_force * distance_mult * delta
				else:
					current_target.set_state(State.Moving, Alignment.Player)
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
	
	if allow_movement:
		# handle jump
		if Input.is_action_pressed("Jump") and is_on_floor():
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
	if not is_on_floor() && ((!Input.is_action_pressed("Pull") || priority_action != Action.Pull) || !current_target || !moving_self) && ((!Input.is_action_pressed("Push") || priority_action != Action.Push) || !current_target || !moving_self):
		velocity.y += 980 * delta
	
	# handle shoot coin
	if Input.is_action_just_pressed("Shoot") && unlocked_coins:
		_shoot_coin();
	
	move_and_collide(Vector2.ZERO)
	move_and_slide()

func _manage_animation():
	if dying:
		anim_player.play("die")
	elif hurting:
		anim_player.play("hurt")
	elif !is_on_floor():
		if velocity.y < 0:
			anim_player.play("jump")
		else:
			anim_player.play("fall")
	else:
		if move_input != 0:
			if !run_sound.playing:
				run_sound.play()
			anim_player.play("run")
		else:
			if run_sound.playing:
				run_sound.stop()
			anim_player.play("idle")

func _handle_sound():
	if is_on_floor() && move_input != 0:
		if !run_sound.playing:
			run_sound.play()
	else:
		if run_sound.playing:
			run_sound.stop()
	
	if global_position.y < -1888:
		if !rain_sound.playing:
			rain_sound.play()
	else:
		if rain_sound.playing:
			rain_sound.stop()

func _draw_lines() -> void:
	if !no_power && !dying:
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
				if Input.is_action_pressed("Pull") && priority_action == Action.Pull:
					color = Color(0, 0, 1, transparency)
					line_drawer.draw_line(start, end, color, 1.5)
					continue
				elif Input.is_action_pressed("Push") && priority_action == Action.Push:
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
	var mouse_position = get_global_mouse_position()
	var mouse_dir_from_player = (mouse_position - global_position).normalized()
	for tar in targets:
		var target = tar.target
		var target_dir_from_player = (target.global_position - global_position).normalized()
		var alignment = mouse_dir_from_player.dot(target_dir_from_player)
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

func _shoot_coin():
	if (shot_coins.size() >= max_coins):
		return
	# spawn coin
	var coin = coin_scene.instantiate()
	shot_coins.append(coin)
	var coins_left := max_coins - shot_coins.size()
	coins_ui_label.text = "x" + str(coins_left)
	coin.global_position = hand.global_position
	_launch_coin_from_spawn(coin)
	coin_sound.play()
	get_tree().current_scene.add_child(coin)

func _launch_coin_from_spawn(coin: CharacterBody2D):
	var mouse_position = get_global_mouse_position()
	var mouse_dir_from_player = (mouse_position - coin.global_position).normalized()
	if "launch_sound" in coin && coin.launch_sound:
		coin.launch_sound.play()
	coin.velocity = mouse_dir_from_player * shoot_speed

func _launch_coin_from_hold(coin: CharacterBody2D):
	var mouse_position = get_global_mouse_position()
	coin.global_position = global_position
	var mouse_dir_from_player = (mouse_position - coin.global_position).normalized()
	if "launch_sound" in coin && coin.launch_sound:
		coin.launch_sound.play()
	coin.velocity = mouse_dir_from_player * shoot_speed

func start_hurt_player():
	#health -= 1
	current_health -= 1
	
	#update health ui
	full_hearts.get_child(current_health).remove_heart()
	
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
	holding_coin = false
	death_sound.play()
	death_count += 1
	if current_target && current_target is CharacterBody2D:
		if current_target.current_alignment == Alignment.Player:
			current_target.hitbox.set_deferred("disabled", false)
			current_target.set_state(State.None, Alignment.None)
	for heart in full_hearts.get_children():
		heart.remove_heart()

func end_kill_player():
	#start screen wipe
	await screen.cover_screen(true, false)
	
	#reset targets ? might be unecessary
	
	
	#get respawn location of current level
	var respawn_point = current_level.respawn_point
	var respawn_facing_left = current_level.respawn_facing_left
	
	#set player position to respawn location of the current level
	global_position = respawn_point.global_position
	
	#set player to face respawn direction
	body_sprite.flip_h = respawn_facing_left
	if respawn_facing_left:
		arm.position.x = -4
	else:
		arm.position.x = 4
	
	#reset level (remove coins, set health to max, respawn enemies)
	current_level.respawn_enemies()
	hurting = false
	immune = false
	in_danger = []
	clear_coins()
	current_health = max_health
	for i in current_health:
		full_hearts.get_child(i).add_heart()
	
	#resume player input and animation
	dying = false
	
	#end screen wipe
	await screen.cover_screen(false, false)
	

func allow_move():
	cant_move = false

func format_time(total_seconds: float) -> String:
	@warning_ignore("integer_division")
	var minutes: int = int(total_seconds) / 60
	var seconds: int = int(total_seconds) % 60
	var milliseconds: int = int((total_seconds - int(total_seconds)) * 1000)
	return "%02d:%02d.%03d" % [minutes, seconds, milliseconds]

func _on_detection_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Level"):
		if area.name == "Fin" && !finished:
			finished = true
			deaths_label.text = "Deaths: " + str(death_count)
			time_label.text = "Time: " + format_time(elapsed_time)
		if current_level != area:
			clear_coins()
			current_health = max_health
			for i in current_health:
				full_hearts.get_child(i).add_heart()
			shot_coins.clear()
			area.update_camera_limits()
			if current_level:
				current_level.set_level_targets_active(false)
			level_name.update_level_name(area.level_name)
			current_level = area
			area.set_level_targets_active(true)
		return
	elif area.is_in_group("Spikes"):
		#kill the player
		start_kill_player()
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
	elif area.is_in_group("CanDamage"):
		var parent = area.get_parent()
		if parent.velocity.length() > 300 && parent.current_alignment == Alignment.Enemy:
			start_hurt_player()
		elif parent.is_in_group("Sword"):
			in_danger.append(parent)
	elif area.is_in_group("MetalWall"):
		no_power = true
		if holding_coin:
			holding_coin = false
		if current_target is CharacterBody2D:
			current_target.hitbox.set_deferred("disabled", false)
			current_target.set_state(State.None, Alignment.None)
	elif area.is_in_group("BlueVial"):
		unlocked_pull = true
		cant_move = true
		gain_item_sound.play()
		await pull_book.open_tutorial()
		var parent = area.get_parent()
		parent.queue_free()
	elif area.is_in_group("OrangeVial"):
		unlocked_push = true
		cant_move = true
		gain_item_sound.play()
		await push_book.open_tutorial()
		var parent = area.get_parent()
		parent.queue_free()
	elif area.is_in_group("BagOCoins"):
		unlocked_coins = true
		cant_move = true
		gain_item_sound.play()
		coins_ui.visible = true
		await coin_book.open_tutorial()
		var parent = area.get_parent()
		parent.queue_free()
	elif area.is_in_group("HeartPickup"):
		max_health += 1
		current_health += 1
		gain_item_sound.play()
		var full_heart = full_heart_scene.instantiate()
		var empty_heart = empty_heart_scene.instantiate()
		empty_hearts.add_child(empty_heart)
		full_hearts.add_child(full_heart)
		area.queue_free()

func _on_detection_hitbox_area_exited(area: Area2D) -> void:
	if area.is_in_group("Level"):
		return
	elif area.is_in_group("Metal"):
		var parent = area.get_parent()
		if (parent is CharacterBody2D):
			targets = targets.filter(func(t: TargetData) -> bool:
				return is_instance_valid(t.target) and t.target != parent
			)
			if current_target == parent:
				if current_target.current_alignment == Alignment.Player:
					current_target.set_state(State.None, Alignment.None)
				current_target = null
		else:
			targets = targets.filter(func(t: TargetData) -> bool:
				return is_instance_valid(t.target) and t.target != area
			)
			if current_target == area:
				current_target = null
	elif area.is_in_group("CanDamage"):
		var parent = area.get_parent()
		if parent.is_in_group("Sword"):
			in_danger.erase(parent)
	elif area.is_in_group("MetalWall"):
		no_power = false


func _on_spike_hitbox_body_entered(_body: Node2D) -> void:
	#die (entered spikes)
	start_kill_player()

func clear_coins():
	coins_ui_label.text = "x" + str(max_coins)
	for coin in shot_coins:
		if (current_target == coin):
			holding_coin = false
		coin.queue_free()
	shot_coins = []

func _jump_started():
	jump_started = true
	land_started = false

func _fall_started():
	fall_started = true
	previously_falling = true

func _land_started():
	land_started = true
	previously_falling = false
