@icon("res://02_world/player/states/state.svg")
class_name PlayerAttackCrouch extends PlayerState

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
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
	if player.direction.y <= 0.5:
		return idle
	
	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	
	if not player.is_on_floor():
		return fall
	
	return next_state
	
