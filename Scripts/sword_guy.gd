extends CharacterBody2D

@export var facing_left : bool = false

@onready var body_sprite : Sprite2D = $Body
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var sword_node : Node2D = $"SwordNode"
@onready var sword : CharacterBody2D = $"SwordNode/Sword"
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var walking_sound : AudioStreamPlayer = $WalkingSound
@onready var swing_sound : AudioStreamPlayer = $SwingSound
@onready var death_sound : AudioStreamPlayer = $DeathSound
@onready var metal_node : Node2D = $"../../Metal"
@onready var player : CharacterBody2D = $"../../../Player"
@onready var door : StaticBody2D = get_node_or_null("../../Door")

const State = Enums.State
const Alignment = Enums.Alignment

var turn_speed : float = 4
var target : CharacterBody2D = null
var attacking : bool = false
var has_sword : bool = true
var dying : bool = false

func _ready():
	if facing_left:
		body_sprite.flip_h = true
		sword_node.scale = Vector2(-1, 1)
	else:
		body_sprite.flip_h = false
		sword_node.scale = Vector2(1, 1)

func _process(_delta: float) -> void:
	# flip sprite to face movement direction
	if velocity.x != 0:
		body_sprite.flip_h = velocity.x < 0
		if has_sword:
			if velocity.x < 0:
				sword_node.scale = Vector2(-1, 1)
			else:
				sword_node.scale = Vector2(1, 1)
	
	_manage_animation()
	_handle_sound()

func _physics_process(delta: float) -> void:
	if dying:
		if walking_sound.playing:
			walking_sound.stop()
		position.y += 1
		rotate(turn_speed*delta)
		if position.y > 1200:
			queue_free()
		return
		#if position.y out of screen, queue free
	
	if sword.current_state != State.Enemy && has_sword:
		await remove_sword(false)
	if attacking:
		if target:
			var direction = global_position.direction_to(target.global_position)
			velocity.x = 100 * direction.x
	else:
		if target:
			if global_position.distance_to(target.global_position) < 20:
				attacking = true
			else:
				var direction = global_position.direction_to(target.global_position)
				velocity.x = 100 * direction.x
		else:
			velocity.x = 0
	
	
	# Add the gravity.
	if not is_on_floor():
		velocity.y += 980 * delta
	
	move_and_slide()

func remove_sword(defer_call : bool):
	anim_player.stop()
	var old_state = sword.current_state
	var old_alignment = sword.current_alignment
	var old_velocity = sword.velocity
	var old_current_target = player.current_target
	var old_priority_action = player.priority_action
	if defer_call:
		sword.call_deferred("reparent", metal_node)
	else:
		sword.reparent(metal_node)
	#somehow carry over stats from sword to sword here and make it so player knows what the thing it
	sword.detection_area.remove_from_group("CanDamage")
	sword.detection_area.add_to_group("CanDamageEnemy")
	if old_state == State.Enemy:
		sword.set_state(State.None, Alignment.None)
	else:
		sword.set_state(old_state, old_alignment)
	sword.velocity = old_velocity
	player.current_target = old_current_target
	player.priority_action = old_priority_action
	has_sword = false


func _manage_animation():
	if dying:
		anim_player.play("die")
	if has_sword:
		if attacking:
			anim_player.play("attack")
		elif is_on_floor():
			if velocity.x != 0:
				anim_player.play("run")
			else:
				anim_player.play("idle")
	else:
		if is_on_floor():
			if velocity.x != 0:
				anim_player.play("run_no_sword")
			else:
				anim_player.play("idle_no_sword")

func _handle_sound():
	if is_on_floor() && velocity.x != 0:
		if !walking_sound.playing:
			walking_sound.play()
	else:
		if walking_sound.playing:
			walking_sound.stop()
	
	if has_sword && attacking:
		if !swing_sound.playing:
			swing_sound.play()

func end_attack():
	attacking = false

func kill_enemy():
	if has_sword:
		remove_sword(true)
	
	#play animation
	dying = true
	death_sound.play()
	hitbox.set_deferred("disabled", true)
	#check open door
	if door:
		door.check_open_door()
	#remove eventually?
	#queue_free()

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
