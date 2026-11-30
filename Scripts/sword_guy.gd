extends CharacterBody2D

@onready var body_sprite : Sprite2D = $Body
@onready var sword_node : Node2D = $"SwordNode"
@onready var sword : CharacterBody2D = $"SwordNode/Sword"
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var metal_node: Node2D = $"../../Metal"

const State = Enums.State

var target : CharacterBody2D = null
var attacking : bool = false
var has_sword : bool = true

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
	if sword.current_state != State.Enemy && has_sword:
		await remove_sword(sword.current_state)
	
	if attacking:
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

func remove_sword(sword_state : State):
	anim_player.stop()
	sword.reparent(metal_node)
	remove_node_from_animation("attack", sword.name)
	remove_node_from_animation("run", sword.name)
	remove_node_from_animation("idle", sword.name)
	remove_node_from_animation("RESET", sword.name)
	#somehow carry over stats from sword to sword here and make it so player knows what the thing it
	sword.set_state(sword_state)
	has_sword = false

func remove_node_from_animation(anim_name: String, node_name: String) -> void:
	var anim: Animation = anim_player.get_animation(anim_name)
	if not anim:
		return
		
	# Loop backwards so removing tracks doesn't mess up the index numbers
	for i in range(anim.get_track_count() - 1, -1, -1):
		var track_path: String = str(anim.track_get_path(i))
		if node_name in track_path:
			anim.remove_track(i)


func _manage_animation():
	#if dying:
		#anim_player.play("die")
	if attacking:
		anim_player.play("attack")
	elif is_on_floor():
		if velocity.x != 0:
			anim_player.play("run")
		else:
			anim_player.play("idle")

func end_attack():
	attacking = false

func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		target = body

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		target = null
