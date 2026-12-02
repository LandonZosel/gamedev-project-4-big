extends CharacterBody2D

@export var enemy_scene: PackedScene
@export var turn_speed : float = 0.1

@onready var body_sprite : Sprite2D = $Body
@onready var hitbox : CollisionShape2D = $Hitbox
@onready var sword_node : Node2D = $"SwordNode"
@onready var sword : CharacterBody2D = $"SwordNode/Sword"
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var metal_node : Node2D = $"../../Metal"
@onready var player : CharacterBody2D = $"../../../Player"
@onready var door : StaticBody2D = $"../../Door"

const State = Enums.State

var target : CharacterBody2D = null
var attacking : bool = false
var has_sword : bool = true
var dying : bool = false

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

func _physics_process(delta: float) -> void:
	if dying:
		position.y += 1
		rotate(turn_speed)
		if position.y > 300:
			print("hit bottom! freeing enemy")
			queue_free()
		return
		#if position.y out of screen, queue free
	
	if sword.current_state != State.Enemy && has_sword:
		await remove_sword(false)
	if attacking:
		if target:
			var direction = global_position.direction_to(target.global_position)
			velocity.x = 60 * direction.x
	else:
		if target:
			if global_position.distance_to(target.global_position) < 20:
				attacking = true
			else:
				var direction = global_position.direction_to(target.global_position)
				velocity.x = 60 * direction.x
		else:
			velocity.x = 0
	
	
	# Add the gravity.
	if not is_on_floor():
		velocity.y += 980 * delta
	
	move_and_slide()

func remove_sword(defer_call : bool):
	anim_player.stop()
	var old_state = sword.current_state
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
		sword.set_state(State.None)
	else:
		sword.set_state(old_state)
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

func end_attack():
	attacking = false

func kill_enemy():
	if has_sword:
		remove_sword(true)
	
	#play animation
	dying = true
	hitbox.set_deferred("disabled", true)
	#check open door
	door.check_open_door()
	print("Kill!!!")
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
			if (body is CharacterBody2D) && (body.current_state == State.Moving || body.current_state == State.Holding):
				kill_enemy()
