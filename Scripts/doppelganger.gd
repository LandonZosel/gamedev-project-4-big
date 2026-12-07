extends CharacterBody2D

@onready var body_sprite : Sprite2D = $Body
@onready var arm : Node2D = $Arm
@onready var hand : Marker2D = $Arm/Hand
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var line_drawer: Node2D = $LineDrawer
@onready var immunity_timer : Timer = $ImmunityTimer
@onready var aim_time : Timer = $AimTime
@onready var action_time : Timer = $ActionTime
@onready var action_cooldown : Timer = $ActionCooldown
@onready var evade_time : Timer = $EvadeTime
@onready var reaction_time : Timer = $ReactionTime
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var walking_sound : AudioStreamPlayer = $WalkingSound
@onready var death_sound : AudioStreamPlayer = $DeathSound
@onready var pull_sound : AudioStreamPlayer = $PullSound
@onready var push_sound : AudioStreamPlayer = $PushSound
@onready var hit_sound : AudioStreamPlayer = $HitSound
@onready var catch_sound : AudioStreamPlayer = $CatchSound
@onready var bullet_sound : AudioStreamPlayer = $BulletSound
@onready var door : StaticBody2D = get_node_or_null("../../Door")

@export var move_speed : float = 120
@export var air_move_speed : float = 20
@export var acceleration : float = 50
@export var braking : float = 15
@export var jump_force : float = 300
@export var action_force : float = 1500
@export var shoot_speed : float = 300
@export var gravity : float = 980
@export var facing_left : bool = false

const DoppelAction = Enums.DoppelAction
const Action = Enums.Action
const State = Enums.State
const Alignment = Enums.Alignment
const bullet_scene = preload("res://Scenes/Metal/bullet.tscn")

var move_input : float
var player : CharacterBody2D = null
var targets : Array[TargetData] = []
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
var cooldown : bool = false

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
	aim_time.timeout.connect(_finish_aim)
	action_time.timeout.connect(_start_cooldown)
	action_cooldown.timeout.connect(_reset_action)
	evade_time.timeout.connect(_evade_flip)
	reaction_time.timeout.connect(_start_cooldown)

func _process(delta):
	# flip sprite to face movement direction
	if velocity.x != 0:
		body_sprite.flip_h = velocity.x < 0
		if velocity.x < 0:
			arm.position.x = -4
		else:
			arm.position.x = 4
	
	if player:
		if pulling && current_target && priority_action == Action.Pull && !holding_coin:
			arm.look_at(current_target.global_position)
		elif pushing && current_target && priority_action == Action.Push:
			arm.look_at(current_target.global_position)
		else:
			var target_angle = global_position.direction_to(player.global_position).angle() + deg_to_rad(315)
			arm.rotation = rotate_toward(arm.rotation, target_angle, 5 * delta)
	
	_time += delta * 4
	line_drawer.queue_redraw()
	_manage_animation()
	_handle_sound()

func _physics_process(delta: float) -> void:
	if dying:
		if pull_sound.playing:
			pull_sound.stop()
		if push_sound.playing:
			push_sound.stop()
		if walking_sound.playing:
			walking_sound.stop()
		position.y += 1
		rotate(turn_speed*delta)
		if position.y > 1200:
			queue_free()
		return
	
	if !immune:
		in_danger = in_danger.filter(func(obj): return is_instance_valid(obj))
		
		for dangerous_object in in_danger:
			if dangerous_object.current_alignment == Alignment.Player && dangerous_object.velocity.length() > 300:
				immune = true
				start_hurt_player()
				break
	
	if player:
		if doppel_action == DoppelAction.Idle && !cooldown:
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
			
			# decide doppelganger current action
			current_target = null
			var fast_target = null
			# need new action
			# look for fast moving metal
			for tar in targets:
				var target = tar.target
				if target is CharacterBody2D:
					if target.velocity.length() > 300:
						fast_target = target
						break
			
			if fast_target:
				# need to evade it
				if randf() < 0.5:
					# push it away
					doppel_action = DoppelAction.Push
					current_target = fast_target
				else:
					# dodge it
					doppel_action = DoppelAction.Evade
			elif global_position.distance_to(player.global_position) > 250:
				# player far away, move towards
				doppel_action = DoppelAction.Move
			else:
				# attack / random move time
				if randf() < 0.75:
					var grab_that = null
					# grab something or shoot bullet
					for tar in targets:
						var target = tar.target
						if target.is_in_group("Metal") && target is CharacterBody2D:
							grab_that = target
							break
					
					if grab_that:
						# grab it and shoot it
						print("oo we should grab that")
						doppel_action = DoppelAction.Pull
						current_target = grab_that
					else:
						# nothing around, shoot a bullet
						print("nothin around, spawn bullet")
						doppel_action = DoppelAction.Shoot
				else:
					# move around
					doppel_action = DoppelAction.Evade
			
			action_time.start()
			
			pulling = false
			start_pulling = false
			pushing = false
			start_pushing = false
			
			# do stuff based on current action
			match doppel_action:
				DoppelAction.Idle:
					# regular idle move pattern
					print("idle")
				DoppelAction.Move:
					# move towards player
					print("move")
				DoppelAction.Pull:
					# pull on object, then push on it towards player
					print("pull")
					pulling = true
				DoppelAction.Push:
					# push away fast moving object
					print("push")
					pushing = true
				DoppelAction.Evade:
					# jump up and pull on lanterns
					print("evade")
					current_target = _get_best_target()
					evade_time.start()
					pulling = true
				DoppelAction.Shoot:
					# spawn a bullet, grab it, and push it towards player
					print("shoot")
					shooting = true
		
		if doppel_action != DoppelAction.Push && doppel_action != DoppelAction.Evade:
			var fast_target = null
			# need new action
			# look for fast moving metal
			for tar in targets:
				var target = tar.target
				if target is CharacterBody2D:
					if target.velocity.length() > 300 && target.current_alignment == Alignment.Player:
						fast_target = target
						break
			if fast_target:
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
				
				if fast_target.global_position.y < global_position.y:
					# push it away
					print("fast! I should push")
					pulling = false
					start_pulling = false
					start_pushing = false
					pushing = true
					doppel_action = DoppelAction.Push
					current_target = fast_target
				else:
					# dodge it
					print("fast! I should dodge")
					pushing = false
					start_pushing = false
					start_pulling = false
					pulling = true
					doppel_action = DoppelAction.Evade
					current_target = _get_best_target()
				
				action_time.stop()
				aim_time.stop()
				aiming = false
				reaction_time.start()
		
		# set priority
		if pulling && !start_pulling:
			start_pulling = true
			priority_action = Action.Pull
			if current_target is CharacterBody2D:
				current_target.set_state(State.Moving, Alignment.Enemy)
		if pushing && !start_pushing:
			start_pushing = true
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
		
		if doppel_action == DoppelAction.Move && global_position.distance_to(player.global_position) > 200:
			move_input = sign(player.global_position.x - global_position.x)
		elif doppel_action == DoppelAction.Move:
			reaction_time.stop()
			_start_cooldown()
		else:
			move_input = 0
		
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
				#start timer to then push on object
				if !aiming:
					print("aim start!")
					aiming = true
					aim_time.start()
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
			shooting = false
			doppel_action = DoppelAction.Pull
			pulling = true
		
		if allow_movement:
			# handle jump
			#if Input.is_action_pressed("Jump") and is_on_floor():
				#velocity.y = -jump_force
			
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
	else:
		# no player yet, do normal stuff
		if not is_on_floor():
			velocity.y += 980 * delta
	
	move_and_collide(Vector2.ZERO)
	move_and_slide()

func _finish_aim():
	print("aim done!")
	doppel_action = DoppelAction.Push
	pulling = false
	start_pulling = false
	pushing = true
	aiming = false

func _reset_action():
	cooldown = false

func _start_cooldown():
	cooldown = true
	evade_time.stop()
	if current_target && current_target is CharacterBody2D:
		current_target.set_state(State.None, Alignment.Enemy)
	pulling = false
	pushing = false
	start_pulling = false
	start_pushing = false
	doppel_action = DoppelAction.Idle
	action_cooldown.start()

func _evade_flip():
	if pulling:
		pulling = false
		start_pulling = false
	else:
		pulling = true
	evade_time.start()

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
	if !dying && current_target:
		for tar in targets:
			var target = tar.target
			if target == current_target:
				var start := line_drawer.to_local(global_position)
				var end := line_drawer.to_local(target.global_position)
				var distance = global_position.distance_to(target.global_position)
				var color
				var transparency : float = 1 - ((distance-(tar.radius-20))/20)
				transparency = clampf(transparency, 0.2, 0.5)
				color = Color(1, 1, 1, transparency) #0.5
				if pulling && priority_action == Action.Pull:
					color = Color(0, 0, 1, transparency)
					line_drawer.draw_line(start, end, color, 1.5)
				elif pushing && priority_action == Action.Push:
					color = Color(1, 0.5, 0, transparency)
					line_drawer.draw_line(start, end, color, 1.5)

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
	get_tree().current_scene.add_child(bullet)

func _launch_bullet_from_spawn(bullet: CharacterBody2D):
	var player_position = player.global_position
	var player_direction = (player_position - bullet.global_position).normalized()
	if "launch_sound" in bullet && bullet.launch_sound:
		bullet.launch_sound.play()
	bullet.velocity = player_direction * shoot_speed

func _launch_bullet_from_hold(bullet: CharacterBody2D):
	var player_position = player.global_position
	bullet.global_position = global_position
	var player_direction = (player_position - bullet.global_position).normalized()
	if "launch_sound" in bullet && bullet.launch_sound:
		bullet.launch_sound.play()
	bullet.velocity = player_direction * shoot_speed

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
	aim_time.stop()
	aiming = false
	action_time.stop()
	reaction_time.stop()
	action_cooldown.stop()
	dying = true
	hitbox.set_deferred("disabled", true)
	#check open door
	if door:
		door.check_open_door()

func _on_detection_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Metal"):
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


func _on_player_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		player = body
