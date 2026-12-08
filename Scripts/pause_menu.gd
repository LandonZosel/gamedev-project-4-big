extends CanvasLayer

@onready var player : CharacterBody2D = $"../Player"

func _ready() -> void:
	visible = false

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("Escape"):
		toggle_pause()

func toggle_pause():
	get_tree().paused = not get_tree().paused
	visible = get_tree().paused
	

func _on_play_button_pressed() -> void:
	toggle_pause()


func _on_menu_button_pressed() -> void:
	get_tree().paused = not get_tree().paused
	get_tree().change_scene_to_file('res://Scenes/main_menu.tscn')


func _on_one_nine_button_pressed() -> void:
	player.global_position = Vector2(1441, -1484)
	toggle_pause()


func _on_two_nine_button_pressed() -> void:
	player.global_position = Vector2(4224, -3195)
	toggle_pause()


func _on_three_seven_button_pressed() -> void:
	player.global_position = Vector2(4223.0, -4498.0)
	toggle_pause()


func _on_final_one_button_pressed() -> void:
	player.global_position = Vector2(3361, -6657)
	toggle_pause()
