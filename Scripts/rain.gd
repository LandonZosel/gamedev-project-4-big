extends GPUParticles2D

@onready var camera : Camera2D = $"../Player/PlayerCamera"

var top_offset : float = -220

func _process(_delta: float) -> void:
	if camera:
		var screen_center := camera.get_screen_center_position()
		global_position = Vector2(screen_center.x, screen_center.y + top_offset)
