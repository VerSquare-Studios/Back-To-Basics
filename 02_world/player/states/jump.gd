@icon("res://02_world/player/states/state.svg")
class_name PlayerStateJump extends PlayerState

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	print("Enter: ", name)
	
	player.add_debug_indicator(Color.GREEN)
	player.velocity.y = -player.jump_velocity
	
	player.animated_player.play("jump")
	pass
# Apa yang terjadi jika keluar dari state ini
func exit() -> void:

	player.add_debug_indicator(Color.YELLOW)
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	if _event.is_action_pressed("attack"):
		return attack
	if _event.is_action_released("jump"):
		player.velocity.y *= 0.5
		
		return fall
	
	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(_delta: float) -> PlayerState:
	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	#if not player.is_on_floor():
		#return fall
	if player.velocity.y >= 0:
		return fall
	
	player.velocity.x = player.direction.x * player.move_speed
	
	return next_state
	
