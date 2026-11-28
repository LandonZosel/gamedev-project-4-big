extends Area2D

@export var left_cam_offset : float = 48
@export var top_cam_offset : float = 32
@export var right_cam_offset : float = 48
@export var bottom_cam_offset : float = 32

@onready var level_area : CollisionShape2D = $AreaShape

var transition_time : float = 0.5
var area_cleared : bool = false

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
