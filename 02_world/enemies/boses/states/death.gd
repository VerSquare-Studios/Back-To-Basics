@icon("res://02_world/player/states/state.svg")
class_name BossStateDeath extends BossState

@export var fade_time: float = 0.45


func enter() -> void:
	boss.is_dead = true
	boss.velocity = Vector2.ZERO
	boss.dash_hitbox.set_activate(false)
	boss.roar_hitbox.set_activate(false)
	boss.damage_area.process_mode = Node.PROCESS_MODE_DISABLED
	boss.roar_audio.stop()

	boss.play_animation(&"death")
	boss.death_audio.play()

	await boss.animated_sprite.animation_finished

	if not is_instance_valid(boss):
		return

	var tween: Tween = boss.create_tween()
	tween.tween_property(boss.animated_sprite, "modulate:a", 0.0, fade_time)
	await tween.finished

	if not is_instance_valid(boss):
		return

	boss.died.emit()
	boss.queue_free()


func process(_delta: float) -> BossState:
	return null


func physics_process(_delta: float) -> BossState:
	boss.velocity.x = 0.0
	return null
