@icon("res://02_world/General/icons/player_spawn.svg")
class_name PlayerSpawn extends Node2D

const PLAYER_WORLD_2 = preload("uid://cgc5diq6jjt7c")

func _ready() -> void:
	visible = false
	
	await get_tree().process_frame
	
	if 	get_tree().get_first_node_in_group("Player"):
		
		return
	
	var player: Player = load("uid://cgc5diq6jjt7c").instantiate()
	
	get_tree().root.add_child(player)
	
	player.global_position = global_position
	pass
