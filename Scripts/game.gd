extends Node2D

@onready var screen : CanvasLayer = $"ScreenWipe"

func _ready() -> void:
	await screen.cover_screen(false, true)
	return
