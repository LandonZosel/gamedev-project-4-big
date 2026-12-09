extends CanvasLayer

@onready var tutorial_player : CharacterBody2D = $"Cover/HBoxContainer/Right/VBoxContainer/SubViewportContainer/SubViewport/CoinTutorial/TutorialPlayer"
@onready var player : CharacterBody2D = $"../Player"

@export var transition_time : float = 0.25

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	offset.y = get_viewport().get_visible_rect().size.y

func open_tutorial():
	#get_tree().paused = true
	var tween := create_tween()
	tutorial_player.waiting = false
	#process_mode = Node.PROCESS_MODE_DISABLED
	#tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	offset.y = get_viewport().get_visible_rect().size.y
	tween.tween_property(self, "offset:y", 0, transition_time)
	await tween.finished
	#process_mode = Node.PROCESS_MODE_ALWAYS

func close_tutorial():
	#process_mode = Node.PROCESS_MODE_DISABLED
	player.allow_move()
	var tween := create_tween()
	#tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "offset:y", get_viewport().get_visible_rect().size.y, transition_time)
	await tween.finished
	
	queue_free()
	#process_mode = Node.PROCESS_MODE_DISABLED
	#get_tree().paused = false


func _on_button_pressed() -> void:
	close_tutorial()
