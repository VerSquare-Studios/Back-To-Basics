@icon("res://02_world/player/states/state.svg")
class_name BossStateHurt extends BossState

@export var stun_time: float = 0.3
@export var knockback_speed: float = 90.0
@export var friction: float = 320.0
@export var invulnerable_time: float = 0.4

var _time_left: float = 0.0


func enter() -> void:
	_time_left = stun_time
	boss.play_animation(&"hurt")
	boss.damage_area.make_invulnerable(invulnerable_time)

	var target: Player = get_player()
	if target:
		boss.set_facing(int(signf(target.global_position.x - boss.global_position.x)))
		var away: int = -1 if target.global_position.x > boss.global_position.x else 1
		boss.velocity.x = away * knockback_speed
	else:
		boss.velocity.x = 0.0


func process(delta: float) -> BossState:
	_time_left -= delta

	if _time_left <= 0.0:
		if boss.hp <= 0.0:
			return death
		return chase

	return null


func physics_process(delta: float) -> BossState:
	boss.velocity.x = move_toward(boss.velocity.x, 0.0, friction * delta)
	return null
