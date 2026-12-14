@icon("res://02_world/player/states/state.svg")
class_name BossStateDashAttack extends BossState

enum Phase { WINDUP, DASH, RECOVER }

## Telegraph animation before the dash starts.
@export var windup_time: float = 0.2
## How long the actual dash lasts.
@export var dash_time: float = 0.42
## Pause after the dash before choosing the next move.
@export var recover_time: float = 0.35

var phase: Phase = Phase.WINDUP
var _time_left: float = 0.0


func enter() -> void:
	boss.face_player()
	boss.velocity.x = 0.0
	boss.dash_hitbox.set_activate(false)
	boss.start_dash_cooldown()

	phase = Phase.WINDUP
	_time_left = windup_time
	boss.play_animation(&"attack")


func exit() -> void:
	boss.dash_hitbox.set_activate(false)


func process(delta: float) -> BossState:
	_time_left -= delta

	if _time_left > 0.0:
		return null

	match phase:
		Phase.WINDUP:
			phase = Phase.DASH
			_time_left = dash_time
			boss.play_animation(&"dash")
			boss.dash_hitbox.set_activate(true)
		Phase.DASH:
			phase = Phase.RECOVER
			_time_left = recover_time
			boss.dash_hitbox.set_activate(false)
			boss.velocity.x = 0.0
		Phase.RECOVER:
			if boss.is_player_in_range(boss.detection_range):
				return chase
			return idle

	return null


func physics_process(delta: float) -> BossState:
	if phase == Phase.DASH:
		boss.velocity.x = boss.facing * boss.dash_speed

		# Do not dash through walls; end the move early instead.
		if boss.is_on_wall():
			phase = Phase.RECOVER
			_time_left = recover_time
			boss.dash_hitbox.set_activate(false)
			boss.velocity.x = 0.0
	else:
		boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.move_speed * 8.0 * delta)

	return null
