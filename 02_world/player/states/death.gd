@icon("res://02_world/player/states/state.svg")
class_name PlayerStateDeath extends PlayerState

const DEATH_AUDIO = preload("uid://nsmcosdk6pjw")

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	# Kalah di world 02: kembali ke spawn world 01 + penalti 100 gold.
	if SaveManager.is_world2():
		SaveManager.defeat_world2()
		return
	
	print("Enter: ", name)
	Audio.play_spatial_sound(DEATH_AUDIO, player.global_position)
	Audio.play_music(null)
	
	player.animated_player.play("death")
	
	await player.animated_player.animation_finished
	
	PlayerHud.show_game_over()
	pass

# Apa yang terjadi jika keluar dari state ini
func exit() -> void:
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	return null
	
# Apa yang terjadi setiap proses tick di state ini
func process(_delta: float) -> PlayerState:
	return null

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = 0.0
		
	return null
	
