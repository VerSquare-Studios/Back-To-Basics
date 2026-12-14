class_name Menu extends Control

const PLATFORMER = "res://02_world/levels/battle/platformer.tscn"
const TOPDOWN = "res://01_world/scenes/main.tscn"

func _ready() -> void:
	$VBoxContainer/Topdown.pressed.connect(change_scene_to_topdown)
	$VBoxContainer/Platformer.pressed.connect(change_scene_to_platformer)
	
func change_scene_to_topdown() -> void:
	get_tree().change_scene_to_file(TOPDOWN)

func change_scene_to_platformer() -> void:
	get_tree().change_scene_to_file(PLATFORMER)
