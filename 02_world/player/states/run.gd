@icon("res://player/states/state.svg")
class_name PlayerStateRun extends PlayerState

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	# Putar animasi run
	print("Enter: ", name)
	pass

# Apa yang terjadi jika keluar dari state ini
func exit() -> void:
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(_delta: float) -> PlayerState:
	if player.direction.x == 0:
		return idle
	
	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = player.direction.x * player.move_speed
	
	return next_state
	
