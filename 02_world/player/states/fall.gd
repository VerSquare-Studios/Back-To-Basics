@icon("res://02_world/player/states/state.svg")
class_name PlayerStateFall extends PlayerState

@export var fall_gravity_mutiplier: float = 1.165
@export var coyote_time: float = 0.4
@export var jump_buffer_time: float = 0.2

var coyote_timer: float = 0
var buffer_timer: float = 0

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	print("Enter: ", name)
	
	player.gravity_multiplier = fall_gravity_mutiplier
	
	if player.previous_state == jump or player.previous_state == attack:
		coyote_timer = 0
	else:
		coyote_timer = coyote_time
		
	player.animated_player.play("fall")
	
	pass

# Apa yang terjadi jika keluar dari state ini
func exit() -> void:
	player.gravity_multiplier = 1.0
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	if _event.is_action_pressed("attack"):
		return attack
	if _event.is_action_pressed("jump"):
		if coyote_timer > 0:
			return jump
		else:
			buffer_timer = jump_buffer_time
		
	
	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(_delta: float) -> PlayerState:
	coyote_timer -= _delta
	buffer_timer -= _delta

	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	if player.is_on_floor():
		#player.add_debug_indicator()
		VisualEffects.land_dust(player.global_position)
		
		if buffer_timer > 0:
			return jump
		
		return idle
		
	player.velocity.x = player.direction.x * player.move_speed		
		
	return next_state
	
