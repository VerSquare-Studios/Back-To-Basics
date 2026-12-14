@icon("res://00_global/icons/boss_orchestrator.svg")
class_name BossBattleOrchestrator extends Node

signal battle_started
signal battle_ended
signal boss_reward_collected

@export var boss_name: String = "Boss Name"
@export var boss: Node
@export var trigger_area: Area2D

@export var is_battle_active: bool = false

@export_category("Boss Music")
@export var boss_track: AudioStream
@export var post_boss_track: AudioStream

@export_category("Camera Bounds")
@export var boss_level_bounds: LevelBounds
@export var original_level_bounds: LevelBounds



func _ready() -> void:
	if boss:
		boss.process_mode = Node.PROCESS_MODE_DISABLED
	if trigger_area:
		trigger_area.set_collision_mask_value(5, true)
		trigger_area.body_entered.connect(_on_body_entered)
	pass 
	
func start_boss_battle() -> void:
	battle_started.emit()
	
	if boss_level_bounds:
		boss_level_bounds.set_camera_bounds()
	
	Audio.play_music(boss_track)
	
	PlayerHud.show_boss_hp(boss_name)
	
	if boss:
		boss.process_mode = Node.PROCESS_MODE_INHERIT

		if boss is Boss:
			var boss_node: Boss = boss
			if not boss_node.health_changed.is_connected(PlayerHud.update_boss_hp):
				boss_node.health_changed.connect(PlayerHud.update_boss_hp)
			PlayerHud.update_boss_hp(boss_node.hp, boss_node.max_hp)
			if not boss_node.died.is_connected(_on_boss_died):
				boss_node.died.connect(_on_boss_died)

		if not boss.tree_exiting.is_connected(end_boss_battle):
			boss.tree_exiting.connect(end_boss_battle)
		
		
	
	is_battle_active = true
	
	pass
	
func end_boss_battle() -> void:
	battle_ended.emit()
	
	if original_level_bounds:
		original_level_bounds.set_camera_bounds()
	
	Audio.play_music(post_boss_track)
	
	PlayerHud.hide_boss_hp()
	
	is_battle_active = false
	pass

func _on_boss_died() -> void:
	# Boss kalah: hadiah khusus langsung masuk inventory & hasil world 02 disimpan.
	SaveManager.give_boss_reward()
	SaveManager.reveal_world2_result()
	pass

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		start_boss_battle()
		trigger_area.body_entered.disconnect(_on_body_entered)
	pass
