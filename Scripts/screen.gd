extends ColorRect

@export var transition_time : float = 1

func cover_screen(cover: bool):
	var tween := create_tween()
	if cover:
		position.x = -get_viewport_rect().size.x
		tween.tween_property(self, "position:x", 0, transition_time)
	else:
		tween.tween_property(self, "position:x", get_viewport_rect().size.x, transition_time)
	await tween.finished
