extends Area2D

var upper_limit : float
var lower_limit : float

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var start_y: float = position.y
	
	var tween: Tween = create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_property(self, "position:y", start_y - 10, 2)
	tween.tween_property(self, "position:y", start_y + 10, 2)
