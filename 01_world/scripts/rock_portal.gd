extends Area2D

## Interactable rock that takes the player from world 01 into world 02.
## The transition itself goes through the global SceneManager so it uses the
## same fade + scene loading system as the rest of the game.

@export_file("*.tscn") var target_scene: String = "res://02_world/levels/battle/battle.tscn"
@export var target_area_name: String = ""
@export var transition_direction: String = "up"
@export var prompt_text: String = "Press I to enter"

@onready var prompt: Label = $Prompt
@onready var rock_visual: Polygon2D = $RockBody

var _player_nearby: bool = false
var _is_transitioning: bool = false


func _ready() -> void:
	prompt.text = prompt_text
	prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_start_idle_animation()
	pass


func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning or not _player_nearby:
		return

	if event.is_action_pressed("interact"):
		_enter_world_02()
	pass


func _enter_world_02() -> void:
	_is_transitioning = true
	prompt.hide()
	get_viewport().set_input_as_handled()

	SceneManager.transition_scene(
		target_scene,
		target_area_name,
		Vector2.ZERO,
		transition_direction
	)
	pass


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_nearby = true
		prompt.show()
	pass


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_nearby = false
		prompt.hide()
	pass


func _start_idle_animation() -> void:
	var tween: Tween = create_tween().set_loops()

	tween.tween_property(rock_visual, "modulate", Color(1.2, 1.2, 1.25, 1.0), 0.8)
	tween.tween_property(rock_visual, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.8)
	pass
