extends Area2D

@onready var anim_player : AnimationPlayer = $AnimationPlayer
@onready var open_sound : AudioStreamPlayer = $OpenSound

@export var item : CharacterBody2D

var opened : bool = false

func open():
	opened = true
	open_sound.play()
	anim_player.play("open")

func launch_item():
	if item:
		item.launch = true

func _on_area_entered(area: Area2D) -> void:
	var parent = area.get_parent()
	if parent:
		if parent.is_in_group("Player"):
	#if area.is_in_group("Player"):
			if !opened:
				open()
