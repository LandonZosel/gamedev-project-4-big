extends Button

@onready var screen : CanvasLayer = $"../../ScreenWipe"

var filePath : String = 'res://Scenes/game.tscn'

func _on_pressed() -> void:
	await screen.cover_screen(true, false)
	get_tree().change_scene_to_file(filePath)
