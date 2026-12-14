@icon("res://02_world/player/states/state.svg")
class_name BossStateIdle extends BossState

## How long to wait before checking for the player again.
@export var wait_time: float = 0.8

var _time_left: float = 0.0


func enter() -> void:
	boss.velocity.x = 0.0
	boss.play_animation(&"idle")
	_time_left = wait_time


func process(delta: float) -> BossState:
	_time_left -= delta

	if _time_left > 0.0:
		return null

	_time_left = wait_time

	if boss.is_player_in_range(boss.detection_range):
		return chase

	return null


func physics_process(delta: float) -> BossState:
	boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.move_speed * 6.0 * delta)
	return null
