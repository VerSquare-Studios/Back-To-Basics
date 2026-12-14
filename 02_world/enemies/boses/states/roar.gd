@icon("res://02_world/player/states/state.svg")
class_name BossStateRoar extends BossState

enum Phase { WINDUP, ACTIVE, RECOVER }

@export var windup_time: float = 0.25
@export var active_time: float = 0.4
@export var recover_time: float = 0.5
@export var shake_strength: float = 5.0

var phase: Phase = Phase.WINDUP
var _time_left: float = 0.0


func enter() -> void:
	boss.face_player()
	boss.velocity.x = 0.0
	boss.roar_hitbox.set_activate(false)
	boss.start_roar_cooldown()
	boss.roar_audio.play()

	phase = Phase.WINDUP
	_time_left = windup_time
	boss.play_animation(&"scream")


func exit() -> void:
	boss.roar_hitbox.set_activate(false)


func process(delta: float) -> BossState:
	_time_left -= delta

	if _time_left > 0.0:
		return null

	match phase:
		Phase.WINDUP:
			phase = Phase.ACTIVE
			_time_left = active_time
			boss.roar_hitbox.set_activate(true)
			VisualEffects.camera_shake(shake_strength)
		Phase.ACTIVE:
			phase = Phase.RECOVER
			_time_left = recover_time
			boss.roar_hitbox.set_activate(false)
		Phase.RECOVER:
			if boss.is_player_in_range(boss.detection_range):
				return chase
			return idle

	return null


func physics_process(delta: float) -> BossState:
	boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.move_speed * 8.0 * delta)
	return null
