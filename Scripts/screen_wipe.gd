extends CanvasLayer

@onready var screen : ColorRect = $ColorRect
@onready var delay_timer : Timer = $DelayTimer
@onready var woosh_sound : AudioStreamPlayer = $WooshSound

@export var start_covered : bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	delay_timer.timeout.connect(_delay_timer_finish)
	if !start_covered:
		screen.position.x = -get_viewport().get_visible_rect().size.x

func cover_screen(cover: bool, delay: bool):
	if delay:
		delay_timer.start()
		return
	else:
		if cover:
			woosh_sound.play()
		await screen.cover_screen(cover)

func _delay_timer_finish():
	await cover_screen(false, false)
