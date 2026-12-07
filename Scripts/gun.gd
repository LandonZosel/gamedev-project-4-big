extends Node2D

@onready var metal_node : Node2D = $"../../../../Metal"
@onready var bullet_spawn_point : Marker2D = $BulletSpawnPoint
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var gunshot_sound : AudioStreamPlayer = $GunshotSound

const shoot_speed : float = 500
const bullet_scene = preload("res://Scenes/Metal/bullet.tscn")

func shoot_gun(target: Node2D):
	anim_player.play("shoot")
	gunshot_sound.play()
	#spawn bullet under metal node
	var bullet = bullet_scene.instantiate()
	metal_node.add_child(bullet)
	bullet.global_position = bullet_spawn_point.global_position
	var target_direction = (target.global_position - bullet_spawn_point.global_position).normalized()
	bullet.velocity = target_direction * shoot_speed
