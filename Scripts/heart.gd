extends TextureRect

@onready var anim_player : AnimationPlayer = $AnimationPlayer

var removed : bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func remove_heart():
	if !removed:
		removed = true
		anim_player.play("remove_heart")

func add_heart():
	if removed:
		removed = false
		anim_player.play("RESET")
