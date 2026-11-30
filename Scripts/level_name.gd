extends CanvasLayer

@onready var level_name : Label = $Name

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func update_level_name(new_name: String):
	level_name.text = new_name
