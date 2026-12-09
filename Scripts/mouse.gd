extends CanvasLayer

@export var label_text : String = "???"

@onready var label : Label = $"Control/Label"
@onready var anim_player : AnimationPlayer = $"Control/AnimationPlayer"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	label.text = label_text

func set_left_click(click: bool):
	if click:
		anim_player.play("left_click")
	else:
		anim_player.play("RESET")

func set_right_click(click: bool):
	if click:
		anim_player.play("right_click")
	else:
		anim_player.play("RESET")
