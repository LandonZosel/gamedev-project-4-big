extends Area2D

@export var left_cam_offset : float = 48
@export var top_cam_offset : float = 32
@export var right_cam_offset : float = 48
@export var bottom_cam_offset : float = 32
@export var first_level : bool = false
@export var respawn_facing_left : bool = false
@export var level_name : String = "???"

@onready var metal_node : Node2D = $"../Metal"
@onready var enemy_node : Node2D = $"../Enemies"
@onready var level_area : CollisionShape2D = $AreaShape
@onready var respawn_point : Marker2D = $"../RespawnPoint"

var spawn_data: Array[Dictionary] = []
var transition_time : float = 0.5
var area_cleared : bool = false

func _ready():
	if enemy_node != null:
		for enemy in enemy_node.get_children():
			if enemy.scene_file_path != "":
				spawn_data.append({
					"scene": load(enemy.scene_file_path),
					"transform": enemy.transform
				})
	if !first_level:
		set_level_targets_active(false)

func set_level_targets_active(is_active: bool) -> void:
	#find all character bodys (swords) and remove them
	for body in metal_node.find_children("*", "CharacterBody2D", false, false):
		if !is_active:
			body.queue_free()
	
	#find all nodes and switch their activity
	for area in metal_node.find_children("*", "Area2D", true, false):
		area.set_deferred("monitorable", is_active)
		area.set_deferred("monitoring", is_active)
	
	if enemy_node != null:
		#for enemy in enemy_node.find_children("*", "CharacterBody2D", false, false):
		if is_active:
			if enemy_node.get_child_count() > 0:
				return
			
			for data in spawn_data:
				var new_enemy = data["scene"].instantiate()
				new_enemy.transform = data["transform"]
				enemy_node.call_deferred("add_child", new_enemy)
			
		else:
			for enemy in enemy_node.get_children():
				enemy_node.remove_child(enemy)
				enemy.queue_free()

func respawn_enemies():
	set_level_targets_active(false)
	set_level_targets_active(true)

func update_camera_limits() -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	
	var rect: RectangleShape2D = level_area.shape
	var center := level_area.global_position
	var half_size := rect.size * 0.5

	var left := int(center.x - half_size.x) - left_cam_offset
	var right := int(center.x + half_size.x) + right_cam_offset
	var top := int(center.y - half_size.y) - top_cam_offset
	var bottom := int(center.y + half_size.y) + bottom_cam_offset

	#smoothly change room boundaries
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(camera, "limit_top", top, transition_time)
	tween.tween_property(camera, "limit_bottom", bottom, transition_time)
	tween.tween_property(camera, "limit_left", left, transition_time)
	tween.tween_property(camera, "limit_right", right, transition_time)
