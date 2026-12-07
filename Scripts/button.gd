extends Node2D

@onready var door : StaticBody2D = $"../../Door"
@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var press_sound : AudioStreamPlayer = $PressSound

var pushed : bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func _on_press_detection_area_area_entered(area: Area2D) -> void:
	if area.is_in_group("CanPressButtons") && !pushed:
		pushed = true
		press_sound.play()
		anim_player.play("push")
		door.check_open_door()

func reset():
	if pushed:
		pushed = false
		anim_player.play("RESET")
