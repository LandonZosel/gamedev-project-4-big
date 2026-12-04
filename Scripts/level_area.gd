extends Area2D

@export var left_cam_offset : int = 8 #48
@export var top_cam_offset : int = 32
@export var right_cam_offset : int = 8 #48
@export var bottom_cam_offset : int = 32
@export var first_level : bool = false
@export var respawn_facing_left : bool = false
@export var level_name : String = "???"

@onready var metal_node : Node2D = $"../Metal"
@onready var enemy_node : Node2D = get_node_or_null("../Enemies")
@onready var button_node : Node2D = get_node_or_null("../Buttons")
@onready var level_area : CollisionShape2D = $AreaShape
@onready var respawn_point : Marker2D = $"../RespawnPoint"
@onready var door : StaticBody2D = get_node_or_null("../Door")

var spawn_data : Array[Dictionary] = []
var door_spawn_point : Vector2
var transition_time : float = 0.5
var area_cleared : bool = false

func _ready():
	if enemy_node != null:
		for enemy in enemy_node.get_children():
			if enemy.scene_file_path != "":
				var data = {
					"scene": load(enemy.scene_file_path),
					"transform": enemy.transform
				}
				if "facing_left" in enemy:
					data["facing_left"] = enemy.facing_left
					spawn_data.append(data)
	if door:
		door_spawn_point = door.position
	
	if !first_level:
		set_level_targets_active(false)
	else:
		area_cleared = true
	

func set_level_targets_active(is_active: bool) -> void:
	#find all character bodys (swords) and remove them
	if !area_cleared:
		for body in metal_node.find_children("*", "CharacterBody2D", false, false):
			if !is_active && !body.is_in_group("Block"):
				body.queue_free()
		
		#reset door
		if door && !area_cleared:
			door.position = door_spawn_point
			door.open = false
		
		#reset buttons
		if button_node && !area_cleared:
			for button in button_node.get_children():
				button.reset()
	else:
		if door:
			door.set_open()
	
	#find all nodes and switch their activity
	for area in metal_node.find_children("*", "Area2D", true, false):
		area.set_deferred("monitorable", is_active)
		area.set_deferred("monitoring", is_active)
	
	if !area_cleared && enemy_node != null:
		if is_active:
			if enemy_node.get_child_count() > 0:
				return
			
			for data in spawn_data:
				var new_enemy = data["scene"].instantiate()
				new_enemy.transform = data["transform"]
				if new_enemy.target:
					new_enemy.target = null
				if data.has("facing_left"):
					new_enemy.facing_left = data["facing_left"]
				enemy_node.call_deferred("add_child", new_enemy)
			
		else:
			for enemy in enemy_node.get_children():
				enemy_node.remove_child(enemy)
				enemy.queue_free()

func respawn_enemies():
	set_level_targets_active(false)
	set_level_targets_active(true)

#func update_camera_limits() -> void:
	#var camera := get_viewport().get_camera_2d()
	#if not camera:
		#return
	#
	#var rect: RectangleShape2D = level_area.shape
	#var center := level_area.global_position
	#var half_size := rect.size * 0.5
	#
	#var left := int(center.x - half_size.x) - left_cam_offset
	#var right := int(center.x + half_size.x) + right_cam_offset
	#var top := int(center.y - half_size.y) - top_cam_offset
	#var bottom := int(center.y + half_size.y) + bottom_cam_offset
	#
	##smoothly change room boundaries
	#var tween := create_tween()
	#tween.set_parallel(true)
	#tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	#tween.set_trans(Tween.TRANS_CUBIC)
	#tween.set_ease(Tween.EASE_OUT)
	#
	#tween.tween_property(camera, "limit_left", left, transition_time)
	#tween.tween_property(camera, "limit_right", right, transition_time)
	#tween.tween_property(camera, "limit_top", top, transition_time)
	#tween.tween_property(camera, "limit_bottom", bottom, transition_time)

func update_camera_limits() -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	
	if camera.has_meta("limit_tween"):
		var active_tween: Tween = camera.get_meta("limit_tween")
		if active_tween and active_tween.is_valid():
			active_tween.kill()
	
	var old_screen_center := camera.get_screen_center_position()
	
	var rect: RectangleShape2D = level_area.shape
	var center := level_area.global_position
	var half_size := rect.size * 0.5

	camera.limit_left = int(center.x - half_size.x) - left_cam_offset
	camera.limit_right = int(center.x + half_size.x) + right_cam_offset
	camera.limit_top = int(center.y - half_size.y) - top_cam_offset
	camera.limit_bottom = int(center.y + half_size.y) + bottom_cam_offset
	
	camera.offset = Vector2.ZERO
	camera.force_update_scroll()
	var target_screen_center := camera.get_screen_center_position()
	
	camera.offset = old_screen_center - target_screen_center
	
	var tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "offset", Vector2.ZERO, transition_time)
	
	camera.set_meta("limit_tween", tween)
