extends StaticBody2D

@onready var buttons_node : Node2D = $"../Buttons"
@onready var enemies_node : Node2D = $"../Enemies"
@onready var level : Node2D = $"../LevelArea"
@onready var open_sound : AudioStreamPlayer = $OpenSound
@onready var skull_sprite : Sprite2D = $Skull

@export var transition_time : float = 1
@export var sideways : bool = false
@export var move_otherway : bool = false
@export var enemy_door : bool = false

var spawn_position : Vector2
var open : bool = false
var open_offset : float

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	spawn_position = position
	if enemy_door:
		if sideways:
			skull_sprite.rotation = deg_to_rad(-90)
			if move_otherway:
				skull_sprite.rotation = deg_to_rad(90)
		else:
			if move_otherway:
				skull_sprite.rotation = deg_to_rad(180)
	else:
		skull_sprite.visible = false

func check_open_door():
	if open:
		return
	
	var open_door = true
	for button in buttons_node.get_children():
		if !button.pushed:
			open_door = false
	
	for enemy in enemies_node.get_children():
		if enemy != null && !enemy.dying:
			open_door = false
	
	if open_door:
		set_open()

func set_open():
	if !open:
		open_sound.play()
	level.area_cleared = true
	open = true
	var tween := create_tween()
	if sideways:
		if !open_offset:
			var polarity = -1 if move_otherway else 1
			open_offset = position.x + (64*polarity)
		tween.tween_property(self, "position:x", open_offset, transition_time)
	else:
		if !open_offset:
			var polarity = -1 if move_otherway else 1
			open_offset = position.y - (64*polarity)
		tween.tween_property(self, "position:y", open_offset, transition_time)
