extends StaticBody2D

@onready var buttons_node : Node2D = $"../Buttons"

@export var transition_time : float = 1

var open : bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func check_open_door():
	print("lets check")
	if open:
		return
	print("its not open")
	var open_door = true
	for button in buttons_node.get_children():
		if !button.pushed:
			open_door = false
	
	if open_door:
		print("lets open it!")
		open = true
		var tween := create_tween()
		tween.tween_property(self, "position:y", 80, transition_time)
