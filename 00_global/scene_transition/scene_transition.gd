@tool
@icon("res://02_world/General/icons/level_transition.svg")

class_name LevelTransition extends Node2D

enum SIDE {
	LEFT,
	RIGHT,
	TOP,
	BOTTOM
}

@export_range(2, 12, 1, "or_greater") var size: int = 2:
	set(val):
		size = val
		apply_area_settings()
@export var location: SIDE = SIDE.LEFT:
	set(val):
		location = val
		apply_area_settings()
@export_file("*.tscn") var target_scene: String = ""
@export var target_area_name: String = "SceneTransition"

@onready var area: Area2D = $Area2D

func _ready() -> void:
	apply_area_settings()

	if Engine.is_editor_hint():
		return
	
	SceneManager.new_scene_ready.connect(_on_new_scene_ready)
	SceneManager.load_scene_finished.connect(_on_load_scene_finished)
	
	if not area.body_entered.is_connected(_on_player_entered):
		area.body_entered.connect(_on_player_entered)
	pass
	
func _on_player_entered(node: Node2D) -> void:
	if not node.is_in_group("Player"):
		return
	
	SceneManager.transition_scene(target_scene, target_area_name, get_offset(node), get_transition_direction())
	pass

func _on_new_scene_ready(target_name: String, offset: Vector2) -> void:
	if target_name != name:
		return
	
	var player: Node2D = get_tree().get_first_node_in_group("Player")
	
	if player:
		player.get_parent().move_child(player, -1)
		player.global_position = global_position + offset
	pass
	
func _on_load_scene_finished() -> void:
	area.monitoring = false
	
	if not area.body_entered.is_connected(_on_player_entered):
		area.body_entered.connect(_on_player_entered)
	
	area.monitoring = true
	pass
	
func apply_area_settings() -> void:
	area = get_node_or_null("Area2D")
		
	if not area:
		return
	
	if location == SIDE.LEFT or location == SIDE.RIGHT:
		area.scale.y = size
		if location == SIDE.LEFT:
			area.scale.x = -1
		else:
			area.scale.x = 1
	else:
		area.scale.x = size
		if location == SIDE.TOP:
			area.scale.y = 1
		else:
			area.scale.y = -1
	pass
	
func get_offset(player: Node2D) -> Vector2:
	var offset: Vector2 = Vector2.ZERO
	
	var player_pos: Vector2 = player.global_position
	
	if location == SIDE.LEFT or location == SIDE.RIGHT:
		offset.y = player_pos.y - self.global_position.y
		
		if location == SIDE.LEFT:
			offset.x = -12
		else:
			offset.x = 12
	else:
		offset.x = player_pos.x - self.global_position.x
		
		if location == SIDE.TOP:
			offset.y = -2
		else:
			offset.y = 48
	
	return offset

func get_transition_direction() -> String:
	match location:
		SIDE.LEFT: 
			return "left"
		SIDE.RIGHT:
			return "right"
		SIDE.TOP:
			return "up"
		_:
			return "down"
