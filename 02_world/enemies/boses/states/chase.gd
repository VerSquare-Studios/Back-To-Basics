@icon("res://02_world/player/states/state.svg")
class_name BossStateChase extends BossState

## Stop walking when this close, so the boss does not stand inside the player.
@export var keep_distance: float = 26.0


func enter() -> void:
	boss.play_animation(&"walk")


func process(_delta: float) -> BossState:
	if not boss.get_player():
		return idle

	var distance: float = boss.distance_to_player()

	if distance > boss.detection_range:
		return idle

	# Prefer the roar when the player is close, otherwise use the dash.
	if distance <= boss.roar_range and boss.can_roar():
		return roar

	if distance <= boss.dash_range and boss.can_dash():
		return dash_attack

	return null


func physics_process(delta: float) -> BossState:
	var target: Player = boss.get_player()

	if not target:
		boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.move_speed * 6.0 * delta)
		return null

	var offset_x: float = target.global_position.x - boss.global_position.x

	if absf(offset_x) <= keep_distance:
		boss.velocity.x = move_toward(boss.velocity.x, 0.0, boss.move_speed * 8.0 * delta)
		return null

	var direction: int = signi(int(offset_x))
	boss.set_facing(direction)
	boss.velocity.x = direction * boss.move_speed

	return null
